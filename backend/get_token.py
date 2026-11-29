# get_token.py – Test kullanıcısı için oturum belirteci (token) alır
#
# Bu dosya ne işe yarar?
# - SADECE GELİŞTİRME İÇİN: .env'deki test kullanıcısıyla Supabase Auth'a giriş yapar
#   ve endpoint'leri /docs sayfasında denemek için bir token yazdırır.
# - Gerçek uygulamada giriş işini Flutter yapar; bu dosyaya ihtiyaç kalmaz.
# - Token yaklaşık 1 saat geçerlidir. Token'ı kimseyle paylaşma.
#
# Çalıştırma (backend klasöründe, sanal ortam etkinken):
#   python get_token.py

import os

import httpx
from dotenv import load_dotenv

load_dotenv()

REQUIRED = ["SUPABASE_URL", "SUPABASE_PUBLISHABLE_KEY", "TEST_USER_EMAIL", "TEST_USER_PASSWORD"]
missing = [name for name in REQUIRED if not os.getenv(name, "").strip()]

if missing:
    print("Eksik bilgi var. .env dosyasında şu satırlar boş ya da yok:")
    for name in missing:
        print("  -", name)
else:
    url = os.getenv("SUPABASE_URL").strip().rstrip("/") + "/auth/v1/token?grant_type=password"
    response = httpx.post(
        url,
        headers={"apikey": os.getenv("SUPABASE_PUBLISHABLE_KEY").strip()},
        json={
            "email": os.getenv("TEST_USER_EMAIL").strip(),
            "password": os.getenv("TEST_USER_PASSWORD").strip(),
        },
        timeout=10,
    )
    if response.status_code == 200:
        print("Giriş başarılı. /docs sayfasında 'Authorize' butonuna şu token'ı yapıştır:\n")
        print(response.json()["access_token"])
    else:
        print("Giriş başarısız. Durum kodu:", response.status_code)
        print("Sebep:", response.json().get("msg") or response.json().get("error_description") or response.text)
