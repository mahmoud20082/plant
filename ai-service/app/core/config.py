from __future__ import annotations

import os
from dataclasses import dataclass
from pathlib import Path
from dotenv import load_dotenv


load_dotenv(Path(__file__).resolve().parents[2] / ".env", override=False)


def _bool(name: str, default: bool) -> bool:
    value = os.getenv(name)
    return default if value is None else value.strip().lower() in {"1", "true", "yes", "on"}


@dataclass(frozen=True)
class Settings:
    service_name: str = os.getenv("SERVICE_NAME", "FarmMind AI Service")
    environment: str = os.getenv("ENVIRONMENT", "development")
    max_image_bytes: int = int(os.getenv("MAX_IMAGE_BYTES", str(10 * 1024 * 1024)))
    disease_model_backend: str = os.getenv("DISEASE_MODEL_BACKEND", "auto").lower()
    disease_model_id: str = os.getenv("DISEASE_MODEL_ID", "neghani/plantvillage-resnet18")
    disease_model_revision: str = os.getenv("DISEASE_MODEL_REVISION", "main")
    legacy_model_path: Path = Path(os.getenv("FARMMIND_MODEL_PATH", "model/plant_disease.keras"))
    legacy_labels_path: Path = Path(os.getenv("FARMMIND_LABELS_PATH", "model/labels.json"))
    nutrient_model_path: Path = Path(os.getenv("NUTRIENT_MODEL_PATH", "ml_models/nutrient_model.pt"))
    yield_model_path: Path = Path(os.getenv("YIELD_MODEL_PATH", "ml_models/yield_model.joblib"))
    confidence_threshold: float = float(os.getenv("DISEASE_MIN_CONFIDENCE", "0.50"))
    blur_threshold: float = float(os.getenv("IMAGE_BLUR_THRESHOLD", "35"))
    gemini_api_key: str | None = os.getenv("GEMINI_API_KEY")
    gemini_model: str = os.getenv("GEMINI_MODEL", "gemini-3.5-flash-lite")
    gemini_image_review_enabled: bool = _bool("GEMINI_IMAGE_REVIEW_ENABLED", True)
    internal_api_token: str | None = os.getenv("INTERNAL_API_TOKEN")
    auto_load_models: bool = _bool("AUTO_LOAD_MODELS", True)
    log_level: str = os.getenv("LOG_LEVEL", "INFO").upper()


settings = Settings()
