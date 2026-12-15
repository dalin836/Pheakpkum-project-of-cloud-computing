# Matching Words

A mobile Khmer vocabulary game scaffold for the I5 2026-2027 Semester 1 project.

## Project layout

- `frontend/` - Flutter app for Android and iOS. Screens, game features, API access, and shared app configuration live under `lib/`.
- `backend/` - FastAPI service, versioned API routes, PostgreSQL-ready SQLAlchemy models, and API tests.

The linked [Khmer-NLP-Tools](https://github.com/IDRI-LAB/Khmer-NLP-Tools) project is a Python Khmer NLP library. It can be evaluated later for word segmentation; it is not required to run this scaffold.

## Run the API

```bash
cd backend
python -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
uvicorn app.main:app --reload
```

The API starts without PostgreSQL. `GET /api/v1/health` returns the service status, and `GET /api/v1/levels` currently returns an empty list until level content is added. Set `DATABASE_URL` from `backend/.env.example` when a PostgreSQL database is available.

## Run the mobile app

```bash
cd frontend
flutter run
```

For an Android emulator, the API base URL defaults to `http://10.0.2.2:8000/api/v1`. Override it for another device or host:

```bash
flutter run --dart-define=API_BASE_URL=http://YOUR_HOST:8000/api/v1
```

For Flutter web in Chrome, run the API and app with:

```bash
# Terminal 1, from backend/
uvicorn app.main:app --reload

# Terminal 2, from frontend/
flutter run -d chrome --dart-define=API_BASE_URL=http://127.0.0.1:8000/api/v1
```

The API allows CORS requests from localhost development origins for Flutter web.

## Validate

```bash
cd backend
pip install -r requirements-dev.txt
pytest
cd ../frontend
flutter analyze
flutter test
```
