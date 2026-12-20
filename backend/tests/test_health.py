from fastapi.testclient import TestClient

from app.main import app

client = TestClient(app)


def test_health_reports_api_process_status() -> None:
    response = client.get("/health")

    assert response.status_code == 200
    assert response.json() == {
        "status": "ok",
        "service": "m-riche-ai-api",
    }


def test_capabilities_do_not_claim_unconfigured_models() -> None:
    response = client.get("/api/v1/system/capabilities")

    assert response.status_code == 200
    payload = response.json()
    assert payload["api"]["available"] is True
    assert payload["chat"]["available"] is False
    assert payload["image"]["available"] is False
    assert payload["video"]["available"] is False
