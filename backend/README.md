# LifeHub Backend (FastAPI + MongoDB)

Backend for social collaboration features:

- auth (register/login/me)
- friends (requests + accept/reject + list)
- shared lists and shared tasks
- buddy streaks and check-ins

## 1) Create virtual environment

```powershell
cd backend
python -m venv .venv
.venv\Scripts\Activate.ps1
```

## 2) Install dependencies

```powershell
pip install -r requirements.txt
```

## 3) Configure environment

Copy `.env.example` to `.env` and update values.

## 4) Run API

```powershell
uvicorn app.main:app --reload
```

Base URL: `http://127.0.0.1:8000`

Swagger: `http://127.0.0.1:8000/docs`
