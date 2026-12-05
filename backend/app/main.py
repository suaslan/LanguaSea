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

from fastapi import FastAPI  # FastAPI kütüphanesinden uygulama sınıfını alıyoruz

from app.assessments import router as assessments_router
from app.profiles import router as profiles_router
from app.progress import router as progress_router
from app.vocabulary import router as vocabulary_router
from app.writing import router as writing_router

app = FastAPI(title="LanguaSea API")  # Uygulamamız; bütün endpoint'ler bu nesneye eklenir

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


# "/" (ana adres) adresine gelen GET isteklerine bu fonksiyon cevap verir.
@app.get("/")
def merhaba():
    # Sözlük döndürüyoruz; FastAPI bunu otomatik olarak JSON'a çevirir.
    return {"mesaj": "Merhaba LanguaSea!"}
