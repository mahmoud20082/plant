import io
import numpy as np
from PIL import Image
from fastapi.testclient import TestClient
from app.main import app
from app.services.yield_service import yield_model
from app.services.nutrient_service import nutrient_status


def test_yield_is_unavailable_without_a_trained_artifact():
    yield_model.pipeline = None
    yield_model.load_error = "No trained yield model is installed."
    with TestClient(app) as client:
        response = client.post("/api/v1/yield/predict", json={
            "crop_type": "Tomato", "farm_area_ha": 1, "soil_type": "loam",
            "soil_ph": 6.5, "temperature_c": 24, "humidity_pct": 60,
            "rainfall_mm": 100,
        })
    assert response.status_code == 503
    assert response.json()["detail"]["status"] == "model_not_available"


def test_nutrient_analysis_never_reuses_disease_model():
    output = io.BytesIO()
    np.random.default_rng(2)
    Image.fromarray(np.random.default_rng(2).integers(0, 255, (256, 256, 3), dtype=np.uint8)).save(output, format="JPEG")
    with TestClient(app) as client:
        response = client.post("/api/v1/plant/nutrient-analysis", data={"crop_name": "Tomato"},
                               files={"image": ("leaf.jpg", output.getvalue(), "image/jpeg")})
    assert response.status_code == 503
    assert response.json()["detail"]["status"] == "model_not_available"
    assert nutrient_status()["available"] is False


def test_fertilizer_requires_region_specific_lab_guidance():
    with TestClient(app) as client:
        response = client.post("/api/v1/fertilizer/recommendations", json={"crop_type": "Tomato"})
    assert response.status_code == 200
    body = response.json()
    assert body["recommendations"] == []
    assert "Region-specific soil-lab or extension recommendation" in body["missing_information"]


def test_irrigation_requires_crop_target_and_field_measurements():
    with TestClient(app) as client:
        response = client.post("/api/v1/irrigation/recommendations", json={
            "crop_type": "Tomato", "soil_moisture_pct": 32,
        })
    assert response.status_code == 200
    assert response.json()["data_quality"] == "insufficient"
    assert "Crop- and stage-specific target moisture" in response.json()["missing_information"]
