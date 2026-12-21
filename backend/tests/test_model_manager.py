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


def test_overview_reports_testing_and_multi_model_engines():
    payload = client.get("/api/v1/model-manager/overview").json()
    assert payload["installation_engine"]["available"] is True
    assert payload["installation_engine"]["phase"] == 2
    assert payload["testing_engine"]["available"] is True
    assert payload["activation_engine"]["available"] is True
    assert payload["multi_model_registry"]["available"] is True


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


def test_installation_requires_admin_token():
    previous = settings.model_manager_admin_token
    settings.model_manager_admin_token = "test-secret"
    try:
        response = client.post(
            "/api/v1/model-manager/installations",
            json={"model_id": "Qwen/Qwen3-0.6B", "revision": "main"},
        )
        assert response.status_code == 401
    finally:
        settings.model_manager_admin_token = previous


def test_installation_rejects_models_outside_catalog(monkeypatch, tmp_path):
    from app.model_manager import installer

    monkeypatch.setattr(settings, "model_manager_storage_dir", str(tmp_path / "models"))
    monkeypatch.setattr(settings, "model_manager_db_path", str(tmp_path / "jobs.sqlite3"))
    try:
        installer.create_installation("attacker/unlisted-model", "main")
        raise AssertionError("Unlisted model should not be accepted")
    except installer.InstallationError as exc:
        assert "catalogue" in str(exc)


def test_installation_job_can_be_created_without_downloading(monkeypatch, tmp_path):
    from app.model_manager import installer

    monkeypatch.setattr(settings, "model_manager_storage_dir", str(tmp_path / "models"))
    monkeypatch.setattr(settings, "model_manager_db_path", str(tmp_path / "jobs.sqlite3"))
    monkeypatch.setattr(settings, "model_manager_min_free_bytes", 0)
    installation_id = installer.create_installation("Qwen/Qwen3-0.6B", "main")
    job = installer.get_installation(installation_id)
    assert job is not None
    assert job["status"] == "queued"
    assert job["model_id"] == "Qwen/Qwen3-0.6B"


def test_resources_endpoint_reports_server_checks(monkeypatch, tmp_path):
    monkeypatch.setattr(settings, "model_manager_storage_dir", str(tmp_path / "models"))
    response = client.get("/api/v1/model-manager/resources")
    assert response.status_code == 200
    assert "disk_free_bytes" in response.json()
    assert "memory_available_bytes" in response.json()
    assert "checks" in response.json()


def test_activation_is_rejected_without_successful_generation(monkeypatch, tmp_path):
    monkeypatch.setattr(settings, "model_manager_db_path", str(tmp_path / "runtime.sqlite3"))
    previous = settings.model_manager_admin_token
    settings.model_manager_admin_token = "test-secret"
    try:
        response = client.post(
            "/api/v1/model-manager/installations/not-tested/activate",
            headers={"Authorization": "Bearer test-secret"},
        )
        assert response.status_code == 409
        assert "test de génération" in response.json()["detail"]
    finally:
        settings.model_manager_admin_token = previous


def test_registry_and_diagnostics_are_available(monkeypatch, tmp_path):
    monkeypatch.setattr(settings, "model_manager_storage_dir", str(tmp_path / "models"))
    monkeypatch.setattr(settings, "model_manager_db_path", str(tmp_path / "runtime.sqlite3"))
    registry = client.get("/api/v1/model-manager/registry")
    diagnostics = client.get("/api/v1/model-manager/diagnostics")
    monitoring = client.get("/api/v1/model-manager/monitoring")
    assert registry.status_code == 200
    assert registry.json()["models"] == []
    assert diagnostics.status_code == 200
    assert diagnostics.json()["status"] in {"ok", "warning"}
    assert monitoring.status_code == 200
