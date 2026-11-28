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
# Şimdilik sadece bir "Merhaba" endpoint'i var. Proje büyüdükçe
# seviye testi, Writing Assistant gibi bölümler ayrı dosyalara taşınacak.

from fastapi import FastAPI  # FastAPI kütüphanesinden uygulama sınıfını alıyoruz

app = FastAPI()  # Uygulamamız; bütün endpoint'ler bu nesneye eklenir


# "/" (ana adres) adresine gelen GET isteklerine bu fonksiyon cevap verir.
@app.get("/")
def merhaba():
    # Sözlük döndürüyoruz; FastAPI bunu otomatik olarak JSON'a çevirir.
    return {"mesaj": "Merhaba LanguaSea!"}
