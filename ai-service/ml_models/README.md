# Model artifacts

Model binaries are not committed. The default disease adapter loads the verified Hugging Face model configured in `.env` and checks its 38 `id2label` entries at startup. A local legacy Keras artifact is used only as an auto-mode fallback when the PyTorch model cannot be loaded.

There is no nutrient-deficiency model or FarmMind-owned yield model in this repository. Do not copy the disease weights into the nutrient slot. For yield, train from a documented, licensed dataset with `python scripts/train_yield_model.py path	o\yield.csv`; the trainer requires a real target column and writes `yield_model.joblib`. The API returns `model_not_available` until that artifact exists.
