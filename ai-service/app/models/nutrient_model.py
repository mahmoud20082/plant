"""Adapter contract for a future separately trained nutrient deficiency model.

No weights or validated dataset are currently shipped. The app must not substitute
its disease classifier. Add a model-specific preprocessing manifest and labels
before implementing this adapter's load/predict methods.
"""
from app.core.config import settings


class NutrientModel:
    def __init__(self) -> None:
        self.available = False
        self.status = "model_not_available"
        self.reason = "No separate validated nutrient-deficiency model is configured."

    def load_once(self) -> None:
        # A path existing by itself is not proof that an artifact is compatible or validated.
        self.available = False
        self.status = "model_not_available"


nutrient_model = NutrientModel()
