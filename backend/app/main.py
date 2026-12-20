from fastapi import FastAPI

from app.settings import settings

app = FastAPI(
    title=settings.app_name,
    version="0.1.0",
    description="Backend API for M'RICHE AI.",
)


@app.get("/health", tags=["system"])
async def health() -> dict[str, str]:
    """Return process health; this does not imply model availability."""
    return {"status": "ok", "service": "m-riche-ai-api"}


@app.get("/", tags=["system"])
async def root() -> dict[str, str]:
    return {"name": settings.app_name, "status": "scaffold"}
