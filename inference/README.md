# Qwen3-0.6B inference runtime

This service downloads the official `Qwen/Qwen3-0.6B` repository directly from Hugging Face on first startup and loads it with Transformers on CPU. It exposes an OpenAI-compatible `POST /v1/chat/completions` endpoint and `GET /health`.

## Model files and format

The source checkpoint is the official Transformers/Safetensors repository: [Qwen/Qwen3-0.6B](https://huggingface.co/Qwen/Qwen3-0.6B). The runtime downloads the model weights plus the configuration and tokenizer files it needs. It does not copy model weights into GitHub or into the mobile application. This is the Safetensors/Transformers path, not a GGUF/llama.cpp deployment.

## Required deployment configuration

- Attach a **persistent disk** mounted at `/models`. Without it, the model is downloaded again after an instance replacement/redeploy.
- Provide at least 4 GB of free disk for the initial snapshot and cache; more is recommended.
- Use a CPU machine with **8 GB RAM or more recommended**. The model is loaded in FP32 for broad CPU compatibility, which uses more memory than the original BF16 checkpoint. A smaller instance may fail to start or may be extremely slow.
- Set `HF_MODEL_ID=Qwen/Qwen3-0.6B` (default), `MODEL_DIR=/models/qwen3-0.6b`, and `MAX_NEW_TOKENS=512`.
- Restrict network access to this service. The API backend should be its only public-facing client.

## Run locally

```bash
docker build -t mriche-qwen-runtime .
docker run --rm -p 8001:8001 -v qwen-models:/models mriche-qwen-runtime
```

The first startup downloads the model files from Hugging Face. Later starts reuse the snapshot on the persistent volume.

## Backend connection

Set `MODEL_GATEWAY_URL` on the FastAPI service to the private or HTTPS base URL of this runtime, for example `http://qwen-runtime:8001` on a private service network. The backend forwards chat requests to `/v1/chat/completions`.

## Important deployment limitation

This is a CPU reference runtime, not a claim that every Render plan can host it. A small/free web instance without sufficient RAM and persistent disk will not run this model reliably. Confirm the actual service memory, disk and network options before deploying. Never put model weights in the Git repository or mobile app.
