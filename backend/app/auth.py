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


# auth.py – Supabase JWT Kimlik Doğrulama

import os

import jwt
from dotenv import load_dotenv
from fastapi import Depends, HTTPException
from fastapi.security import HTTPAuthorizationCredentials, HTTPBearer


# .env dosyasındaki ortam değişkenlerini yükle
load_dotenv()

SUPABASE_URL = os.getenv("SUPABASE_URL", "").strip().rstrip("/")

if not SUPABASE_URL:
    raise RuntimeError("SUPABASE_URL .env dosyasında tanımlı değil.")

# Supabase herkese açık JWT anahtarlarının adresi
JWKS_URL = f"{SUPABASE_URL}/auth/v1/.well-known/jwks.json"

# Token doğrulama bilgileri
ISSUER = f"{SUPABASE_URL}/auth/v1"
AUDIENCE = "authenticated"

# Authorization: Bearer <token> başlığını okur
bearer_scheme = HTTPBearer(auto_error=False)

_jwks_client = None


def get_jwks_client():
    """Supabase JWKS anahtarlarını alır ve önbellekte tutar."""
    global _jwks_client

    if _jwks_client is None:
        _jwks_client = jwt.PyJWKClient(
            JWKS_URL,
            cache_keys=True,
        )

    return _jwks_client


def verify_token(token: str):
    """JWT imzasını ve token bilgilerini doğrular."""

    signing_key = get_jwks_client().get_signing_key_from_jwt(token)

    claims = jwt.decode(
        token,
        signing_key.key,
        algorithms=["ES256"],
        audience=AUDIENCE,
        issuer=ISSUER,
    )

    return claims


def unauthorized(message: str):
    """401 Unauthorized hatası oluşturur."""

    return HTTPException(
        status_code=401,
        detail=message,
        headers={"WWW-Authenticate": "Bearer"},
    )


def get_current_user_id(
    credentials: HTTPAuthorizationCredentials | None = Depends(bearer_scheme),
):
    """Geçerli token üzerinden kullanıcının UUID bilgisini döndürür."""

    # Token gönderilmemişse
    if credentials is None:
        raise unauthorized("Giriş yapılmamış: token gönderilmedi")

    token = credentials.credentials

    try:
        claims = verify_token(token)

        # Kullanıcı kimliği kontrolü
        user_id = claims.get("sub")

        if not user_id:
            raise unauthorized("Token içerisinde kullanıcı kimliği bulunamadı")

        return user_id

    except jwt.ExpiredSignatureError:
        raise unauthorized("Oturum süresi doldu, lütfen tekrar giriş yapın")

    except jwt.PyJWKClientConnectionError:
        raise HTTPException(
            status_code=503,
            detail="Supabase kimlik doğrulama servisine ulaşılamadı",
        )

    except jwt.PyJWTError as e:
        print(f"JWT doğrulama hatası: {type(e).__name__}: {e}")
        raise unauthorized("Geçersiz token")

    except HTTPException:
        raise

    except Exception as e:
        print(f"Beklenmeyen kimlik doğrulama hatası: {type(e).__name__}: {e}")
        raise HTTPException(
            status_code=500,
            detail="Kimlik doğrulama sırasında beklenmeyen bir hata oluştu",
        )
