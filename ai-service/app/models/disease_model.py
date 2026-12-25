from __future__ import annotations

import importlib.util
import json
import logging
import threading
from pathlib import Path
from typing import Any

import numpy as np
from PIL import Image, ImageOps

from app.core.config import settings

logger = logging.getLogger(__name__)


class DiseaseModelUnavailable(RuntimeError):
    pass


class DiseaseClassifier:
    """Replaceable HF/PyTorch classifier with a local Keras compatibility adapter."""

    def __init__(self) -> None:
        self.backend: str | None = None
        self.model: Any = None
        self.processor: Any = None
        self.labels: list[str] = []
        self.load_error: str | None = None
        self._lock = threading.Lock()

    @property
    def ready(self) -> bool:
        return self.model is not None and bool(self.labels)

    def load_once(self) -> None:
        if self.ready:
            return
        with self._lock:
            if self.ready:
                return
            backend = settings.disease_model_backend
            errors: list[str] = []
            if backend not in {"auto", "huggingface", "keras", "gemini"}:
                self.load_error = f"Unsupported DISEASE_MODEL_BACKEND: {backend}"
                return
            if backend == "gemini":
                self.backend = "gemini-vision"
                self.load_error = "Remote Gemini vision mode is selected."
                logger.info("Using Gemini vision fallback without loading local runtimes")
                return
            if backend in {"auto", "huggingface"}:
                try:
                    self._load_huggingface()
                    return
                except Exception as exc:
                    errors.append(f"Hugging Face/PyTorch model: {exc}")
                    logger.exception("Could not load configured Hugging Face disease model")
                    if backend == "huggingface":
                        self.load_error = errors[-1]
                        return
            if backend in {"auto", "keras"}:
                try:
                    self._load_legacy_keras()
                    return
                except Exception as exc:
                    errors.append(f"Local Keras model: {exc}")
                    logger.exception("Could not load legacy local disease model")
            self.load_error = "; ".join(errors) or "No supported classifier is configured."

    def _load_huggingface(self) -> None:
        from transformers import AutoImageProcessor, AutoModelForImageClassification
        import torch

        processor = AutoImageProcessor.from_pretrained(
            settings.disease_model_id, revision=settings.disease_model_revision
        )
        model = AutoModelForImageClassification.from_pretrained(
            settings.disease_model_id, revision=settings.disease_model_revision
        )
        model.eval()
        device_name = "cuda" if torch.cuda.is_available() else "cpu"
        model.to(device_name)
        id2label = model.config.id2label
        labels = [id2label[index] if index in id2label else id2label[str(index)]
                  for index in range(model.config.num_labels)]
        if len(labels) != 38 or len(set(labels)) != len(labels):
            raise ValueError("Model config must provide 38 unique id2label classes")
        self.model = model
        self.processor = (processor, device_name)
        self.labels = labels
        self.backend = "huggingface-pytorch"
        logger.info("Loaded disease model id=%s revision=%s classes=%d device=%s",
                    settings.disease_model_id, settings.disease_model_revision,
                    len(labels), device_name)

    def _load_legacy_keras(self) -> None:
        if not settings.legacy_model_path.is_file():
            raise FileNotFoundError(f"Model file not found: {settings.legacy_model_path}")
        if not settings.legacy_labels_path.is_file():
            raise FileNotFoundError(f"Labels file not found: {settings.legacy_labels_path}")
        import tensorflow as tf
        labels = json.loads(settings.legacy_labels_path.read_text(encoding="utf-8"))
        model = tf.keras.models.load_model(settings.legacy_model_path)
        if not isinstance(labels, list) or len(labels) != int(model.output_shape[-1]):
            raise ValueError("Local labels count does not match model output classes")
        self.model = model
        self.labels = labels
        self.backend = "legacy-keras"
        logger.info("Loaded local legacy disease model classes=%d", len(labels))

    def predict(self, image: Image.Image, top_k: int = 3) -> list[dict[str, Any]]:
        if not self.ready:
            raise DiseaseModelUnavailable(self.load_error or "Disease model is not ready")
        # Keep the full photo visible to the classifier. Padding preserves its
        # aspect ratio instead of stretching it or cropping off the leaf edges.
        full_frame = ImageOps.pad(
            image.convert("RGB"),
            (224, 224),
            method=Image.Resampling.BICUBIC,
            color=(124, 116, 104),
            centering=(0.5, 0.5),
        )
        if self.backend == "huggingface-pytorch":
            import torch
            processor, device = self.processor
            inputs = processor(images=full_frame, return_tensors="pt")
            inputs = {key: value.to(device) for key, value in inputs.items()}
            with torch.inference_mode():
                logits = self.model(**inputs).logits[0]
                scores = torch.softmax(logits, dim=-1).detach().cpu().numpy()
        else:
            tensor = np.asarray(full_frame, dtype=np.float32)[None, ...]
            scores = np.asarray(self.model.predict(tensor, verbose=0))[0]
            scores = _probabilities(scores)
        if len(scores) != len(self.labels):
            raise DiseaseModelUnavailable("Model output count does not match its verified labels")
        indices = np.argsort(scores)[::-1][:top_k]
        return [{"label": self.labels[int(index)], "score": float(scores[index])}
                for index in indices]


def _probabilities(values: np.ndarray) -> np.ndarray:
    values = np.asarray(values, dtype=np.float64)
    if np.any(values < 0) or not np.isclose(values.sum(), 1.0, atol=0.02):
        values = np.exp(values - np.max(values))
    total = values.sum()
    if not np.isfinite(total) or total <= 0:
        raise ValueError("Model returned invalid class scores")
    return values / total


disease_classifier = DiseaseClassifier()
