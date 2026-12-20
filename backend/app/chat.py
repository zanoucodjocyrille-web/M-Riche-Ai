from typing import Any

import httpx
from fastapi import APIRouter, HTTPException

from app.settings import settings

router = APIRouter(prefix="/api/v1/chat", tags=["chat"])


@router.post("/completions")
async def create_chat_completion(payload: dict[str, Any]) -> dict[str, Any]:
    """Forward an OpenAI-compatible chat request to the configured model Space."""
    gateway_url = settings.model_gateway_url
    if not gateway_url:
        raise HTTPException(
            status_code=503,
            detail="The self-hosted model runtime is not configured.",
        )

    messages = payload.get("messages")
    if not isinstance(messages, list) or not messages:
        raise HTTPException(status_code=422, detail="'messages' must be a non-empty array.")

    headers = {}
    if settings.model_gateway_token:
        headers["Authorization"] = f"Bearer {settings.model_gateway_token}"

    url = f"{gateway_url.rstrip('/')}/v1/chat/completions"
    timeout = httpx.Timeout(settings.model_gateway_timeout_seconds)
    try:
        async with httpx.AsyncClient(timeout=timeout) as client:
            upstream = await client.post(url, json=payload, headers=headers)
    except httpx.TimeoutException as exc:
        raise HTTPException(status_code=504, detail="The model runtime timed out.") from exc
    except httpx.HTTPError as exc:
        raise HTTPException(status_code=502, detail="The model runtime is unreachable.") from exc

    if upstream.is_error:
        raise HTTPException(
            status_code=502,
            detail=f"The model runtime returned HTTP {upstream.status_code}.",
        )

    try:
        return upstream.json()
    except ValueError as exc:
        raise HTTPException(
            status_code=502,
            detail="The model runtime returned invalid JSON.",
        ) from exc
