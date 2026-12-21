"""Runtime checks, bounded Transformers generation, and active-model registry."""
import json
import os
import platform
import shutil
import sqlite3
import subprocess
from contextlib import contextmanager
from datetime import UTC, datetime
from pathlib import Path

from app.settings import settings


@contextmanager
def _db():
    path = Path(settings.model_manager_db_path)
    if str(path) != ":memory:":
        path.parent.mkdir(parents=True, exist_ok=True)
    db = sqlite3.connect(str(path), timeout=30)
    try:
        db.execute(
            """CREATE TABLE IF NOT EXISTS model_runtime_checks (
                installation_id TEXT PRIMARY KEY, status TEXT NOT NULL,
                output TEXT, error TEXT, checked_at TEXT NOT NULL
            )"""
        )
        db.execute(
            """CREATE TABLE IF NOT EXISTS model_runtime_active (
                singleton INTEGER PRIMARY KEY CHECK(singleton = 1),
                installation_id TEXT NOT NULL, activated_at TEXT NOT NULL
            )"""
        )
        yield db
        db.commit()
    except Exception:
        db.rollback()
        raise
    finally:
        db.close()


def _memory():
    values = {}
    try:
        for line in Path("/proc/meminfo").read_text().splitlines():
            key, value = line.split(":", 1)
            if key in {"MemTotal", "MemAvailable"}:
                values[key] = int(value.strip().split()[0]) * 1024
    except (OSError, ValueError):
        try:
            page = os.sysconf("SC_PAGE_SIZE")
            values["MemTotal"] = page * os.sysconf("SC_PHYS_PAGES")
            values["MemAvailable"] = page * os.sysconf("SC_AVPHYS_PAGES")
        except (ValueError, OSError, AttributeError):
            pass
    return values


def resource_report():
    root = Path(settings.model_manager_storage_dir)
    root.mkdir(parents=True, exist_ok=True)
    disk = shutil.disk_usage(root)
    memory = _memory()
    return {
        "platform": platform.platform(),
        "python": platform.python_version(),
        "cpu_count": os.cpu_count() or 1,
        "memory_total_bytes": memory.get("MemTotal"),
        "memory_available_bytes": memory.get("MemAvailable"),
        "disk_total_bytes": disk.total,
        "disk_free_bytes": disk.free,
        "storage_path": str(root),
        "checks": {
            "storage_writable": os.access(root, os.W_OK),
            "minimum_free_space": disk.free >= settings.model_manager_min_free_bytes,
            "memory_detected": bool(memory),
        },
    }


def _installed_record(installation_id):
    from app.model_manager.installer import get_installation

    record = get_installation(installation_id)
    if not record or record.get("status") != "installed":
        raise ValueError("Le modèle doit être installé avant son chargement.")
    root = Path(settings.model_manager_storage_dir).resolve()
    model_path = Path(record["model_path"]).resolve()
    env_path = Path(record["environment_path"]).resolve()
    if root not in model_path.parents or root not in env_path.parents:
        raise ValueError("Chemin du modèle hors du stockage autorisé.")
    if not model_path.is_dir() or not env_path.is_dir():
        raise ValueError("Fichiers du modèle ou environnement introuvables.")
    python = env_path / ("Scripts/python.exe" if os.name == "nt" else "bin/python")
    if not python.is_file():
        raise ValueError("Interpréteur Python de l'environnement absent.")
    return record, model_path, python


_GENERATE_SCRIPT = r"""
import json, sys
import torch
from transformers import AutoModelForCausalLM, AutoTokenizer
payload = json.load(sys.stdin)
tokenizer = AutoTokenizer.from_pretrained(payload["model_path"], local_files_only=True)
model = AutoModelForCausalLM.from_pretrained(
    payload["model_path"], local_files_only=True, torch_dtype="auto",
    low_cpu_mem_usage=True, device_map="cpu"
)
inputs = tokenizer(payload["prompt"], return_tensors="pt")
with torch.inference_mode():
    output = model.generate(
        **inputs, max_new_tokens=payload["max_new_tokens"],
        do_sample=False, pad_token_id=tokenizer.eos_token_id
    )
new_tokens = output[0][inputs["input_ids"].shape[1]:]
print(json.dumps({"text": tokenizer.decode(new_tokens, skip_special_tokens=True)}))
"""


def generate(installation_id, prompt, max_new_tokens=64, timeout_seconds=300):
    if not prompt or len(prompt) > 4000:
        raise ValueError("Le prompt doit contenir entre 1 et 4 000 caractères.")
    if not 1 <= max_new_tokens <= 128:
        raise ValueError("max_new_tokens doit être compris entre 1 et 128.")
    report = resource_report()
    if not report["checks"]["minimum_free_space"]:
        raise ValueError("Espace disque libre inférieur à la réserve configurée.")
    available = report.get("memory_available_bytes")
    if available is not None and available < 1_000_000_000:
        raise ValueError("Mémoire disponible trop faible pour lancer un test CPU.")
    record, model_path, python = _installed_record(installation_id)
    completed = subprocess.run(
        [str(python), "-c", _GENERATE_SCRIPT],
        input=json.dumps({
            "model_path": str(model_path),
            "prompt": prompt,
            "max_new_tokens": max_new_tokens,
        }),
        capture_output=True, text=True, timeout=timeout_seconds, check=False,
    )
    if completed.returncode:
        raise RuntimeError((completed.stderr or completed.stdout or "Échec runtime")[-3000:])
    try:
        payload = json.loads(completed.stdout.strip().splitlines()[-1])
    except (ValueError, IndexError) as exc:
        raise RuntimeError("Réponse du runtime illisible.") from exc
    output = payload.get("text", "").strip()
    if not output:
        raise RuntimeError("Le modèle n'a produit aucun texte.")
    return {"text": output, "model_id": record["model_id"], "device": "cpu"}


def save_test(installation_id, status, output=None, error=None):
    with _db() as db:
        db.execute(
            """INSERT INTO model_runtime_checks
            (installation_id, status, output, error, checked_at)
            VALUES (?, ?, ?, ?, ?)
            ON CONFLICT(installation_id) DO UPDATE SET
            status=excluded.status, output=excluded.output,
            error=excluded.error, checked_at=excluded.checked_at""",
            (installation_id, status, output, error, datetime.now(UTC).isoformat()),
        )


def get_test(installation_id):
    with _db() as db:
        row = db.execute(
            "SELECT * FROM model_runtime_checks WHERE installation_id = ?",
            (installation_id,),
        ).fetchone()
    if not row:
        return None
    return dict(zip(("installation_id", "status", "output", "error", "checked_at"), row))


def activate(installation_id):
    test = get_test(installation_id)
    if not test or test["status"] != "passed":
        raise ValueError("Activation refusée : le test de génération doit réussir.")
    from app.model_manager.installer import get_installation

    record = get_installation(installation_id)
    if not record or record.get("status") != "installed":
        raise ValueError("Activation refusée : installation indisponible.")
    with _db() as db:
        db.execute(
            """INSERT INTO model_runtime_active(singleton, installation_id, activated_at)
            VALUES (1, ?, ?) ON CONFLICT(singleton) DO UPDATE SET
            installation_id=excluded.installation_id,
            activated_at=excluded.activated_at""",
            (installation_id, datetime.now(UTC).isoformat()),
        )
    return active_model()


def active_model():
    with _db() as db:
        row = db.execute(
            "SELECT installation_id, activated_at FROM model_runtime_active WHERE singleton=1"
        ).fetchone()
    if not row:
        return None
    from app.model_manager.installer import get_installation

    installation = get_installation(row[0])
    if not installation or installation.get("status") != "installed":
        return None
    return {"installation": installation, "activated_at": row[1]}


def diagnostics():
    report = resource_report()
    active = active_model()
    return {
        "status": "ok" if all(report["checks"].values()) else "warning",
        "resources": report,
        "active_model": active,
        "notes": [
            "Le runtime Transformers utilise le CPU.",
            "Le modèle est chargé dans un processus isolé à chaque génération.",
            "Les modèles vision/audio ne sont pas activés par ce runtime texte.",
        ],
    }
