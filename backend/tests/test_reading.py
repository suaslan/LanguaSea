import pytest
from fastapi.testclient import TestClient

from app.auth import get_current_user_id
from app.db import get_db
from app.main import app
from tests.fakes import FakeDb

PASSAGE = {"id": 9, "level": "A2", "title": "A New Neighbour", "body": "..."}
QUESTION = {"id": 301, "level": "A2", "topic": "detail", "prompt": "Who ...?",
            "options": ["a", "b", "c", "d"]}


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


def test_kullanicinin_seviyesinden_metin_ve_sorular_gelir(client_with):
    db = FakeDb([
        ("select current_level", [{"current_level": "A2"}]),
        ("from reading_passages p", [PASSAGE]),
        ("skill = 'reading' and passage_id", [QUESTION]),
    ])
    data = client_with(db).get("/reading/practice").json()
    assert data["level"] == "A2"
    assert data["passage"]["title"] == "A New Neighbour"
    assert data["questions"][0]["id"] == 301
    question_query = next(q for q, _ in db.queries if "passage_id = %s" in q)
    assert "correct_option" not in question_query


def test_metin_yoksa_bos_cevap_ve_mesaj(client_with):
    data = client_with(FakeDb([])).get("/reading/practice?level=C2").json()
    assert data["passage"] is None and data["questions"] == [] and data["message"]


def test_cevaplar_reading_olarak_degerlendirilir(client_with):
    db = FakeDb([
        ("select id, topic, correct_option, explanation from questions",
         [{"id": 301, "topic": "detail", "correct_option": 2, "explanation": "..."}]),
    ])
    response = client_with(db).post("/reading/practice", json={"answers": [
        {"question_id": 301, "selected_option": 2}]})
    assert response.status_code == 200
    assert response.json()["correct_count"] == 1
    params = next(p for q, p in db.queries if "select id, topic, correct_option" in q)
    assert params[0] == "reading"
    assert db.ran("insert into practice_responses") == 1


def test_baska_soru_gonderilemez_422(client_with):
    response = client_with(FakeDb([])).post(
        "/reading/practice", json={"answers": [{"question_id": 1, "selected_option": 0}]})
    assert response.status_code == 422
