# db.py – Veritabanı bağlantısı
#
# Bu dosya ne işe yarar?
# - .env dosyasındaki bilgilerle Supabase (PostgreSQL) veritabanına bağlanır.
# - Endpoint'ler veritabanı bağlantısını buradan alır; bağlantı kodu tek bir yerde durur.
# - Şifre koda yazılmaz, .env dosyasından okunur (README 3.1, 10.1).

import os

import psycopg
from dotenv import load_dotenv
from psycopg.rows import dict_row

# backend/.env dosyasını oku
load_dotenv()


def get_connection():
    # Yeni bir veritabanı bağlantısı açar.
    # dict_row: sorgu sonuçları {"id": 1, "level": "A1"} gibi sözlük olarak gelir.
    return psycopg.connect(
        host=os.getenv("DB_HOST"),
        port=os.getenv("DB_PORT"),
        dbname=os.getenv("DB_NAME"),
        user=os.getenv("DB_USER"),
        password=os.getenv("DB_PASSWORD"),
        row_factory=dict_row,
        connect_timeout=10,
    )


def get_db():
    # FastAPI için bağlantı sağlayıcı (dependency).
    # Her istekte bir bağlantı açar; istek bitince bağlantıyı kapatır.
    # İstek hatasız biterse değişiklikler kaydedilir (commit), hata olursa geri alınır (rollback).
    with get_connection() as connection:
        yield connection
