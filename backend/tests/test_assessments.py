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
