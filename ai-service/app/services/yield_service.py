from __future__ import annotations

from pathlib import Path
from typing import Any
from app.core.config import settings
from app.schemas.prediction import YieldRequest


FEATURES = ["crop_type", "farm_area_ha", "soil_type", "soil_ph", "temperature_c",
            "humidity_pct", "rainfall_mm", "irrigation_count", "fertilizer_n",
            "fertilizer_p", "fertilizer_k", "historical_yield_tons_per_ha"]
TARGET = "yield_tons_per_hectare"


class YieldModel:
    def __init__(self) -> None:
        self.pipeline: Any = None
        self.load_error: str | None = None

    def load_once(self) -> None:
        if not settings.yield_model_path.is_file():
            self.load_error = "No trained yield model is installed. Train one from documented local data first."
            return
        try:
            import joblib
            bundle = joblib.load(settings.yield_model_path)
            self.pipeline = bundle["pipeline"]
            if bundle.get("features") != FEATURES:
                raise ValueError("Yield model feature manifest does not match this API version")
            self.load_error = None
        except Exception as exc:
            self.pipeline = None
            self.load_error = f"Yield model could not be loaded: {exc}"

    def predict(self, request: YieldRequest) -> float:
        if self.pipeline is None:
            raise RuntimeError(self.load_error or "Yield model is unavailable")
        row = request.model_dump()
        import pandas as pd
        prediction = float(self.pipeline.predict(pd.DataFrame([row], columns=FEATURES))[0])
        if not (prediction >= 0 and prediction < 1_000_000):
            raise ValueError("Yield model returned an invalid estimate")
        return prediction


yield_model = YieldModel()
