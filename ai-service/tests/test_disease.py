import io
from dataclasses import replace
import numpy as np
from PIL import Image
from fastapi.testclient import TestClient
from app.main import app
from app.models.disease_model import disease_classifier
from app.api.routes import disease_detection


def _sharp_leaf_like_image():
    rng = np.random.default_rng(8)
    pixels = rng.integers(20, 235, size=(256, 256, 3), dtype=np.uint8)
    return Image.fromarray(pixels)


def test_legacy_route_keeps_spring_response_contract(monkeypatch):
    disease_classifier.labels = ["Tomato___Early_blight"]
    disease_classifier.backend = "test-double"
    disease_classifier.model = object()
    monkeypatch.setattr(disease_classifier, "predict", lambda image, top_k=3: [
        {"label": "Tomato___Early_blight", "score": 0.91},
        {"label": "Tomato___healthy", "score": 0.06},
        {"label": "Potato___Early_blight", "score": 0.03},
    ])
    output = io.BytesIO()
    _sharp_leaf_like_image().save(output, format="JPEG")
    with TestClient(app) as client:
        response = client.post("/predict", files={"file": ("leaf.jpg", output.getvalue(), "image/jpeg")})
    assert response.status_code == 200
    body = response.json()
    assert body["plant"] == "Tomato"
    assert body["plant_type"] == "Tomato"
    assert body["supported"] is True
    assert body["predicted_disease"] == "Early blight"
    assert len(body["top_predictions"]) == 3
    assert body["image_quality_status"] == "acceptable"
    assert body["disclaimer"]


def test_missing_image_is_rejected():
    with TestClient(app) as client:
        response = client.post("/predict")
    assert response.status_code == 400
    assert response.json()["success"] is False


def test_low_confidence_is_explicit(monkeypatch):
    disease_classifier.model = object()
    disease_classifier.labels = ["Tomato___Early_blight"]
    monkeypatch.setattr(disease_classifier, "predict", lambda image, top_k=3: [
        {"label": "Tomato___Early_blight", "score": 0.32},
        {"label": "Tomato___healthy", "score": 0.28},
        {"label": "Potato___Early_blight", "score": 0.20},
    ])
    output = io.BytesIO()
    _sharp_leaf_like_image().save(output, format="JPEG")
    with TestClient(app) as client:
        response = client.post("/api/v1/plant/disease-detection", files={"image": ("leaf.jpg", output.getvalue(), "image/jpeg")})
    assert response.status_code == 200
    assert response.json()["supported"] is False
    assert "Low model score" in response.json()["warning"]


def test_gemini_second_opinion_is_added_for_low_confidence(monkeypatch):
    disease_classifier.model = object()
    disease_classifier.labels = ["Tomato___Early_blight"]
    monkeypatch.setattr(disease_classifier, "predict", lambda image, top_k=3: [
        {"label": "Tomato___Early_blight", "score": 0.32},
        {"label": "Tomato___healthy", "score": 0.28},
        {"label": "Potato___Early_blight", "score": 0.20},
    ])
    monkeypatch.setattr(disease_detection, "settings", replace(
        disease_detection.settings, gemini_image_review_enabled=True, gemini_api_key="test-key"
    ))
    monkeypatch.setattr(disease_detection, "review_leaf_image", lambda image, crop, language: "Visible brown lesions; uncertain cause.")

    output = io.BytesIO()
    _sharp_leaf_like_image().save(output, format="JPEG")
    with TestClient(app) as client:
        response = client.post("/predict", data={"language": "en", "crop_name": "Tomato"},
                               files={"file": ("leaf.jpg", output.getvalue(), "image/jpeg")})

    assert response.status_code == 200
    body = response.json()
    assert body["supported"] is False
    assert body["vision_review_status"] == "ready"
    assert "Visible brown lesions" in body["vision_review"]


def test_low_confidence_explains_missing_gemini_key(monkeypatch):
    disease_classifier.model = object()
    disease_classifier.labels = ["Tomato___Early_blight"]
    monkeypatch.setattr(disease_classifier, "predict", lambda image, top_k=3: [
        {"label": "Tomato___Early_blight", "score": 0.32},
        {"label": "Tomato___healthy", "score": 0.28},
        {"label": "Potato___Early_blight", "score": 0.20},
    ])
    monkeypatch.setattr(disease_detection, "settings", replace(
        disease_detection.settings, gemini_image_review_enabled=True, gemini_api_key=None
    ))

    output = io.BytesIO()
    _sharp_leaf_like_image().save(output, format="JPEG")
    with TestClient(app) as client:
        response = client.post("/predict", data={"language": "en"},
                               files={"file": ("leaf.jpg", output.getvalue(), "image/jpeg")})

    assert response.status_code == 200
    body = response.json()
    assert body["vision_review_status"] == "unavailable"
    assert "key is not configured" in body["vision_review"]


def test_gemini_reviews_image_when_local_runtime_is_unavailable(monkeypatch):
    disease_classifier.model = None
    disease_classifier.labels = []
    disease_classifier.backend = None
    disease_classifier.load_error = "Windows blocked a local runtime DLL"
    monkeypatch.setattr(disease_detection, "settings", replace(
        disease_detection.settings, gemini_image_review_enabled=True, gemini_api_key="test-key"
    ))
    monkeypatch.setattr(disease_detection, "review_leaf_image", lambda image, crop, language: "Likely tomato leaf with visible brown spotting; cause is uncertain.")

    output = io.BytesIO()
    _sharp_leaf_like_image().save(output, format="JPEG")
    with TestClient(app) as client:
        response = client.post("/predict", data={"language": "en"},
                               files={"file": ("leaf.jpg", output.getvalue(), "image/jpeg")})

    assert response.status_code == 200
    body = response.json()
    assert body["supported"] is False
    assert body["model_backend"] == "gemini-vision"
    assert body["confidence"] == 0
    assert body["vision_review_status"] == "ready"
    assert "cause is uncertain" in body["vision_review"]
