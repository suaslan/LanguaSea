# Çalıştırma: fastapi dev app/main.py --reload-dir app
# (--reload-dir: OneDrive .venv içindeki dosyalara dokunduğunda sunucu gereksiz yeniden başlamasın.)

import os
from contextlib import asynccontextmanager

from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware

from app.assessments import router as assessments_router
from app.daily_plan import router as daily_plan_router
from app.db import close_pool
from app.grammar_coach import router as grammar_coach_router
from app.profiles import router as profiles_router
from app.progress import router as progress_router
from app.reading import router as reading_router
from app.vocabulary import router as vocabulary_router
from app.weekly import router as weekly_router
from app.writing import router as writing_router

def docs_settings(app_env):
    # API belge sayfaları (/docs, /redoc, /openapi.json) geliştirmede açıktır.
    # Yayında (APP_ENV=production) kapatılır: bütün endpoint'lerin listesini herkese göstermemek için
    # (README 10.1).
    if app_env == "production":
        return {"docs_url": None, "redoc_url": None, "openapi_url": None}
    return {}


@asynccontextmanager
async def lifespan(_app):
    yield
    close_pool()


app = FastAPI(title="LanguaSea API", lifespan=lifespan, **docs_settings(os.getenv("APP_ENV")))

app.add_middleware(
    CORSMiddleware,
    allow_origins=[origin.strip() for origin in os.getenv("CORS_ORIGINS", "").split(",") if origin.strip()],
    allow_origin_regex=r"http://(localhost|127\.0\.0\.1)(:\d+)?",
    allow_methods=["*"],
    allow_headers=["Authorization", "Content-Type"],
)

app.include_router(assessments_router)

app.include_router(profiles_router)

app.include_router(writing_router)

app.include_router(progress_router)

app.include_router(vocabulary_router)

app.include_router(grammar_coach_router)

app.include_router(reading_router)

app.include_router(daily_plan_router)

app.include_router(weekly_router)


@app.get("/")
def merhaba():
    return {"mesaj": "Merhaba LanguaSea!"}
