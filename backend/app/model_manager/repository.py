import json
import sqlite3
from contextlib import contextmanager
from datetime import UTC, datetime
from pathlib import Path
from uuid import uuid4

from app.model_manager.schemas import ModelProfile, ModelProfileCreate, ModelProfileUpdate


class ModelProfileRepository:
    """SQLite metadata store. Model weights are never stored in this database."""

    def __init__(self, database_path: str):
        self.database_path = database_path
        if database_path != ":memory:":
            Path(database_path).parent.mkdir(parents=True, exist_ok=True)
        with self._connection() as db:
            db.execute(
                """CREATE TABLE IF NOT EXISTS model_profiles (
                    profile_id TEXT PRIMARY KEY,
                    payload TEXT NOT NULL,
                    created_at TEXT NOT NULL,
                    updated_at TEXT NOT NULL
                )"""
            )

    @contextmanager
    def _connection(self):
        db = sqlite3.connect(self.database_path, timeout=10)
        db.row_factory = sqlite3.Row
        try:
            yield db
            db.commit()
        except Exception:
            db.rollback()
            raise
        finally:
            db.close()

    def list(self):
        with self._connection() as db:
            rows = db.execute(
                "SELECT payload FROM model_profiles ORDER BY created_at DESC"
            ).fetchall()
        return [ModelProfile.model_validate(json.loads(row["payload"])) for row in rows]

    def get(self, profile_id: str):
        with self._connection() as db:
            row = db.execute(
                "SELECT payload FROM model_profiles WHERE profile_id = ?", (profile_id,)
            ).fetchone()
        return ModelProfile.model_validate(json.loads(row["payload"])) if row else None

    def create(self, data: ModelProfileCreate):
        now = datetime.now(UTC).isoformat()
        profile = ModelProfile(
            **data.model_dump(),
            profile_id=str(uuid4()),
            created_at=now,
            updated_at=now,
        )
        self._save(profile)
        return profile

    def update(self, profile_id: str, data: ModelProfileUpdate):
        current = self.get(profile_id)
        if current is None:
            return None
        changes = data.model_dump(exclude_unset=True)
        profile = current.model_copy(
            update={**changes, "updated_at": datetime.now(UTC).isoformat()}
        )
        self._save(profile)
        return profile

    def delete(self, profile_id: str):
        with self._connection() as db:
            cursor = db.execute(
                "DELETE FROM model_profiles WHERE profile_id = ?", (profile_id,)
            )
            return cursor.rowcount > 0

    def _save(self, profile: ModelProfile):
        with self._connection() as db:
            db.execute(
                """INSERT INTO model_profiles
                   (profile_id, payload, created_at, updated_at)
                   VALUES (?, ?, ?, ?)
                   ON CONFLICT(profile_id) DO UPDATE SET
                     payload=excluded.payload, updated_at=excluded.updated_at""",
                (
                    profile.profile_id,
                    profile.model_dump_json(),
                    profile.created_at,
                    profile.updated_at,
                ),
            )
