import os
import secrets
from contextlib import asynccontextmanager
from typing import Any

import torch
from fastapi import FastAPI, Header, HTTPException
from huggingface_hub import snapshot_download
from pydantic import BaseModel, Field
from transformers import AutoModelForCausalLM, AutoTokenizer

MODEL_ID = os.getenv("HF_MODEL_ID", "Qwen/Qwen3-0.6B")
MODEL_DIR = "/tmp/models/qwen3-0.6b"
SPACE_TOKEN = os.getenv("MRICHE_SPACE_TOKEN", "")
MAX_NEW_TOKENS = int(os.getenv("MAX_NEW_TOKENS", "256"))

tokenizer = None
model = None


class ChatMessage(BaseModel):
    role: str
    content: str


class ChatRequest(BaseModel):
    model: str | None = None
    messages: list[ChatMessage] = Field(min_length=1)
    max_tokens: int = Field(default=256, ge=1, le=1024)
    temperature: float = Field(default=0.7, ge=0.0, le=2.0)


@asynccontextmanager
async def lifespan(_: FastAPI):
    global tokenizer, model
    os.makedirs(MODEL_DIR, exist_ok=True)
    snapshot_download(
        repo_id=MODEL_ID,
        local_dir=MODEL_DIR,
        allow_patterns=[
            "config.json",
            "generation_config.json",
            "*.safetensors",
            "*.safetensors.index.json",
            "tokenizer.json",
            "tokenizer_config.json",
            "merges.txt",
            "vocab.json",
            "special_tokens_map.json",
        ],
    )
    tokenizer = AutoTokenizer.from_pretrained(MODEL_DIR)
    model = AutoModelForCausalLM.from_pretrained(
        MODEL_DIR,
        torch_dtype=torch.float32,
        low_cpu_mem_usage=True,
    )
    model.to("cpu")
    model.eval()
    yield
    model = None
    tokenizer = None


app = FastAPI(title="M'RICHE AI Qwen Space", lifespan=lifespan)


def require_token(authorization: str | None) -> None:
    if not SPACE_TOKEN:
        raise HTTPException(status_code=503, detail="Space access token is not configured.")
    expected = f"Bearer {SPACE_TOKEN}"
    if authorization is None or not secrets.compare_digest(authorization, expected):
        raise HTTPException(status_code=401, detail="Invalid or missing bearer token.")


@app.get("/health")
async def health() -> dict[str, Any]:
    return {
        "status": "ok",
        "model_id": MODEL_ID,
        "model_loaded": model is not None,
        "device": "cpu",
    }


@app.post("/v1/chat/completions")
async def chat_completions(
    payload: ChatRequest,
    authorization: str | None = Header(default=None),
) -> dict[str, Any]:
    require_token(authorization)
    if model is None or tokenizer is None:
        raise HTTPException(status_code=503, detail="The model is not loaded.")

    messages = [message.model_dump() for message in payload.messages]
    try:
        inputs = tokenizer.apply_chat_template(
            messages,
            tokenize=True,
            add_generation_prompt=True,
            enable_thinking=False,
            return_tensors="pt",
            return_dict=True,
        )
        input_length = inputs["input_ids"].shape[1]
        options: dict[str, Any] = {
            "max_new_tokens": min(payload.max_tokens, MAX_NEW_TOKENS),
            "pad_token_id": tokenizer.eos_token_id,
        }
        if payload.temperature > 0:
            options.update({"do_sample": True, "temperature": payload.temperature})
        else:
            options["do_sample"] = False
        with torch.inference_mode():
            output = model.generate(**inputs, **options)
        answer = tokenizer.decode(output[0][input_length:], skip_special_tokens=True).strip()
    except Exception as exc:
        raise HTTPException(status_code=500, detail="Model generation failed.") from exc

    return {
        "id": "mriche-qwen3-space",
        "object": "chat.completion",
        "model": MODEL_ID,
        "choices": [
            {
                "index": 0,
                "message": {"role": "assistant", "content": answer},
                "finish_reason": "stop",
            }
        ],
    }
