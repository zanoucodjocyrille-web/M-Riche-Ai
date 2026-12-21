"""Conversation API connected to the currently activated local model."""
from fastapi import APIRouter, HTTPException
from pydantic import BaseModel, Field

from app.model_manager import runtime

router = APIRouter(prefix="/api/v1/chat", tags=["chat"])


class ChatCompletionRequest(BaseModel):
    prompt: str = Field(min_length=1, max_length=3000)
    max_new_tokens: int = Field(default=96, ge=16, le=128)


@router.get("/status")
def chat_status():
    active = runtime.active_model()
    if not active:
        return {"available": False, "reason": "no_validated_active_model"}
    installation = active["installation"]
    return {
        "available": True,
        "model_id": installation["model_id"],
        "installation_id": installation["installation_id"],
    }


@router.post("/completions")
def create_chat_completion(data: ChatCompletionRequest):
    active = runtime.active_model()
    if not active:
        raise HTTPException(
            status_code=409,
            detail="Aucun modèle actif. Installez, testez puis activez un modèle.",
        )
    installation = active["installation"]
    try:
        result = runtime.generate(
            installation["installation_id"],
            data.prompt,
            data.max_new_tokens,
            timeout_seconds=240,
        )
    except Exception as exc:
        raise HTTPException(
            status_code=503,
            detail=f"Le modèle actif n'a pas pu répondre : {str(exc)[:400]}",
        ) from exc
    return {
        "reply": result["text"],
        "model_id": result["model_id"],
        "installation_id": installation["installation_id"],
        "device": result["device"],
    }
