import hmac
import os

from fastapi import APIRouter, BackgroundTasks, Depends, Header, HTTPException, Query
from pydantic import BaseModel, Field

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
        "testing_engine": {"available": False, "phase": 3},
        "installations_count": len(list_installations()),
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
        raise HTTPException(
            status_code=404,
            detail="Modèle absent du catalogue initial.",
        )
    return model


@router.get("/providers")
def providers():
    return list_providers()


@router.get("/profiles", response_model=list[ModelProfile])
def profiles():
    return repository().list()


@router.post(
    "/profiles",
    response_model=ModelProfile,
    status_code=201,
    dependencies=[Depends(require_admin)],
)
def create_profile(data: ModelProfileCreate):
    if get_model(data.model_id) is None:
        raise HTTPException(
            status_code=422,
            detail="Choisissez un modèle présent dans le catalogue.",
        )
    if not provider_exists(data.runtime_provider_id):
        raise HTTPException(
            status_code=422,
            detail="Fournisseur de runtime inconnu.",
        )
    return repository().create(data)


@router.put(
    "/profiles/{profile_id}",
    response_model=ModelProfile,
    dependencies=[Depends(require_admin)],
)
def update_profile(profile_id: str, data: ModelProfileUpdate):
    if data.runtime_provider_id and not provider_exists(data.runtime_provider_id):
        raise HTTPException(
            status_code=422,
            detail="Fournisseur de runtime inconnu.",
        )
    profile = repository().update(profile_id, data)
    if profile is None:
        raise HTTPException(status_code=404, detail="Profil introuvable.")
    return profile


@router.delete(
    "/profiles/{profile_id}",
    status_code=204,
    dependencies=[Depends(require_admin)],
)
def delete_profile(profile_id: str):
    if not repository().delete(profile_id):
        raise HTTPException(status_code=404, detail="Profil introuvable.")


@router.post(
    "/installations",
    status_code=202,
    dependencies=[Depends(require_admin)],
)
def start_installation(
    data: InstallationRequest,
    background_tasks: BackgroundTasks,
):
    try:
        installation_id = create_installation(data.model_id, data.revision)
    except InstallationError as exc:
        raise HTTPException(status_code=422, detail=str(exc)) from exc
    background_tasks.add_task(
        run_installation,
        installation_id,
        data.model_id,
        data.revision,
    )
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
    "/installations/{installation_id}",
    dependencies=[Depends(require_admin)],
)
def remove_installation(installation_id: str):
    try:
        deleted = delete_installation(installation_id)
    except InstallationError as exc:
        raise HTTPException(status_code=409, detail=str(exc)) from exc
    if not deleted:
        raise HTTPException(status_code=404, detail="Installation introuvable.")
    return {"deleted": True}
