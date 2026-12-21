import hmac
import json
import os
from pathlib import Path

from fastapi import APIRouter, BackgroundTasks, Depends, Header, HTTPException, Query
from pydantic import BaseModel, Field

from app.model_manager import runtime
from app.model_manager.catalog import get_model, list_models
from app.model_manager.installer import (
    InstallationError,
    create_installation,
    delete_installation,
    get_installation,
    list_installations,
    run_installation,
)
from app.model_manager.providers import list_providers, provider_exists
from app.model_manager.repository import ModelProfileRepository
from app.model_manager.schemas import ModelProfile, ModelProfileCreate, ModelProfileUpdate
from app.settings import settings

router = APIRouter(prefix="/api/v1/model-manager", tags=["model-manager"])


class InstallationRequest(BaseModel):
    model_id: str = Field(min_length=3, max_length=200)
    revision: str = Field(default="main", min_length=1, max_length=100)


class GenerationRequest(BaseModel):
    prompt: str = Field(min_length=1, max_length=4000)
    max_new_tokens: int = Field(default=64, ge=1, le=128)


def repository():
    return ModelProfileRepository(settings.model_manager_db_path)


def require_admin(authorization: str | None = Header(default=None)):
    expected = settings.model_manager_admin_token or os.getenv(
        "MODEL_MANAGER_ADMIN_TOKEN"
    )
    if not expected:
        raise HTTPException(
            status_code=503,
            detail="Configurez MODEL_MANAGER_ADMIN_TOKEN côté serveur.",
        )
    supplied = authorization.removeprefix("Bearer ").strip() if authorization else ""
    if not hmac.compare_digest(supplied, expected):
        raise HTTPException(status_code=401, detail="Jeton administrateur invalide.")


@router.get("/overview")
def overview():
    return {
        "catalogue_count": len(list_models()),
        "profiles_count": len(repository().list()),
        "providers": list_providers(),
        "installation_engine": {"available": True, "phase": 2},
        "testing_engine": {"available": True, "phase": 3},
        "activation_engine": {"available": True, "phase": 3},
        "multi_model_registry": {"available": True, "phase": 4},
        "installations_count": len(list_installations()),
        "active_model": runtime.active_model(),
    }


@router.get("/models")
def models(
    q: str | None = Query(default=None, max_length=100),
    family: str | None = Query(default=None, max_length=40),
):
    return list_models(q, family)


@router.get("/models/{model_id:path}")
def model_detail(model_id: str):
    model = get_model(model_id)
    if model is None:
        raise HTTPException(status_code=404, detail="Modèle absent du catalogue initial.")
    return model


@router.get("/providers")
def providers():
    return list_providers()


@router.get("/profiles", response_model=list[ModelProfile])
def profiles():
    return repository().list()


@router.post(
    "/profiles", response_model=ModelProfile, status_code=201,
    dependencies=[Depends(require_admin)],
)
def create_profile(data: ModelProfileCreate):
    if get_model(data.model_id) is None:
        raise HTTPException(
            status_code=422,
            detail="Choisissez un modèle présent dans le catalogue.",
        )
    if not provider_exists(data.runtime_provider_id):
        raise HTTPException(status_code=422, detail="Fournisseur de runtime inconnu.")
    return repository().create(data)


@router.put(
    "/profiles/{profile_id}", response_model=ModelProfile,
    dependencies=[Depends(require_admin)],
)
def update_profile(profile_id: str, data: ModelProfileUpdate):
    if data.runtime_provider_id and not provider_exists(data.runtime_provider_id):
        raise HTTPException(status_code=422, detail="Fournisseur de runtime inconnu.")
    profile = repository().update(profile_id, data)
    if profile is None:
        raise HTTPException(status_code=404, detail="Profil introuvable.")
    return profile


@router.delete(
    "/profiles/{profile_id}", status_code=204,
    dependencies=[Depends(require_admin)],
)
def delete_profile(profile_id: str):
    if not repository().delete(profile_id):
        raise HTTPException(status_code=404, detail="Profil introuvable.")


@router.post(
    "/installations", status_code=202, dependencies=[Depends(require_admin)],
)
def start_installation(data: InstallationRequest, background_tasks: BackgroundTasks):
    try:
        installation_id = create_installation(data.model_id, data.revision)
    except InstallationError as exc:
        raise HTTPException(status_code=422, detail=str(exc)) from exc
    background_tasks.add_task(run_installation, installation_id, data.model_id, data.revision)
    return {"installation_id": installation_id, "status": "queued"}


@router.get("/installations")
def installations():
    return list_installations()


@router.get("/installations/{installation_id}")
def installation_detail(installation_id: str):
    record = get_installation(installation_id)
    if record is None:
        raise HTTPException(status_code=404, detail="Installation introuvable.")
    return record


@router.delete(
    "/installations/{installation_id}", dependencies=[Depends(require_admin)],
)
def remove_installation(installation_id: str):
    try:
        deleted = delete_installation(installation_id)
    except InstallationError as exc:
        raise HTTPException(status_code=409, detail=str(exc)) from exc
    if not deleted:
        raise HTTPException(status_code=404, detail="Installation introuvable.")
    return {"deleted": True}


@router.get("/resources")
def resources():
    return runtime.resource_report()


@router.post(
    "/installations/{installation_id}/test",
    dependencies=[Depends(require_admin)],
)
def test_model(installation_id: str, data: GenerationRequest):
    if get_installation(installation_id) is None:
        raise HTTPException(status_code=404, detail="Installation introuvable.")
    try:
        result = runtime.generate(installation_id, data.prompt, data.max_new_tokens)
        runtime.save_test(installation_id, "passed", output=result["text"])
        return {"status": "passed", **result}
    except Exception as exc:
        runtime.save_test(installation_id, "failed", error=str(exc)[:3000])
        raise HTTPException(status_code=422, detail=f"Test du modèle échoué : {exc}") from exc


@router.get("/installations/{installation_id}/test")
def model_test_result(installation_id: str):
    if get_installation(installation_id) is None:
        raise HTTPException(status_code=404, detail="Installation introuvable.")
    return runtime.get_test(installation_id) or {"status": "not_tested"}


@router.post(
    "/installations/{installation_id}/activate",
    dependencies=[Depends(require_admin)],
)
def activate_model(installation_id: str):
    try:
        return runtime.activate(installation_id)
    except ValueError as exc:
        raise HTTPException(status_code=409, detail=str(exc)) from exc


@router.get("/active")
def active_model():
    return runtime.active_model() or {"active": False}


@router.post("/generate", dependencies=[Depends(require_admin)])
def generate_with_active_model(data: GenerationRequest):
    active = runtime.active_model()
    if not active:
        raise HTTPException(status_code=409, detail="Aucun modèle validé et activé.")
    installation_id = active["installation"]["installation_id"]
    try:
        return runtime.generate(installation_id, data.prompt, data.max_new_tokens)
    except Exception as exc:
        raise HTTPException(status_code=422, detail=f"Génération impossible : {exc}") from exc


@router.get("/registry")
def model_registry():
    active = runtime.active_model()
    entries = []
    for item in list_installations():
        test = runtime.get_test(item["installation_id"])
        config_path = Path(item.get("model_path") or "") / "config.json"
        model_type = None
        if config_path.is_file():
            try:
                config = json.loads(config_path.read_text(encoding="utf-8"))
                model_type = str(config.get("model_type", "")).lower()
            except (OSError, ValueError):
                model_type = None
        entries.append({
            **item,
            "test_status": test["status"] if test else "not_tested",
            "active": bool(
                active
                and active["installation"]["installation_id"]
                == item["installation_id"]
            ),
            "capabilities": {
                "text": True,
                "vision": bool(
                    model_type
                    and any(key in model_type for key in ("vl", "vision", "llava"))
                ),
                "audio": bool(
                    model_type
                    and any(key in model_type for key in ("audio", "whisper", "speech"))
                ),
            },
        })
    return {"models": entries, "active_model": active}


@router.get("/monitoring")
def monitoring():
    report = runtime.resource_report()
    return {
        "resources": report,
        "installations": {
            "total": len(list_installations()),
            "installed": sum(item["status"] == "installed" for item in list_installations()),
            "failed": sum(item["status"] == "failed" for item in list_installations()),
        },
        "active_model": runtime.active_model(),
    }


@router.get("/diagnostics")
def model_diagnostics():
    return runtime.diagnostics()
