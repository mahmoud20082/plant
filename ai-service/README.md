# AI service model setup

FarmMind uses a trained PlantVillage EfficientNet classifier. Its checkpoint is excluded from Git because it is about 39 MB. Download it and generate the matching labels before starting the service:

```powershell
powershell -ExecutionPolicy Bypass -File .\setup_model.ps1
```

The checkpoint expects RGB 224×224 pixels in the 0–255 range and returns scores for 38 PlantVillage classes. It was trained on PlantVillage images; accuracy may be lower for field photos with complex backgrounds. Treat results as an initial screening, not a confirmed diagnosis. The model is published under Apache-2.0: [model card and files](https://huggingface.co/Nefflymicn/PlantVillage-plant-disease-detection).

Run from this directory:

```powershell
py -3.11 -m venv .venv
.\.venv\Scripts\Activate.ps1
pip install -r requirements.txt
uvicorn main:app --reload --port 8000
```

The API accepts `POST /predict` as multipart form-data field `file`. It requires a real trained checkpoint and matching labels file. Unclear, unsupported, or low-confidence images are rejected or flagged rather than presented as a confirmed diagnosis.

