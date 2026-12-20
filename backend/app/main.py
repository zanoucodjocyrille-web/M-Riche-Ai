from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware

from app.chat import router as chat_router
from app.settings import settings

app = FastAPI(
    title=settings.app_name,
    version="0.3.0",
    description="Backend API and gateway to the self-hosted M'RICHE AI model runtime.",
    docs_url="/docs" if settings.app_env != "production" else None,
    redoc_url="/redoc" if settings.app_env != "production" else None,
)

app.add_middleware(
    CORSMiddleware,
    allow_origins=settings.cors_allowed_origins,
    allow_credentials=False,
    allow_methods=["GET", "POST", "DELETE"],
    allow_headers=["Authorization", "Content-Type", "Accept"],
)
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
    """Report whether the self-hosted chat gateway has been configured."""
    model_configured = bool(settings.model_gateway_url)
    return {
        "api": {"available": True, "version": app.version},
        "chat": {
            "available": model_configured,
            "reason": None if model_configured else "no_self_hosted_model_configured",
        },
        "image": {"available": False, "reason": "inference_runtime_not_deployed"},
        "video": {"available": False, "reason": "gpu_inference_runtime_not_deployed"},
        "model_gateway_configured": model_configured,
    }
