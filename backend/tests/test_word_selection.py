# test_word_selection.py – Yeni kelimelerin hedefe göre sıralanması (README 2.3, 5.5)
#
# Çalıştırma (backend klasöründe, sanal ortam etkinken):
#   python -m pytest

import pytest
from fastapi.testclient import TestClient

from app.auth import get_current_user_id
from app.db import get_db
from app.main import app
from app.word_selection import context_order
from tests.fakes import FakeDb


def test_hedefler_verilen_sirayla_once_gelir_genel_ardindan():
    assert context_order(["business", "academic"]) == ["business", "academic", "general"]


def test_tek_hedef_ve_genel_kelimeler():
    assert context_order(["daily"]) == ["daily", "general"]


def test_sadece_genel_hedefte_tercih_yoktur():
    assert context_order(["general"]) == []


def test_hedef_yoksa_tercih_yoktur():
    assert context_order([]) == []
    assert context_order(None) == []


def test_genel_ve_ozel_hedef_birlikte_ozel_hedef_onde():
    assert context_order(["general", "business"]) == ["business", "general"]


def test_ayni_hedef_tekrar_edilirse_bir_kez_sayilir():
    assert context_order(["business", "business"]) == ["business", "general"]


@pytest.fixture
def review():
    def run(db):
        def fake_db():
            yield db
        app.dependency_overrides[get_db] = fake_db
        app.dependency_overrides[get_current_user_id] = lambda: "test-kullanici"
        return TestClient(app).get("/vocabulary/review")

    yield run
    app.dependency_overrides.clear()


def new_words_query(db):
    return next((q, p) for q, p in db.queries if "from vocabulary_items i" in q)


def test_yeni_kelime_sorgusu_kullanicinin_hedefini_kullanir(review):
    db = FakeDb([
        ("order by uv.next_review_at", []),
        ("select count(*) as total from user_vocabulary", [{"total": 0}]),
        ("select learning_goals from user_profiles", [{"learning_goals": ["business"]}]),
        ("from user_skill_levels", [{"current_level": "B1"}]),
        ("from vocabulary_items i", [{"id": 31, "word": "remote", "context": "business"}]),
    ])
    response = review(db)

    assert response.status_code == 200
    query, params = new_words_query(db)
    assert "array_position" in query
    assert params[2] == ["business", "general"]   # sıralama tercihi sorguya verildi
    assert params[0] == "B1"                        # seviye filtresi aynı kaldı


def test_profil_okunamazsa_siralama_tercihi_bos_kalir(review):
    db = FakeDb([
        ("order by uv.next_review_at", []),
        ("select count(*) as total from user_vocabulary", [{"total": 0}]),
        ("from user_skill_levels", [{"current_level": "A1"}]),
        ("from vocabulary_items i", []),
    ])
    assert review(db).status_code == 200
    assert new_words_query(db)[1][2] == []
