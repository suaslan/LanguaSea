# test_assessments.py – Seviye testini başlatma kuralları (sahte veritabanıyla)
#
# Çalıştırma (backend klasöründe, sanal ortam etkinken):
#   python -m pytest

import pytest
from fastapi.testclient import TestClient

from app.auth import get_current_user_id
from app.db import get_db
from app.main import app
from tests.fakes import FakeDb


@pytest.fixture
def start():
    def run(db):
        def fake_db():
            yield db
        app.dependency_overrides[get_db] = fake_db
        app.dependency_overrides[get_current_user_id] = lambda: "test-kullanici"
        return TestClient(app).post("/assessments")

    yield run
    app.dependency_overrides.clear()


def test_profil_yoksa_test_baslatilamaz_409(start):
    # README 4.1: önce onboarding, sonra seviye tespiti
    db = FakeDb([])
    assert start(db).status_code == 409
    assert db.ran("insert into assessment_sessions") == 0


def test_tamamlanmis_test_tekrar_baslatilamaz_409(start):
    db = FakeDb([
        ("from user_profiles", [{"?column?": 1}]),
        ("status = 'completed'", [{"?column?": 1}]),
    ])
    assert start(db).status_code == 409
    assert db.ran("insert into assessment_sessions") == 0


def test_ilk_test_baslatilir(start):
    db = FakeDb([
        ("from user_profiles", [{"?column?": 1}]),
        ("insert into assessment_sessions", [{"id": 5, "status": "in_progress", "started_at": None}]),
    ])
    response = start(db)
    assert response.status_code == 201
    assert response.json()["session_id"] == 5


def test_sonuc_oncelikli_gelisim_alanlarini_icerir():
    # README 4.5: sonuçta öncelikli gelişim alanları (en düşük beceri + zayıf konular)
    db = FakeDb([
        ("from assessment_sessions", [
            {"id": 1, "status": "completed", "started_at": None, "finished_at": None},
        ]),
        ("from skill_assessments", [
            {"skill": "grammar", "estimated_level": "B1", "correct_count": 5, "total_count": 9},
            {"skill": "reading", "estimated_level": "A2", "correct_count": 3, "total_count": 9},
        ]),
        ("from user_topic_mastery", [
            {"topic": "past simple", "mastery": 0.3, "observations": 6},
            {"topic": "verb be", "mastery": 0.9, "observations": 6},
            {"topic": "inversion", "mastery": 0.1, "observations": 2},  # az gözlem: sayılmaz
        ]),
    ])

    def fake_db():
        yield db

    app.dependency_overrides[get_db] = fake_db
    app.dependency_overrides[get_current_user_id] = lambda: "test-kullanici"
    try:
        response = TestClient(app).get("/assessments/1/result")
    finally:
        app.dependency_overrides.clear()

    assert response.status_code == 200
    focus = response.json()["focus"]
    assert focus["skills"] == ["reading"]
    assert focus["weak_topics"] == ["past simple", "verb be"]
