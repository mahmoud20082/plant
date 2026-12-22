from fastapi.testclient import TestClient
from app.main import app


def test_chatbot_reports_missing_api_key():
    with TestClient(app) as client:
        response = client.post("/api/v1/chat", json={"message": "Why are my leaves yellow?", "language": "en"})
    assert response.status_code == 503
    assert response.json()["detail"]["status"] == "provider_not_configured"
