# main.py – LanguaSea backend uygulamasının giriş noktası
#
# Bu dosya ne işe yarar?
# - FastAPI uygulamasını (app) oluşturur.
# - Mobil uygulamanın (Flutter) istek atacağı adresleri, yani endpoint'leri tanımlar.
# - Sunucu çalıştırılırken ilk okunan dosya budur.
#
# Çalıştırma (backend klasöründe, sanal ortam etkinken):
#   fastapi dev app/main.py --reload-dir app
# --reload-dir app: sadece app klasörünü izle. Böylece OneDrive .venv içindeki
# dosyalara dokunduğunda sunucu durmadan yeniden başlamaz.
#
# Her bölümün endpoint'leri ayrı dosyada durur ve burada uygulamaya eklenir:
# - assessments.py: seviye testi
# - profiles.py: kullanıcı profili
# - writing.py: Writing Assistant
# - progress.py: gelişim paneli
# - vocabulary.py: kelime tekrarı
# - grammar_coach.py: Grammar Coach (anlatım + alıştırma)
# - daily_plan.py: günlük öğrenme planı
# - weekly.py: haftalık hedef, seri ve rozetler

import os

from fastapi import FastAPI  # FastAPI kütüphanesinden uygulama sınıfını alıyoruz
from fastapi.middleware.cors import CORSMiddleware

from app.assessments import router as assessments_router
from app.daily_plan import router as daily_plan_router
from app.grammar_coach import router as grammar_coach_router
from app.profiles import router as profiles_router
from app.progress import router as progress_router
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


# Uygulamamız; bütün endpoint'ler bu nesneye eklenir
app = FastAPI(title="LanguaSea API", **docs_settings(os.getenv("APP_ENV")))

# CORS: tarayıcıda çalışan Flutter web'in bu sunucuya istek atabilmesi için izin.
# (Android/iOS uygulamaları CORS'tan etkilenmez.)
# - Geliştirmede: localhost / 127.0.0.1 üzerindeki her port (Flutter web her seferinde başka port açar)
# - Yayında: .env'deki CORS_ORIGINS (virgülle ayrılmış adresler)
app.add_middleware(
    CORSMiddleware,
    allow_origins=[origin.strip() for origin in os.getenv("CORS_ORIGINS", "").split(",") if origin.strip()],
    allow_origin_regex=r"http://(localhost|127\.0\.0\.1)(:\d+)?",
    allow_methods=["*"],
    allow_headers=["Authorization", "Content-Type"],
)

# Seviye testi endpoint'lerini uygulamaya ekle
app.include_router(assessments_router)

# Profil endpoint'lerini uygulamaya ekle
app.include_router(profiles_router)

# Writing Assistant endpoint'lerini uygulamaya ekle
app.include_router(writing_router)

# Gelişim paneli endpoint'ini uygulamaya ekle
app.include_router(progress_router)

# Kelime tekrarı endpoint'lerini uygulamaya ekle
app.include_router(vocabulary_router)

# Grammar Coach endpoint'lerini uygulamaya ekle
app.include_router(grammar_coach_router)

# Günlük plan endpoint'ini uygulamaya ekle
app.include_router(daily_plan_router)

# Haftalık hedef, seri ve rozet endpoint'ini uygulamaya ekle
app.include_router(weekly_router)


# "/" (ana adres) adresine gelen GET isteklerine bu fonksiyon cevap verir.
@app.get("/")
def merhaba():
    # Sözlük döndürüyoruz; FastAPI bunu otomatik olarak JSON'a çevirir.
    return {"mesaj": "Merhaba LanguaSea!"}
