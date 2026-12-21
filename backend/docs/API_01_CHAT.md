# API 01 — Conversation with the active model

## Endpoints

- `GET /api/v1/chat/status`: reports whether a validated active model is selected.
- `POST /api/v1/chat/completions`: sends a prompt to the selected installation.

Request body:

```json
{
  "prompt": "Bonjour, présente-toi.",
  "max_new_tokens": 96
}
```

The token limit is 16–128. The API returns HTTP 409 when no model is active and HTTP 503 when inference fails. The endpoint calls the existing local Transformers runtime; it does not call a third-party inference API.

## Current limitations

This first increment is a single-turn text completion endpoint. Conversation persistence, user authentication, history, streaming, attachments, and UI wiring are intentionally separate follow-up increments. Do not expose administrator tokens in the Flutter app.

## Smoke test

1. Install a catalog model on the server.
2. Run its generation test and activate it in Model Manager.
3. Call `GET /api/v1/chat/status`.
4. Send a prompt to `POST /api/v1/chat/completions`.
