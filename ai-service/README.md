# FarmMind AI microservice

Python/FastAPI service for image classification and agricultural recommendations. It has no PostgreSQL connection and stores no users, farms, crops, or uploaded photos. Spring Boot remains the owner of authentication and farm data.

## Implemented features and limits

| Feature | Status |
|---|---|
| Plant disease screening | Auto mode prefers Hugging Face/PyTorch `neghani/plantvillage-resnet18`, then the local Keras artifact. Gemini reviews low-confidence results and can serve as the primary screening path when local native runtimes are blocked. Gemini output remains an uncertain visual review, not a confirmed diagnosis. |
| Nutrient deficiency | API and adapter boundary implemented; returns `model_not_available`. No separate validated nutrient model/dataset exists here. It never reuses the disease classifier. |
| Agricultural chatbot | Google Gen AI SDK Interactions API integration; requires `GEMINI_API_KEY`. Otherwise returns `provider_not_configured`. |
| Yield prediction | Inference endpoint loads only a trained artifact. Training pipeline uses a real CSV, a Random Forest, a holdout split, and outputs MAE/R². No artifact or training dataset is included, so prediction is unavailable until trained. |
| Fertilizer | Conservative advisory endpoint. It only echoes user supplied soil-lab guidance; without that, it requests missing inputs and returns no nutrient prescription or rate. |
| Irrigation | Rule-based qualitative decision only when a crop-specific target, current moisture, growth stage, and rainfall forecast are supplied. It never invents volumes or schedules. |

A model score is not a confirmed agricultural diagnosis or a calibrated probability. The plant model card reports 38 PlantVillage classes and lists Apache-2.0 for the model artifact. Its scores are self-reported, primarily from controlled dataset splits; the card describes much weaker performance on real-world photos. The legacy Keras model card reports 41.68% accuracy on its 511-image test set and warns that backgrounds can reduce performance. Auto mode surfaces this limitation in each result when it falls back to that model. PlantVillage image dataset rights are not clearly established by the dataset repository, so verify data rights separately before commercial use. Model: [Hugging Face model card](https://huggingface.co/neghani/plantvillage-resnet18). Its `config.json` class order and preprocessor are read from the repository; class labels are not guessed. Image uploads are read into memory and not saved by this service.

## Windows setup (CMD)

Python 3.11+ is recommended. From a CMD window:

```cmd
cd /d "C:\Users\NTG SCHOOL\Desktop\chel\ai-service"
python -m venv .venv
.venv\Scripts\activate.bat
python -m pip install --upgrade pip
python -m pip install -r requirements.txt
copy .env.example .env
```

For CPU-only PyTorch, install the matching CPU wheel from the [official PyTorch install selector](https://pytorch.org/get-started/locally/) if the default pip package is unsuitable for the PC. Then start the AI API:

```cmd
.venv\Scripts\activate.bat
python -m uvicorn main:app --host 0.0.0.0 --port 8000
```

`main.py:app` is retained for the existing run command; the modular entry point is `app.main:app`. Startup loads configured models once. The Hugging Face model is downloaded/cached on first use when the PyTorch adapter is available. If that fails in `auto` mode, the service tries the local `model/plant_disease.keras` plus matching `model/labels.json` if TensorFlow is installed. Use `DISEASE_MODEL_BACKEND=huggingface` to require PyTorch only, `keras` for the local legacy model, or `gemini` to bypass blocked local runtimes. In Gemini mode set `GEMINI_API_KEY` in `.env`. The service loads `ai-service/.env` on startup.

Check `http://localhost:8000/health` and `http://localhost:8000/docs`. `/health` reports each optional feature independently; `/ready` reports whether the API process is accepting requests.

## Configuration

Copy `.env.example` to `.env` and set environment values in the shell before launch (CMD does not load `.env` automatically unless a dotenv loader is added). Example:

```cmd
set "GEMINI_API_KEY=your-key-from-Google-AI-Studio"
set "GEMINI_MODEL=gemini-3.5-flash-lite"
```

Never commit `.env` or expose the Gemini key to Flutter/React. If `INTERNAL_API_TOKEN` is set, all AI feature endpoints require `X-FarmMind-Service-Token`; configure the same secret in Spring before enabling it. Health endpoints stay public. Production should expose the Python service only on a private network behind Spring Boot and use TLS at the network boundary.

## API

All `/api/v1/*` endpoints and the compatibility `/predict` accept optional service authentication as described above.

### Disease detection

`POST /api/v1/plant/disease-detection` accepts multipart `image`, optional `crop_name`, `growth_stage`, and `language`. It returns plant/disease, model score, top three classes, image quality, and safety warning. Scores below `DISEASE_MIN_CONFIDENCE` are marked `supported: false`; if `GEMINI_API_KEY` is configured and `GEMINI_IMAGE_REVIEW_ENABLED=true`, the full resized image is sent to Gemini for a separate text review. This can use the API quota. `vision_review_status` shows `ready`, `unavailable`, or `disabled`, with a user-safe reason if review failed. The Gemini review does not raise or replace the local model score and remains an uncertain second opinion. Blurry and very small images receive HTTP 422.

The current Spring Boot `ScanController` calls `POST /predict` with the field `file`; this endpoint remains available and returns `plant`, `plant_type`, `predicted_disease`, `confidence`, `symptoms`, `preventive_actions`, and `disclaimer`, plus the richer analysis fields. It does not create a database or persist the uploaded photo.

Example:

```cmd
curl -X POST http://localhost:8000/api/v1/plant/disease-detection -F "image=@leaf.jpg" -F "crop_name=Tomato"
```

### Nutrient analysis

`POST /api/v1/plant/nutrient-analysis` accepts multipart `image`, `crop_name`, optional `growth_stage`, `soil_n`, `soil_p`, `soil_k`, and `soil_ph`. It returns HTTP 503 `model_not_available` until a separate validated nutrient model is added.

### Chatbot

`POST /api/v1/chat` accepts `message`, `language` (`en`/`ar`), optional crop/soil/weather context, and a bounded conversation history. It returns HTTP 503 when `GEMINI_API_KEY` is missing. It asks Gemini to avoid inventing measurements or giving pesticide dosages. Weather should be supplied by Spring; this AI service does not invent a forecast.

### Yield

`POST /api/v1/yield/predict` accepts crop, area, soil, climate, irrigation, fertilizer, and optional historical yield. Until a trained artifact exists it returns HTTP 503 `model_not_available`; it never produces example predictions as real results.

Training requires your own licensed CSV with these columns:

```text
crop_type,farm_area_ha,soil_type,soil_ph,temperature_c,humidity_pct,rainfall_mm,irrigation_count,fertilizer_n,fertilizer_p,fertilizer_k,historical_yield_tons_per_ha,yield_tons_per_hectare
```

At least 30 labeled records are required; more geographically representative rows are strongly preferable. From `ai-service`:

```cmd
python scripts\train_yield_model.py path\to\licensed_yield_data.csv
```

Review the holdout MAE and R² before using the artifact; the API does not claim a confidence interval.

### Fertilizer and irrigation

`POST /api/v1/fertilizer/recommendations` accepts crop, growth stage, lab NPK/pH, soil type, area, region, and optional soil-lab guidance. Without crop/region-specific lab or extension guidance, it returns an empty recommendations list and explicit missing information; it does not invent rates.

`POST /api/v1/irrigation/recommendations` accepts crop, growth stage, current soil moisture, a crop-specific target, and rainfall forecast. Missing values are listed. It gives qualitative guidance only and never calculates water volume from incomplete data.

## Development and tests

```cmd
python -m pytest -q
```

Tests mock the disease model and do not download model weights or call Gemini. They check the Spring-compatible response, validation, unavailable feature paths, and safe recommendation behavior. Real model accuracy must be evaluated against held-out and field datasets before deployment.

## Docker

```cmd
docker build -t farmmind-ai .
docker run --rm -p 8000:8000 --env-file .env -v "%cd%/ml_models:/app/ml_models" -v "%cd%/.hf-cache:/app/.hf-cache" farmmind-ai
```

The container has no database. Do not mount uploaded photo directories; the API does not save uploads.
