from fastapi.testclient import TestClient
from app.main import app


def test_health_and_ready():
    with TestClient(app) as client:
        health = client.get("/health")
        assert health.status_code == 200
        assert health.json()["status"] == "ok"
        assert health.json()["nutrient_model"] == "model_not_available"
        assert client.get("/ready").json()["status"] == "ready"
