# test_profiles.py – Profil endpoint'lerinin biçim kontrolü ve kimlik doğrulama testleri
#
# Veritabanına bağlanmadan çalışır: kimlik doğrulama ve veritabanı bağımlılıklarının
# yerine sahtelerini koyuyoruz (dependency_overrides). Böylece sadece "gelen veri
# doğru mu, yanlışsa reddediliyor mu?" sorusunu test ediyoruz.
#
# Çalıştırma (backend klasöründe, sanal ortam etkinken):
#   python -m pytest

import pytest
from fastapi.testclient import TestClient

from app.auth import get_current_user_id
from app.db import get_db
from app.main import app

VALID_PROFILE = {
    "learning_goals": ["daily", "academic"],
    "daily_minutes": 30,
    "preferred_language": "tr",
    "self_assessed_level": "B1",
}


class FakeResult:
    def fetchone(self):
        # Veritabanı kayıt sonrası profili geri veriyormuş gibi davranır
        return {**VALID_PROFILE, "created_at": None, "updated_at": None}


class FakeDb:
    def execute(self, query, params=None):
        return FakeResult()


def fake_db():
    yield FakeDb()


@pytest.fixture
def client():
    app.dependency_overrides[get_db] = fake_db
    app.dependency_overrides[get_current_user_id] = lambda: "test-kullanici"
    yield TestClient(app)
    app.dependency_overrides.clear()


def test_gecerli_profil_kaydedilir(client):
    response = client.put("/profile/me", json=VALID_PROFILE)
    assert response.status_code == 200


def test_oz_degerlendirme_bos_birakilabilir(client):
    # README 4.1: öz değerlendirme isteğe bağlı
    profile = {**VALID_PROFILE}
    del profile["self_assessed_level"]
    assert client.put("/profile/me", json=profile).status_code == 200


def test_gecersiz_ogrenme_amaci_reddedilir(client):
    profile = {**VALID_PROFILE, "learning_goals": ["eglence"]}
    assert client.put("/profile/me", json=profile).status_code == 422


def test_bos_ogrenme_amaci_reddedilir(client):
    profile = {**VALID_PROFILE, "learning_goals": []}
    assert client.put("/profile/me", json=profile).status_code == 422


def test_gunluk_sure_cok_kisa_reddedilir(client):
    profile = {**VALID_PROFILE, "daily_minutes": 2}
    assert client.put("/profile/me", json=profile).status_code == 422


def test_gecersiz_seviye_reddedilir(client):
    profile = {**VALID_PROFILE, "self_assessed_level": "B3"}
    assert client.put("/profile/me", json=profile).status_code == 422


def test_token_olmadan_profil_okunamaz():
    # Sahte kimlik olmadan: gerçek kimlik doğrulama devrede → 401
    app.dependency_overrides[get_db] = fake_db
    try:
        response = TestClient(app).get("/profile/me")
    finally:
        app.dependency_overrides.clear()
    assert response.status_code == 401
