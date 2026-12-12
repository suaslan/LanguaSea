# Güvenlik: şifre ASLA ekrana yazdırılmaz.

import os

import psycopg
from dotenv import load_dotenv

load_dotenv()

REQUIRED = ["DB_HOST", "DB_PORT", "DB_NAME", "DB_USER", "DB_PASSWORD"]

missing = [name for name in REQUIRED if not os.getenv(name)]

if missing:
    print("Eksik bilgi var. .env dosyasında şu satırlar bulunamadı:")
    for name in missing:
        print("  -", name)
else:
    print("Sunucu   :", os.getenv("DB_HOST"))
    print("Kullanıcı:", os.getenv("DB_USER"))
    try:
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
