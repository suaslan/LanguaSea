# auth.py – Kimlik doğrulama (Supabase Auth)
#
# Bu dosya ne işe yarar?
# - Flutter'ın her istekte gönderdiği oturum belirtecini (JWT token) doğrular.
# - Token geçerliyse içindeki kullanıcı kimliğini (UUID) endpoint'lere verir.
# - Token yoksa, süresi dolmuşsa ya da sahteyse 401 (Yetkisiz) hatası döner.
#
# README'ye uygunluk:
# - 3.4: "Backend kullanıcının kimliğini ve yetkisini doğrular."
# - 10.1: "Özel API uçlarında kimlik doğrulama uygulanmalıdır."
#
# Nasıl çalışır?
# Supabase token'ı GİZLİ bir anahtarla imzalar (ES256). Backend imzayı Supabase'in
# HERKESE AÇIK anahtarıyla kontrol eder. Bu yüzden backend'de gizli anahtar tutulmaz.

import os

import jwt
from dotenv import load_dotenv
from fastapi import Depends, HTTPException
from fastapi.security import HTTPAuthorizationCredentials, HTTPBearer

load_dotenv()

SUPABASE_URL = os.getenv("SUPABASE_URL", "").strip().rstrip("/")

# Supabase'in açık anahtarlarının bulunduğu adres
JWKS_URL = f"{SUPABASE_URL}/auth/v1/.well-known/jwks.json"

# Token'ı kimin verdiği ve kimin için verildiği (ikisi de kontrol edilir)
ISSUER = f"{SUPABASE_URL}/auth/v1"
AUDIENCE = "authenticated"

# "Authorization: Bearer <token>" başlığını okuyan yardımcı.
# auto_error=False: token yoksa hatayı biz, Türkçe mesajla verelim.
bearer_scheme = HTTPBearer(auto_error=False)

_jwks_client = None


def get_jwks_client():
    # Açık anahtarları Supabase'den bir kez alıp önbellekte tutar.
    global _jwks_client
    if _jwks_client is None:
        _jwks_client = jwt.PyJWKClient(JWKS_URL, cache_keys=True)
    return _jwks_client


def verify_token(token):
    # Token'ın imzasını, süresini, kimin verdiğini ve kimin için olduğunu kontrol eder.
    # Hepsi doğruysa token'ın içindeki bilgileri (claims) döndürür.
    signing_key = get_jwks_client().get_signing_key_from_jwt(token)
    return jwt.decode(
        token,
        signing_key.key,
        algorithms=["ES256"],
        audience=AUDIENCE,
        issuer=ISSUER,
        # Saat toleransı: sunucu ile Supabase saatleri arasındaki birkaç saniyelik fark
        # yüzünden yeni token "henüz geçerli değil" diye reddedilmesin.
        leeway=30,
    )


def unauthorized(message):
    return HTTPException(
        status_code=401,
        detail=message,
        headers={"WWW-Authenticate": "Bearer"},
    )


def get_current_user_id(
    credentials: HTTPAuthorizationCredentials | None = Depends(bearer_scheme),
):
    # Endpoint'lerin kullandığı bağımlılık: isteği yapan kullanıcının kimliğini döndürür.
    if credentials is None:
        raise unauthorized("Giriş yapılmamış: token gönderilmedi")

    try:
        claims = verify_token(credentials.credentials)
    except jwt.ExpiredSignatureError:
        raise unauthorized("Oturum süresi doldu, lütfen tekrar giriş yapın")
    except jwt.PyJWKClientConnectionError:
        raise HTTPException(status_code=503, detail="Kimlik doğrulama servisine ulaşılamadı")
    except jwt.PyJWTError:
        raise unauthorized("Geçersiz token")

    # "sub" (subject): token'ın sahibi olan kullanıcının UUID'si.
    # İmzası doğru ama "sub" alanı olmayan bir token kullanıcıyı tanımlamaz → 401
    user_id = claims.get("sub")
    if not user_id:
        raise unauthorized("Geçersiz token: kullanıcı kimliği yok")
    return user_id
