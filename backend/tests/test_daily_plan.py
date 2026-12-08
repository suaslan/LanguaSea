# test_daily_plan.py – Günlük plan endpoint testleri (sahte veritabanıyla)
#
# Süre paylaşımı kuralı ayrıca test_planning.py'de test edilir; burada kural yerine sabit bir
# plan verilir ve endpoint'in verileri doğru toplayıp görev durumlarını doğru hesapladığına bakılır.
#
# Çalıştırma (backend klasöründe, sanal ortam etkinken):
#   python -m pytest

import pytest
from fastapi.testclient import TestClient

import app.daily_plan as daily_plan
from app.auth import get_current_user_id
from app.db import get_db
from app.main import app
from tests.fakes import FakeDb

FIXED_PLAN = [
    {"type": "vocabulary", "minutes": 8},
    {"type": "grammar", "minutes": 8, "topic": "past simple"},
    {"type": "writing", "minutes": 14},
]


def make_db(reviewed=0, due=0, new_available=5, written=0, practiced=0, profile=True):
    return FakeDb([
        ("select daily_minutes from user_profiles", [{"daily_minutes": 30}] if profile else []),
        ("count(distinct item_id) as total from vocabulary_reviews", [{"total": reviewed}]),
        ("next_review_at <= now()", [{"total": due}]),
        ("not added_by_user", [{"total": 0}]),
        ("skill = 'vocabulary'", [{"current_level": "B1"}]),
        ("from vocabulary_items i", [{"total": new_available}]),
        ("from user_topic_mastery", []),
        ("count(*) as total from writing_submissions", [{"total": written}]),
        ("from practice_responses", [{"total": practiced}]),
    ])


@pytest.fixture
def get_plan(monkeypatch):
    calls = []

    def fake_rule(*args):
        calls.append(args)
        return [dict(task) for task in FIXED_PLAN]

    monkeypatch.setattr(daily_plan, "build_daily_plan", fake_rule)

    def run(db):
        def fake_db():
            yield db
        app.dependency_overrides[get_db] = fake_db
        app.dependency_overrides[get_current_user_id] = lambda: "test-kullanici"
        return TestClient(app).get("/plan/today")

    yield run, calls
    app.dependency_overrides.clear()


def test_kurala_dogru_girdiler_gider(get_plan):
    run, calls = get_plan
    run(make_db(reviewed=2, due=3, new_available=5, written=1))
    # (günlük süre, bugünkü kelime = 2 çalışılan + 3 bekleyen + 5 yeni, zayıf konu yok, kalan yazma hakkı)
    assert calls[0] == (30, 10, None, daily_plan.DAILY_WRITING_LIMIT - 1)


def test_yeni_gunde_hicbir_gorev_tamamlanmamis(get_plan):
    run, _ = get_plan
    data = run(make_db(due=3)).json()
    assert data["completed_count"] == 0
    assert data["planned_minutes"] == 30
    assert [task["title"] for task in data["tasks"]] == ["Kelime tekrarı", "Grammar alıştırması", "Yazma pratiği"]


def test_gorevler_tamamlaninca_isaretlenir(get_plan):
    run, _ = get_plan
    data = run(make_db(reviewed=5, due=0, new_available=0, written=1, practiced=3)).json()
    assert [task["done"] for task in data["tasks"]] == [True, True, True]
    assert data["completed_count"] == 3


def test_kelimeler_bitmeden_kelime_gorevi_tamamlanmaz(get_plan):
    run, _ = get_plan
    vocabulary = run(make_db(reviewed=2, due=1)).json()["tasks"][0]
    assert vocabulary["done"] is False
    assert (vocabulary["done_count"], vocabulary["target"]) == (2, 8)   # 2 + 1 + 5 yeni


def test_profil_yoksa_404(get_plan):
    run, _ = get_plan
    assert run(make_db(profile=False)).status_code == 404
