import os

# Endpoint tests must never download or load real model weights.
os.environ["AUTO_LOAD_MODELS"] = "false"
os.environ.pop("INTERNAL_API_TOKEN", None)
os.environ["GEMINI_API_KEY"] = ""
os.environ["GEMINI_IMAGE_REVIEW_ENABLED"] = "false"
