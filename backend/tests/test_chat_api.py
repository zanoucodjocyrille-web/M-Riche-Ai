from fastapi.testclient import TestClient

from app.main import app
from app.model_manager import runtime

client = TestClient(app)


def test_chat_status_reports_no_active_model(monkeypatch):
    monkeypatch.setattr(runtime, "active_model", lambda: None)
    response = client.get("/api/v1/chat/status")
    assert response.status_code == 200
    assert response.json() == {
        "available": False,
        "reason": "no_validated_active_model",
    }


def test_chat_completion_requires_active_model(monkeypatch):
    monkeypatch.setattr(runtime, "active_model", lambda: None)
    response = client.post(
        "/api/v1/chat/completions",
        json={"prompt": "Bonjour"},
    )
    assert response.status_code == 409
    assert "Aucun modèle actif" in response.json()["detail"]


def test_chat_completion_uses_active_installation(monkeypatch):
    active = {
        "installation": {
            "installation_id": "install-123",
            "model_id": "Qwen/Qwen3-0.6B",
        }
    }
    calls = {}

    monkeypatch.setattr(runtime, "active_model", lambda: active)

    def fake_generate(installation_id, prompt, max_new_tokens, timeout_seconds):
        calls.update({
            "installation_id": installation_id,
            "prompt": prompt,
            "max_new_tokens": max_new_tokens,
            "timeout_seconds": timeout_seconds,
        })
        return {
            "text": "Bonjour !",
            "model_id": "Qwen/Qwen3-0.6B",
            "device": "cpu",
        }

    monkeypatch.setattr(runtime, "generate", fake_generate)
    response = client.post(
        "/api/v1/chat/completions",
        json={"prompt": "Bonjour", "max_new_tokens": 64},
    )

    assert response.status_code == 200
    assert response.json()["reply"] == "Bonjour !"
    assert response.json()["model_id"] == "Qwen/Qwen3-0.6B"
    assert calls == {
        "installation_id": "install-123",
        "prompt": "Bonjour",
        "max_new_tokens": 64,
        "timeout_seconds": 240,
    }


def test_chat_completion_validates_prompt_length():
    response = client.post(
        "/api/v1/chat/completions",
        json={"prompt": ""},
    )
    assert response.status_code == 422
