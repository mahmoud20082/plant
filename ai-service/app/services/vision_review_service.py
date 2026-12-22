from __future__ import annotations

import base64
from io import BytesIO

from PIL import Image, ImageOps

from app.core.config import settings


def review_leaf_image(image: Image.Image, crop_name: str | None, language: str) -> str:
    """Ask Gemini for a cautious second opinion after the local model is unsure."""
    if not settings.gemini_api_key:
        raise RuntimeError("Gemini image review is not configured")

    # Downsize without cropping, keeping the full leaf and its surrounding cues.
    photo = ImageOps.contain(
        image.convert("RGB"), (1536, 1536), method=Image.Resampling.LANCZOS
    )
    encoded = BytesIO()
    photo.save(encoded, format="JPEG", quality=90, optimize=True)
    image_data = base64.b64encode(encoded.getvalue()).decode("ascii")

    lang = "Arabic" if language == "ar" else "English"
    crop_context = crop_name.strip() if crop_name and crop_name.strip() else "not provided"
    prompt = (
        "You are providing a cautious second opinion for a farmer's plant photo. "
        "Inspect the entire image, not just one spot. Identify the likely plant if visible, "
        "describe only visible symptoms, and state one or two plausible causes only when "
        "the visual evidence supports them. If the plant or cause is unclear, say so. "
        "Treat the supplied crop name only as a hint, never as ground truth. "
        "Give safe non-chemical next steps. Do not claim a confirmed diagnosis, invent "
        "laboratory results, or prescribe pesticide names or doses. Keep the reply under 120 words.\n"
        f"Reply in {lang}. Optional farmer-selected crop hint: {crop_context}."
    )
    from google import genai

    with genai.Client(api_key=settings.gemini_api_key, http_options={"timeout": 45000}) as client:
        interaction = client.interactions.create(
            model=settings.gemini_model,
            input=[
                {"type": "text", "text": prompt},
                {"type": "image", "data": image_data, "mime_type": "image/jpeg"},
            ],
            store=False,
            timeout=45.0,
        )
    result = (interaction.output_text or "").strip()
    if not result:
        raise RuntimeError("Gemini returned no text for the image review")
    return result[:2500]
