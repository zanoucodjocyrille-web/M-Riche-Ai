"""Hugging Face model downloads and isolated dependency environments."""
import re
import shutil
import sqlite3
import subprocess
import sys
import threading
import venv
from contextlib import contextmanager
from datetime import UTC, datetime
from pathlib import Path
from uuid import uuid4

from huggingface_hub import HfApi, snapshot_download

from app.model_manager.catalog import get_model
from app.settings import settings

_LOCK = threading.Lock()
_TORCH_CPU_INDEX = "https://download.pytorch.org/whl/cpu"
_DEPENDENCIES = [
    "transformers>=4.51,<5",
    "accelerate>=1,<2",
    "safetensors>=0.4,<1",
]


class InstallationError(Exception):
    """An installation request cannot safely be started or removed."""


def _now():
    return datetime.now(UTC).isoformat()


@contextmanager
def _db():
    path = Path(settings.model_manager_db_path)
    if str(path) != ":memory:":
        path.parent.mkdir(parents=True, exist_ok=True)
    connection = sqlite3.connect(str(path), timeout=30)
    connection.row_factory = sqlite3.Row
    connection.execute(
        """CREATE TABLE IF NOT EXISTS model_installations (
            installation_id TEXT PRIMARY KEY,
            model_id TEXT NOT NULL,
            revision TEXT NOT NULL,
            status TEXT NOT NULL,
            progress REAL NOT NULL DEFAULT 0,
            model_path TEXT,
            environment_path TEXT,
            message TEXT NOT NULL,
            created_at TEXT NOT NULL,
            updated_at TEXT NOT NULL
        )"""
    )
    try:
        yield connection
        connection.commit()
    except Exception:
        connection.rollback()
        raise
    finally:
        connection.close()


def list_installations():
    with _db() as db:
        rows = db.execute(
            "SELECT * FROM model_installations ORDER BY created_at DESC"
        ).fetchall()
    return [dict(row) for row in rows]


def get_installation(installation_id: str):
    with _db() as db:
        row = db.execute(
            "SELECT * FROM model_installations WHERE installation_id = ?",
            (installation_id,),
        ).fetchone()
    return dict(row) if row else None


def _update(installation_id: str, **values):
    values["updated_at"] = _now()
    columns = ", ".join(f"{key} = ?" for key in values)
    with _db() as db:
        db.execute(
            f"UPDATE model_installations SET {columns} WHERE installation_id = ?",
            (*values.values(), installation_id),
        )


def create_installation(model_id: str, revision: str):
    model = get_model(model_id)
    if model is None:
        raise InstallationError("Ce modèle n'est pas autorisé dans le catalogue.")
    if "transformers" not in model.supported_runtimes:
        raise InstallationError("Aucun installateur Transformers n'est déclaré pour ce modèle.")
    if (
        not revision
        or len(revision) > 100
        or not re.fullmatch(r"[A-Za-z0-9._-]+", revision)
        or revision in {".", ".."}
    ):
        raise InstallationError("Révision invalide.")

    root = Path(settings.model_manager_storage_dir).resolve()
    root.mkdir(parents=True, exist_ok=True)
    free = shutil.disk_usage(root).free
    reserve = settings.model_manager_min_free_bytes
    if free < reserve:
        raise InstallationError(
            f"Espace insuffisant : {free} octets libres, {reserve} requis en réserve."
        )

    installation_id = str(uuid4())
    now = _now()
    with _db() as db:
        db.execute(
            """INSERT INTO model_installations
            (installation_id, model_id, revision, status, progress, message, created_at, updated_at)
            VALUES (?, ?, ?, 'queued', 0, ?, ?, ?)""",
            (installation_id, model_id, revision, "Téléchargement en attente.", now, now),
        )
    return installation_id


def run_installation(installation_id: str, model_id: str, revision: str):
    if not _LOCK.acquire(blocking=False):
        _update(
            installation_id,
            status="failed",
            message="Une autre installation est déjà en cours.",
        )
        return

    root = Path(settings.model_manager_storage_dir).resolve()
    model_dir = root / "models" / model_id.replace("/", "--") / revision
    env_dir = root / "environments" / model_id.replace("/", "--") / revision
    try:
        model_dir.parent.mkdir(parents=True, exist_ok=True)
        env_dir.parent.mkdir(parents=True, exist_ok=True)
        _update(
            installation_id,
            status="checking",
            progress=0.05,
            message="Vérification du dépôt Hugging Face.",
        )
        token = settings.huggingface_token
        info = HfApi(token=token).model_info(
            model_id,
            revision=revision,
            files_metadata=True,
        )
        total = sum(
            getattr(getattr(item, "lfs", None), "size", 0)
            or getattr(item, "size", 0)
            or 0
            for item in info.siblings
        )
        free = shutil.disk_usage(root).free
        required = total + settings.model_manager_min_free_bytes
        if total and free < required:
            raise InstallationError(
                f"Espace insuffisant : environ {total} octets requis, {free} disponibles."
            )

        _update(
            installation_id,
            status="downloading",
            progress=0.1,
            message="Téléchargement des fichiers du modèle.",
        )
        snapshot_download(
            repo_id=model_id,
            revision=revision,
            token=token,
            local_dir=str(model_dir),
            max_workers=4,
            ignore_patterns=["*.msgpack", "*.h5", "*.ot", "*.onnx", "*.gguf"],
        )

        _update(
            installation_id,
            status="dependencies",
            progress=0.75,
            message="Création de l'environnement isolé et installation des dépendances.",
        )
        venv.EnvBuilder(with_pip=True, clear=True).create(env_dir)
        python = env_dir / (
            "Scripts/python.exe" if sys.platform == "win32" else "bin/python"
        )
        subprocess.run(
            [
                str(python),
                "-m",
                "pip",
                "install",
                "--disable-pip-version-check",
                "--index-url",
                _TORCH_CPU_INDEX,
                "torch",
            ],
            check=True,
            timeout=settings.model_manager_dependency_timeout_seconds,
            capture_output=True,
            text=True,
        )
        subprocess.run(
            [
                str(python),
                "-m",
                "pip",
                "install",
                "--disable-pip-version-check",
                *_DEPENDENCIES,
            ],
            check=True,
            timeout=settings.model_manager_dependency_timeout_seconds,
            capture_output=True,
            text=True,
        )
        _update(
            installation_id,
            status="installed",
            progress=1.0,
            model_path=str(model_dir),
            environment_path=str(env_dir),
            message=(
                "Modèle téléchargé et dépendances installées. "
                "Le chargement/inférence reste à valider."
            ),
        )
    except Exception as exc:
        message = str(exc)
        if isinstance(exc, subprocess.CalledProcessError):
            message = (exc.stderr or exc.stdout or "Échec pip")[-1500:]
        shutil.rmtree(model_dir, ignore_errors=True)
        shutil.rmtree(env_dir, ignore_errors=True)
        _update(installation_id, status="failed", message=message[:2000])
    finally:
        _LOCK.release()


def delete_installation(installation_id: str):
    record = get_installation(installation_id)
    if record is None:
        return False
    if record["status"] in {"queued", "checking", "downloading", "dependencies"}:
        raise InstallationError("Impossible de supprimer une installation en cours.")

    root = Path(settings.model_manager_storage_dir).resolve()
    for key in ("model_path", "environment_path"):
        value = record.get(key)
        if value:
            path = Path(value).resolve()
            if root not in path.parents:
                raise InstallationError("Chemin de suppression hors du stockage autorisé.")
            shutil.rmtree(path, ignore_errors=True)
    with _db() as db:
        db.execute(
            "DELETE FROM model_installations WHERE installation_id = ?",
            (installation_id,),
        )
    return True
