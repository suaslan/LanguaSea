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


from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware

from app.assessments import router as assessments_router
from app.profiles import router as profiles_router

app = FastAPI(title="LanguaSea API")

# Flutter Web'in yerel geliştirme sunucusundan gelen isteklere izin ver.
app.add_middleware(
    CORSMiddleware,
    allow_origin_regex=r"^http://(localhost|127\.0\.0\.1)(:\d+)?$",
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# Seviye testi endpoint'leri
app.include_router(assessments_router)
app.include_router(profiles_router)


@app.get("/")
def merhaba():
    return {"mesaj": "Merhaba LanguaSea!"}
