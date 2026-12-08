# test_grammar_coach.py – Grammar Coach endpoint testleri (sahte veritabanıyla)
#
# Çalıştırma (backend klasöründe, sanal ortam etkinken):
#   python -m pytest

from decimal import Decimal

import pytest
from fastapi.testclient import TestClient

from app.auth import get_current_user_id
from app.db import get_db
from app.learning import MIN_OBSERVATIONS
from app.main import app
from tests.fakes import FakeDb

PROFILE = ("from user_profiles", [{"learning_goals": ["daily"], "self_assessed_level": "B1",
                                   "allow_ai_writing_evaluation": True}])
NOTE = {"topic": "past simple", "title": "Geçmiş zaman", "rule": "...", "examples": ["I went."],
        "common_mistake": "...", "source": "ekip"}
QUESTION = {"id": 201, "level": "A2", "topic": "past simple", "prompt": "I ___ home.",
            "options": ["go", "went", "gone", "going"]}


@pytest.fixture
def client_with():
    def use(db):
        def fake_db():
            yield db
        app.dependency_overrides[get_db] = fake_db
        app.dependency_overrides[get_current_user_id] = lambda: "test-kullanici"
        return TestClient(app)

    yield use
    app.dependency_overrides.clear()


def weak_rows(topic="past simple"):
    # Yeterli gözlemi olan düşük ustalık → zayıf konu (learning.weak_topics)
    return [{"topic": topic, "mastery": Decimal("0.2"), "observations": MIN_OBSERVATIONS}]


def test_zayif_konu_icin_anlatim_alistirma_ve_gorev(client_with):
    db = FakeDb([
        PROFILE,
        ("select topic, mastery, observations from user_topic_mastery", weak_rows()),
        ("from grammar_explanations", [NOTE]),
        ("select mastery, observations from user_topic_mastery", [{"mastery": Decimal("0.2"), "observations": 5}]),
        ("purpose = 'practice'", [QUESTION]),
        ("from user_skill_levels", []),
        ("from writing_tasks", [{"id": 4, "level": "B1", "title": "...", "min_words": 80, "max_words": 150}]),
    ])
    data = client_with(db).get("/grammar/coach").json()
    assert data["topic"] == "past simple" and data["reason"] == "weak_topic"
    assert data["explanation"]["title"] == "Geçmiş zaman"
    assert data["questions"][0]["id"] == 201
    assert "correct_option" not in data["questions"][0]      # doğru cevap gönderilmez
    assert data["suggested_task"]["id"] == 4


def test_veri_yoksa_konu_dayatilmaz(client_with):
    db = FakeDb([PROFILE])
    data = client_with(db).get("/grammar/coach").json()
    assert data["topic"] is None and data["reason"] == "not_enough_data"
    assert "past simple" in data["topics"]


def test_anlatim_yoksa_kural_uydurulmaz(client_with):
    # README 6.3 adım 6: kaynak yoksa belirsizlik belirtilir
    db = FakeDb([PROFILE])
    data = client_with(db).get("/grammar/coach?topic=subjunctive").json()
    assert data["topic"] == "subjunctive" and data["reason"] == "chosen"
    assert data["explanation"] is None and data["message"]


def test_bilinmeyen_konu_422(client_with):
    assert client_with(FakeDb([PROFILE])).get("/grammar/coach?topic=astrology").status_code == 422


def test_alistirma_degerlendirilir_kaydedilir_ve_ustalik_guncellenir(client_with):
    db = FakeDb([
        ("select id, topic, correct_option, explanation from questions",
         [{"id": 201, "topic": "past simple", "correct_option": 1, "explanation": "went"},
          {"id": 202, "topic": "past simple", "correct_option": 0, "explanation": "..."}]),
        ("topic = any(%s)", [{"topic": "past simple", "mastery": Decimal("0.45"), "observations": 7}]),
    ])
    response = client_with(db).post("/grammar/practice", json={"answers": [
        {"question_id": 201, "selected_option": 1, "response_time_ms": 3000},
        {"question_id": 202, "selected_option": None},          # "Bilmiyorum" → yanlış
    ]})
    data = response.json()
    assert response.status_code == 200
    assert (data["correct_count"], data["total_count"]) == (1, 2)
    assert data["results"][1]["correct_option"] == 0       # cevaptan SONRA doğru şık gösterilir
    assert db.ran("insert into practice_responses") == 2
    assert db.ran("insert into user_topic_mastery") == 2
    assert data["mastery"][0]["enough_data"] is True


def test_test_sorusu_alistirma_olarak_gonderilemez_422(client_with):
    # Sorgu purpose = 'practice' ile süzüldüğü için seviye testi sorusu bulunamaz
    db = FakeDb([])
    response = client_with(db).post("/grammar/practice", json={"answers": [{"question_id": 1, "selected_option": 0}]})
    assert response.status_code == 422
    assert db.ran("insert into practice_responses") == 0
