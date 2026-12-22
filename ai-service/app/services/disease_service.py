from __future__ import annotations

from typing import Any
from PIL import Image

from app.core.config import settings
from app.models.disease_model import disease_classifier
from app.schemas.prediction import ClassPrediction, DiseaseResponse


GENERIC_ACTIONS = [
    "Compare the affected area with several leaves and check whether the pattern is spreading.",
    "Avoid handling healthy plants immediately after affected leaves; clean tools between plants.",
    "Confirm the result with a local agricultural specialist before applying any treatment.",
]


def _names(label: str) -> tuple[str, str]:
    parts = label.split("___", 1)
    if len(parts) != 2:
        return "Unknown", label.replace("_", " ").strip()
    plant = parts[0].replace("_", " ").replace(",", "").replace("(maize)", "")
    disease = parts[1].replace("_", " ").strip()
    return " ".join(plant.split()), " ".join(disease.split())


def analyze(image: Image.Image, quality: str, crop_name: str | None = None) -> DiseaseResponse:
    ranked = disease_classifier.predict(image, top_k=3)
    top = ranked[0]
    plant, disease = _names(top["label"])
    confidence = float(top["score"])
    predictions = []
    for item in ranked:
        item_plant, item_disease = _names(item["label"])
        predictions.append(ClassPrediction(plant=item_plant, disease=item_disease,
                                           confidence=float(item["score"])))
    low_confidence = confidence < settings.confidence_threshold
    crop_mismatch = crop_name and crop_name.strip().lower() not in plant.lower() and plant.lower() not in crop_name.strip().lower()
    if low_confidence:
        explanation = "The classifier score is below the configured review threshold; the image is inconclusive."
        warning = "Low model score. Retake a clear single-leaf photo and confirm with a qualified local agricultural specialist."
        recommendations = ["Upload a sharp, well-lit close-up of one leaf.", "Do not choose treatment based only on this result."]
    else:
        explanation = ("The model classifies the image as a healthy leaf in its supported dataset."
                      if disease.lower() == "healthy" else
                      f"The image most closely matches the model class '{disease}'. This is a screening result, not a confirmed diagnosis.")
        warning = "AI prediction only. Confirm the result with a qualified local specialist before treatment decisions."
        recommendations = GENERIC_ACTIONS.copy()
    if quality != "acceptable":
        warning = f"Image quality is {quality}; this can reduce reliability. Retake the photo before relying on the result. " + warning
    warning += " PlantVillage images are mostly controlled-background photos; performance on field images can be lower. This result is not a confirmed diagnosis."
    if disease_classifier.backend == "legacy-keras":
        warning += " The legacy model card reports 41.68% accuracy on its 511-image test set; treat its result as especially uncertain."
    if crop_mismatch:
        warning += f" The detected plant ({plant}) differs from the selected crop ({crop_name})."
    return DiseaseResponse(
        plant=plant, model_backend=disease_classifier.backend or "unknown", plant_type=plant, predicted_disease=disease, confidence=confidence,
        supported=not low_confidence,
        message="Low confidence. Retake a clear single-leaf photo." if low_confidence else None,
        top_predictions=predictions, explanation=explanation,
        recommendations=recommendations, preventive_actions=recommendations,
        symptoms=[explanation], image_quality_status=quality, warning=warning,
        disclaimer="AI screening only; not a confirmed agricultural diagnosis.",
    )
