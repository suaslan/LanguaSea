# test_auth.py – auth.py dosyasındaki kimlik doğrulamanın testleri
#
# Gerçek Supabase'e bağlanmadan çalışır: testlerde kendi anahtarımızı üretip
# kendi token'larımızı imzalıyoruz ve auth.py'ye bu anahtarı kullanmasını söylüyoruz.
#
# Çalıştırma (backend klasöründe, sanal ortam etkinken):
#   python -m pytest

import time

import jwt
import pytest
from cryptography.hazmat.primitives.asymmetric import ec
from fastapi import HTTPException
from fastapi.security import HTTPAuthorizationCredentials

from app import auth

# Testler için Supabase'inkine benzer bir ES256 anahtar çifti
PRIVATE_KEY = ec.generate_private_key(ec.SECP256R1())
OTHER_PRIVATE_KEY = ec.generate_private_key(ec.SECP256R1())  # "sahte" imza için

USER_ID = "11111111-2222-3333-4444-555555555555"


class FakeSigningKey:
    key = PRIVATE_KEY.public_key()


class FakeJwksClient:
    # Supabase'den anahtar almak yerine testin açık anahtarını verir
    def get_signing_key_from_jwt(self, token):
        return FakeSigningKey()


@pytest.fixture(autouse=True)
def use_fake_keys(monkeypatch):
    monkeypatch.setattr(auth, "get_jwks_client", lambda: FakeJwksClient())


def make_token(key=PRIVATE_KEY, **changes):
    # Geçerli bir token üretir; changes ile istenen alan bozulabilir
    claims = {
        "sub": USER_ID,
        "aud": auth.AUDIENCE,
        "iss": auth.ISSUER,
        "exp": int(time.time()) + 3600,
    }
    claims.update(changes)
    return jwt.encode(claims, key, algorithm="ES256")


def call(token):
    credentials = HTTPAuthorizationCredentials(scheme="Bearer", credentials=token)
    return auth.get_current_user_id(credentials)


def test_gecerli_token_kullanici_kimligini_dondurur():
    assert call(make_token()) == USER_ID


def test_token_yoksa_401():
    with pytest.raises(HTTPException) as error:
        auth.get_current_user_id(None)
    assert error.value.status_code == 401


def test_suresi_dolmus_token_401():
    with pytest.raises(HTTPException) as error:
        # 30 sn saat toleransının dışında kalsın diye 2 dakika önce dolmuş token
        call(make_token(exp=int(time.time()) - 120))
    assert error.value.status_code == 401
    assert "süresi doldu" in error.value.detail


def test_baska_anahtarla_imzalanmis_token_401():
    # Saldırgan kendi anahtarıyla token üretirse imza tutmaz
    with pytest.raises(HTTPException) as error:
        call(make_token(key=OTHER_PRIVATE_KEY))
    assert error.value.status_code == 401


def test_yanlis_hedef_kitle_401():
    with pytest.raises(HTTPException) as error:
        call(make_token(aud="anon"))
    assert error.value.status_code == 401


def test_bozuk_token_401():
    with pytest.raises(HTTPException) as error:
        call("bu-bir-token-degil")
    assert error.value.status_code == 401


def test_kullanici_kimligi_olmayan_token_401():
    # İmzası doğru ama "sub" alanı yok → kullanıcı tanımlanamaz
    claims = {"aud": auth.AUDIENCE, "iss": auth.ISSUER, "exp": int(time.time()) + 3600}
    with pytest.raises(HTTPException) as error:
        call(jwt.encode(claims, PRIVATE_KEY, algorithm="ES256"))
    assert error.value.status_code == 401
