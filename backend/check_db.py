# check_db.py – Veritabanı bağlantısını test eder
#
# Bu dosya ne işe yarar?
# - .env dosyasındaki DB_HOST, DB_PORT, DB_NAME, DB_USER ve DB_PASSWORD
#   bilgileriyle Supabase veritabanına bağlanmayı dener.
# - Başarılıysa PostgreSQL sürümünü yazar; başarısızsa hatanın sebebini gösterir.
# - Güvenlik: şifreyi ASLA ekrana yazdırmaz.
#
# Çalıştırma (backend klasöründe, sanal ortam etkinken):
#   python check_db.py

import os

import psycopg
from dotenv import load_dotenv

# .env dosyasını oku; içindeki değerler ortam değişkeni olarak yüklenir
load_dotenv()

# Gereken bilgiler ve .env içindeki adları
REQUIRED = ["DB_HOST", "DB_PORT", "DB_NAME", "DB_USER", "DB_PASSWORD"]

# Eksik olan var mı? Varsa hangileri olduğunu söyle
missing = [name for name in REQUIRED if not os.getenv(name)]

if missing:
    print("Eksik bilgi var. .env dosyasında şu satırlar bulunamadı:")
    for name in missing:
        print("  -", name)
else:
    # Şifre hariç bilgileri göster (kontrol kolaylığı için)
    print("Sunucu   :", os.getenv("DB_HOST"))
    print("Kullanıcı:", os.getenv("DB_USER"))
    try:
        # Bilgileri tek tek vererek bağlan (şifre URL içinde olmadığı için
        # özel karakterler sorun çıkarmaz)
        with psycopg.connect(
            host=os.getenv("DB_HOST"),
            port=os.getenv("DB_PORT"),
            dbname=os.getenv("DB_NAME"),
            user=os.getenv("DB_USER"),
            password=os.getenv("DB_PASSWORD"),
            connect_timeout=10,
        ) as connection:
            result = connection.execute("SELECT version()").fetchone()
            print("Bağlantı başarılı!")
            print("Veritabanı:", result[0].split(",")[0])
    except psycopg.OperationalError as error:
        print("Bağlanılamadı.")
        print("Sebep:", error)
