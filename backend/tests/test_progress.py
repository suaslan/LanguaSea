# test_progress.py – Gelişim paneli endpoint testleri (sahte veritabanıyla)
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

EMPTY_WRITING = {"total": 0, "last_7_days": 0, "last_30_days": 0, "errors_last_30_days": 0,
                 "grammar": None, "vocabulary": None,
                 "mechanics": None, "sentence_structure": None, "coherence": None,
                 "task_completion": None}


def make_db(topics=(), writing=EMPTY_WRITING, reviews=None):
    return FakeDb([
        ("from user_skill_levels", []),
        ("from user_topic_mastery", list(topics)),
        ("from writing_submissions where user_id", [writing]),
        ("from writing_submissions s", []),
        ("from user_vocabulary", [{"total": 0, "new": 0, "learning": 0, "strengthened": 0,
                               "review_needed": 0, "due_now": 0}]),
        ("from vocabulary_reviews", [reviews or {"total": 0, "remembered": 0}]),
    ])


@pytest.fixture
def get_progress():
    def run(db):
        def fake_db():
            yield db
        app.dependency_overrides[get_db] = fake_db
        app.dependency_overrides[get_current_user_id] = lambda: "test-kullanici"
        return TestClient(app).get("/progress/me").json()

    yield run
    app.dependency_overrides.clear()


def test_yeni_kullanicida_ortalama_ve_oran_bos(get_progress):
    # README 8.2: veri yoksa 0 gibi gösterilmez
    data = get_progress(make_db())
    assert data["writing"]["average_scores_30_days"] is None
    assert data["vocabulary"]["recall_rate_7_days"] is None


def test_yeterli_gozlem_yoksa_enough_data_false(get_progress):
    topics = [
        {"skill": "grammar", "topic": "past simple", "mastery": Decimal("0.3"),
         "observations": MIN_OBSERVATIONS - 1, "updated_at": None},
        {"skill": "grammar", "topic": "verb be", "mastery": Decimal("0.4"),
         "observations": MIN_OBSERVATIONS, "updated_at": None},
    ]
    data = get_progress(make_db(topics=topics))
    flags = {row["topic"]: row["enough_data"] for row in data["topics"]}
    assert flags == {"past simple": False, "verb be": True}
    # Zayıf konu yalnızca yeterli gözlemi olanlardan seçilir (README 5.5)
    assert data["weak_topics"] == ["verb be"]


def test_gunluk_grafik_bos_gunde_ortalama_none(get_progress):
    db = make_db()
    db.rules.insert(0, ("generate_series", [
        {"day": "2026-12-07", "count": 0, "average_score": None},
        {"day": "2026-12-08", "count": 2, "average_score": Decimal("3.40")},
    ]))
    daily = get_progress(db)["writing"]["daily_last_7_days"]
    assert daily[0]["average_score"] is None
    assert daily[1] == {"day": "2026-12-08", "count": 2, "average_score": 3.4}


def test_hatirlama_orani_hesaplanir(get_progress):
    data = get_progress(make_db(reviews={"total": 4, "remembered": 3}))
    assert data["vocabulary"]["recall_rate_7_days"] == 0.75
