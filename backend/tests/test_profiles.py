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


# ---- Kalıcı AI izni (README 10.3) ----

def test_ai_izni_kaydedilir(client):
    response = client.put("/profile/me/ai-writing-consent", json={"allow_ai_writing_evaluation": True})
    assert response.status_code == 200


def test_ai_izni_true_false_disinda_reddedilir(client):
    response = client.put("/profile/me/ai-writing-consent", json={"allow_ai_writing_evaluation": "belki"})
    assert response.status_code == 422


def test_profil_yoksa_ai_izni_404():
    from tests.fakes import FakeDb as RuleDb

    def empty_db():
        yield RuleDb([])     # update hiçbir satırı değiştirmedi → profil yok

    app.dependency_overrides[get_db] = empty_db
    app.dependency_overrides[get_current_user_id] = lambda: "test-kullanici"
    try:
        response = TestClient(app).put("/profile/me/ai-writing-consent",
                                       json={"allow_ai_writing_evaluation": True})
    finally:
        app.dependency_overrides.clear()
    assert response.status_code == 404


def test_profil_test_tamamlanma_bilgisini_icerir():
    from tests.fakes import FakeDb as RuleDb

    def db_with(completed):
        def fake():
            yield RuleDb([
                ("from user_profiles", [{**VALID_PROFILE, "allow_ai_writing_evaluation": None}]),
                ("status = 'completed'", [{"?column?": 1}] if completed else []),
            ])
        return fake

    app.dependency_overrides[get_current_user_id] = lambda: "test-kullanici"
    try:
        for completed in (True, False):
            app.dependency_overrides[get_db] = db_with(completed)
            data = TestClient(app).get("/profile/me").json()
            assert data["assessment_completed"] is completed
    finally:
        app.dependency_overrides.clear()


# --- "Verilerimi sil" (README 10.1, 10.2) ---

def delete_data(db, query=""):
    def fake_db():
        yield db
    app.dependency_overrides[get_db] = fake_db
    app.dependency_overrides[get_current_user_id] = lambda: "test-kullanici"
    try:
        return TestClient(app).delete(f"/profile/me/data{query}")
    finally:
        app.dependency_overrides.clear()


def test_onay_olmadan_veri_silinmez_422():
    from tests.fakes import FakeDb
    db = FakeDb([])
    assert delete_data(db).status_code == 422
    assert delete_data(db, "?confirm=false").status_code == 422
    assert db.queries == []   # hiçbir şey silinmedi


def test_onayla_butun_ogrenme_verisi_siralamayla_silinir_204():
    from tests.fakes import FakeDb
    from app.profiles import USER_DATA_TABLES
    db = FakeDb([])
    response = delete_data(db, "?confirm=true")

    assert response.status_code == 204
    deleted = [query.split()[2] for query, _ in db.queries]   # "delete from <tablo> where ..."
    assert deleted == USER_DATA_TABLES
    assert deleted[-1] == "user_profiles"                     # profil en son silinir
    # her silme sadece giriş yapan kullanıcıya bağlıdır
    assert all(params == ("test-kullanici",) for _, params in db.queries)


def test_silinen_tablolar_semadaki_kullanici_tablolariyla_ayni():
    # Yeni bir kullanıcı tablosu eklenip silme listesine unutulursa bu test yakalar.
    import re
    from pathlib import Path
    from app.profiles import USER_DATA_TABLES

    schema = (Path(__file__).parent.parent / "sql" / "schema.sql").read_text(encoding="utf-8")
    tables = {}
    for match in re.finditer(r"create table (\w+) \((.*?)\n\);", schema, re.S):
        tables[match.group(1)] = match.group(2)
    # Doğrudan auth.users'a bağlı (user_id sütunlu) tablolar
    owned = {name for name, body in tables.items() if re.search(r"user_id uuid", body)}
    assert owned == set(USER_DATA_TABLES)
