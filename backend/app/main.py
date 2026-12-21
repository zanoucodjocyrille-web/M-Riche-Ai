from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware

from app.model_manager.router import router as model_manager_router
from app.chat.router import router as chat_router
from app.settings import settings

app = FastAPI(
    title=settings.app_name,
    version="0.5.0",
    description="Self-hosted model management, validation and multi-model registry for M'RICHE AI.",
    docs_url="/docs" if settings.app_env != "production" else None,
    redoc_url="/redoc" if settings.app_env != "production" else None,
)

app.add_middleware(
    CORSMiddleware,
    allow_origins=settings.cors_allowed_origins,
    allow_credentials=False,
    allow_methods=["GET", "POST", "PUT", "DELETE"],
    allow_headers=["Authorization", "Content-Type", "Accept"],
)

app.include_router(model_manager_router)
app.include_router(chat_router)


@app.get("/", tags=["system"])
async def root() -> dict[str, str]:
    return {"name": settings.app_name, "status": "foundation"}


@app.get("/health", tags=["system"])
async def health() -> dict[str, str]:
    """Liveness only: does not imply database or model availability."""
    return {"status": "ok", "service": "m-riche-ai-api"}


@app.get("/api/v1/system/capabilities", tags=["system"])
async def capabilities() -> dict[str, object]:
    from app.model_manager.runtime import active_model

    active = active_model()
    return {
        "api": {"available": True, "version": app.version},
        "chat": {
            "available": bool(active),
            "reason": None if active else "no_validated_active_model",
        },
        "image": {"available": False, "reason": "vision_runtime_not_implemented"},
        "audio": {"available": False, "reason": "audio_runtime_not_implemented"},
        "video": {"available": False, "reason": "video_runtime_not_implemented"},
        "model_gateway_configured": bool(settings.model_gateway_url),
        "model_manager": {"available": True, "phase": 4},
    }
