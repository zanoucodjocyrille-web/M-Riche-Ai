# Qwen3-0.6B inference runtime

This service downloads the official `Qwen/Qwen3-0.6B` repository directly from Hugging Face on first startup and loads it with Transformers on CPU. It exposes an OpenAI-compatible `POST /v1/chat/completions` endpoint and `GET /health`.

## Required deployment configuration

- Attach a **persistent disk** mounted at `/models`. Without it, the model is downloaded again after an instance replacement/redeploy.
- Provide enough disk for the model snapshot and cache. Plan for at least 4 GB initially.
- Use a machine with at least 4 GB RAM for a constrained test; 8 GB or more is recommended for more reliable CPU inference. Actual needs depend on concurrent requests and runtime overhead.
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
