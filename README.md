# FarmMind — Smart Agriculture MVP

FarmMind is a Flutter client, Spring Boot/PostgreSQL API, and separate FastAPI plant-analysis service.

## Project layout

- `frontend/farm_mind` — Flutter app
- `frontend/web` — React/TypeScript responsive SaaS web prototype
- `backend/demo (4)/demo` — Spring Boot REST API
- `database` — PostgreSQL schema and Docker Compose setup
- `ai-service` — FastAPI classifier adapter

## Local setup (Windows)

Run each service in its own CMD window. Start PostgreSQL first, then the API, AI service, and Flutter app. The app stores its login token and selected language locally; backend session tokens are cleared when the API restarts.

### PostgreSQL

Use an existing local PostgreSQL server, or copy `.env.example` to `.env`, replace the sample password, then start the bundled database:

```cmd
copy .env.example .env
docker compose -f database\docker-compose.yml up -d
```

The `.env` file configures Docker Compose only. Keep it local; Git ignores it. For an existing PostgreSQL instance, create a `farmmind` database and login role, or set `DATABASE_URL`, `DATABASE_USERNAME`, and `DATABASE_PASSWORD` to credentials for your existing role.

### Backend

In a new CMD window, set the database values for that terminal. Use the same password configured for the `farmmind` role in PostgreSQL:

```cmd
cd /d "backend\demo (4)\demo"
set "DATABASE_URL=jdbc:postgresql://localhost:5432/farmmind"
set "DATABASE_USERNAME=farmmind"
set "DATABASE_PASSWORD=your-local-database-password"
mvnw.cmd spring-boot:run
```

Do not commit real passwords. The Spring configuration requires `DATABASE_PASSWORD` to be provided through the environment.

### AI service

Python 3.11 is recommended for the pinned TensorFlow dependency:

Download the real PlantVillage EfficientNet model and its matching labels before starting the AI service:

```cmd
cd /d ai-service
powershell -ExecutionPolicy Bypass -File setup_model.ps1
py -3.11 -m venv .venv
.venv\Scripts\activate.bat
python -m pip install -r requirements.txt
python -m uvicorn main:app --host 0.0.0.0 --port 8000
```

Open `http://localhost:8000/health` to inspect analysis readiness. If Windows blocks the local PyTorch/TensorFlow DLLs, set `DISEASE_MODEL_BACKEND=gemini` in `ai-service/.env` and configure `GEMINI_API_KEY` there. Gemini then reviews the uploaded image and labels its result as an uncertain visual screening. When running in an Android emulator, use `--dart-define=AI_SERVICE_URL=http://10.0.2.2:8000`; Chrome uses `http://localhost:8000` by default. Keep the AI process running while scanning. See `ai-service/README.md` for model details and limitations.

### Flutter app

For an Android emulator:

```cmd
cd /d frontend\farm_mind
flutter pub get
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8080
```

For Flutter desktop, the default API URL is `http://localhost:8080`.

### React web app

Run the responsive web prototype in a separate CMD window:

```cmd
cd /d "C:\Users\NTG SCHOOL\Desktop\chel\frontend\web"
npm install
npm run dev
```

Open the local address Vite prints (normally `http://localhost:5173`). Set `VITE_API_BASE_URL` in a local `.env` file to point the typed API client at another backend URL. The current dashboard uses clearly labeled illustrative data; pages for the other commercial modules explain their integration status rather than claiming to have live data. The web app includes an installable manifest and a small offline shell cache; API responses are never cached.

## API overview

- `POST /api/auth/register`, `POST /api/auth/login`
- `POST /api/auth/logout`
- `GET/POST/GET by id/PUT/DELETE /api/farms`
- `GET/POST/GET by id/PUT/DELETE /api/crops`
- `POST /api/scans` (multipart image, optional `cropId`), `GET /api/scans/{cropId}`
- `POST /api/irrigation`, `GET /api/irrigation/{cropId}`
- `POST /api/soil-measurements`, `GET /api/soil-measurements/{cropId}`
- `GET /api/dashboard/{farmId}`
- `GET /api/irrigation/recommendation/{cropId}?soilMoisture=...`
- `GET /api/weather`
- `GET/POST /api/crops/{cropId}/observations`
- `GET/POST /api/crops/{cropId}/reminders`, `PATCH /api/crops/{cropId}/reminders/{reminderId}`

Farm records can include GPS latitude/longitude so weather and irrigation use the selected farm coordinates. Weather and reverse-geocoding need an internet connection. If weather cannot be reached, the UI reports that and manual soil measurements remain usable. Crop reminders are stored and shown inside the app; they do not yet schedule operating-system push notifications while the app is closed.

If a crop has no manual soil reading, irrigation guidance can show a clearly labeled qualitative estimate after an irrigation is recorded and the farm soil type is selected. It uses the last watering time, soil texture, crop/stage, and available forecast; it is not a sensor reading or a confirmed moisture percentage. Irrigation records without a sensor now store `soilMoisture: null`; startup migrates existing databases to allow this and converts older records explicitly marked as having no sensor to `NULL`.

Authenticated routes use `Authorization: Bearer <token>`. Passwords are BCrypt-hashed. MVP session tokens are in memory and reset when the backend restarts. Uploaded scan images are stored under the configured upload directory, which is ignored by Git. The database schema is updated by Hibernate in development; `database/schema.sql` documents the tables and relationships.
