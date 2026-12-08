# test_weekly.py – Haftalık hedef/seri/rozet endpoint testleri (sahte veritabanıyla)
#
# Seri ve rozet kuralları test_gamification.py'de test edilir; burada kuralların yerine
# basit sahteler konur ve endpoint'in verileri doğru topladığına bakılır.
#
# Çalıştırma (backend klasöründe, sanal ortam etkinken):
#   python -m pytest

from datetime import date

import pytest
from fastapi.testclient import TestClient

import app.weekly as weekly
from app.auth import get_current_user_id
from app.db import get_db
from app.main import app
from tests.fakes import FakeDb

TODAY = date(2026, 12, 9)          # Çarşamba → hafta başı 7 Aralık Pazartesi


def make_db(days):
    return FakeDb([
        ("as today", [{"today": TODAY}]),
        ("union select distinct", [{"day": day} for day in days]),
        # Toplamlar sorgusu da "as practice_answers" içerdiği için önce o eşleşmeli
        ("as assessments", [{"assessments": 1, "writings": 4, "strengthened_words": 2,
                             "practice_answers": 9}]),
        ("as practice_answers", [{"writings": 2, "vocabulary_reviews": 10, "practice_answers": 6}]),
    ])


@pytest.fixture
def get_weekly(monkeypatch):
    seen = {}
    monkeypatch.setattr(weekly, "current_streak", lambda dates, today: seen.setdefault("streak", (dates, today)) and 2)
    monkeypatch.setattr(weekly, "earned_badges", lambda stats: seen.setdefault("stats", stats) and [])

    def run(db):
        def fake_db():
            yield db
        app.dependency_overrides[get_db] = fake_db
        app.dependency_overrides[get_current_user_id] = lambda: "test-kullanici"
        return TestClient(app).get("/progress/weekly").json()

    yield run, seen
    app.dependency_overrides.clear()


def test_bu_haftanin_gunleri_ve_hedef(get_weekly):
    run, _ = get_weekly
    days = [date(2026, 12, 3), date(2026, 12, 7), date(2026, 12, 8), date(2026, 12, 9)]
    data = run(make_db(days))
    assert data["week_start"] == "2026-12-07"
    assert data["active_days_this_week"] == 3          # 3 Aralık geçen haftaya ait
    assert data["goal_met"] is False                   # hedef 5 gün
    assert data["this_week"]["writings"] == 2


def test_kurallara_dogru_veri_gider(get_weekly):
    run, seen = get_weekly
    days = [date(2026, 12, 8), date(2026, 12, 9)]
    data = run(make_db(days))
    assert seen["streak"] == (set(days), TODAY)
    assert seen["stats"] == {"assessments": 1, "writings": 4, "strengthened_words": 2,
                             "practice_answers": 9, "longest_streak": 2}
    assert data["streak"] == {"current": 2, "longest": 2}


def test_hic_calismayan_kullanici(get_weekly):
    run, _ = get_weekly
    data = run(make_db([]))
    assert data["active_days_this_week"] == 0
    assert data["streak"]["longest"] == 0
