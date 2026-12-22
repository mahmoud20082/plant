from __future__ import annotations

from dataclasses import dataclass
from io import BytesIO

import numpy as np
from PIL import Image, ImageFilter, ImageOps, UnidentifiedImageError


ALLOWED_TYPES = {"image/jpeg", "image/png", "image/webp"}


@dataclass
class ImageInputError(Exception):
    message: str
    status_code: int = 422
    quality_status: str | None = None


def decode_image(raw: bytes, content_type: str | None, max_bytes: int):
    if not raw:
        raise ImageInputError("No image data was received.", 400)
    if len(raw) > max_bytes:
        raise ImageInputError(f"Image exceeds the {max_bytes // (1024 * 1024)} MB upload limit.", 413)
    mime = (content_type or "").split(";", 1)[0].strip().lower()
    if mime == "image/jpg":
        mime = "image/jpeg"
    if mime not in ALLOWED_TYPES:
        raise ImageInputError("Upload a JPEG, PNG, or WebP image.", 415)
    try:
        with Image.open(BytesIO(raw)) as source:
            source.verify()
        with Image.open(BytesIO(raw)) as source:
            image = ImageOps.exif_transpose(source).convert("RGB")
    except (UnidentifiedImageError, OSError, ValueError):
        raise ImageInputError("The uploaded file is not a readable image.", 422)
    return image


def assess_image_quality(image: Image.Image, blur_threshold: float) -> tuple[str, float | None]:
    width, height = image.size
    if min(width, height) < 96:
        return "low_resolution", None
    try:
        import cv2
        gray = cv2.cvtColor(np.asarray(image), cv2.COLOR_RGB2GRAY)
        score = float(cv2.Laplacian(gray, cv2.CV_64F).var())
    except ImportError:
        edges = image.convert("L").filter(ImageFilter.FIND_EDGES)
        score = float(np.asarray(edges, dtype=np.float32).var())
    if score < blur_threshold:
        return "blurry", score
    return "acceptable", score
