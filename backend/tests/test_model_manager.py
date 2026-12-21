from fastapi.testclient import TestClient

from app.main import app
from app.settings import settings


client = TestClient(app)


def test_catalog_lists_multiple_model_families():
    response = client.get("/api/v1/model-manager/models")
    assert response.status_code == 200
    models = response.json()
    assert any(model["model_id"] == "Qwen/Qwen3-0.6B" for model in models)
    assert {"Qwen", "Llama", "DeepSeek"} <= {model["family"] for model in models}


def test_catalog_family_filter():
    response = client.get("/api/v1/model-manager/models", params={"family": "Qwen"})
    assert response.status_code == 200
    assert response.json()
    assert all(model["family"] == "Qwen" for model in response.json())


def test_overview_does_not_claim_model_installation():
    payload = client.get("/api/v1/model-manager/overview").json()
    assert payload["installation_engine"]["available"] is False
    assert payload["testing_engine"]["available"] is False


def test_profile_write_requires_server_admin_token():
    previous = settings.model_manager_admin_token
    settings.model_manager_admin_token = None
    try:
        response = client.post(
            "/api/v1/model-manager/profiles",
            json={
                "name": "Qwen test",
                "model_id": "Qwen/Qwen3-0.6B",
                "runtime_provider_id": "remote_server",
                "revision": "main",
            },
        )
        assert response.status_code == 503
    finally:
        settings.model_manager_admin_token = previous
