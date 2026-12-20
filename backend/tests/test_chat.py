from fastapi.testclient import TestClient

from app.main import app

client = TestClient(app)


def test_chat_requires_a_configured_model_gateway(monkeypatch) -> None:
    from app import chat

    monkeypatch.setattr(chat.settings, "model_gateway_url", None)
    response = client.post(
        "/api/v1/chat/completions",
        json={"messages": [{"role": "user", "content": "Bonjour"}]},
    )

    assert response.status_code == 503
    assert "not configured" in response.json()["detail"]


def test_chat_rejects_empty_messages(monkeypatch) -> None:
    from app import chat

    monkeypatch.setattr(chat.settings, "model_gateway_url", "http://model-runtime:8001")
    response = client.post("/api/v1/chat/completions", json={"messages": []})

    assert response.status_code == 422
