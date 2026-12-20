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
            {"topic": "inversion", "mastery": 0.1, "observations": 2},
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


def test_alistirma_sorulari_test_sonucunu_etkilemez():
    # Kullanıcı grammar'da A1 ve A2 sorularının hepsini doğru cevapladı.
    placement = [
        {"skill": "grammar", "level": level, "is_correct": level in ("A1", "A2")}
        for level in ["A1", "A2", "B1", "B2", "C1", "C2"]
        for _ in range(3)
    ]
    # Grammar Coach alıştırmaları testte sorulmaz; karışırlarsa yanlış sayılırlar.
    practice = [
        {"skill": "grammar", "level": level, "is_correct": False}
        for level in ["A1", "A2", "B1", "B2", "C1", "C2"]
        for _ in range(9)
    ]
    db = FakeDb([
        ("from assessment_sessions", [
            {"id": 1, "status": "in_progress", "started_at": None, "finished_at": None},
        ]),
        ("purpose = 'placement'", placement),
        ("left join assessment_responses", placement + practice),
    ])

    def fake_db():
        yield db

    app.dependency_overrides[get_db] = fake_db
    app.dependency_overrides[get_current_user_id] = lambda: "test-kullanici"
    try:
        response = TestClient(app).post("/assessments/1/finish")
    finally:
        app.dependency_overrides.clear()

    assert response.status_code == 200
    grammar = next(r for r in response.json()["results"] if r["skill"] == "grammar")
    assert grammar["total_count"] == 18
    assert grammar["correct_count"] == 6
    assert grammar["estimated_level"] == "A2"


def test_yeterli_gozlem_yoksa_testte_yanlis_yapilan_konular_onerilir():
    db = FakeDb([
        ("from assessment_sessions", [
            {"id": 1, "status": "completed", "started_at": None, "finished_at": None},
        ]),
        ("from user_topic_mastery", [{"topic": "verb be", "mastery": 0.4, "observations": 1}]),
        ("not r.is_correct", [{"topic": t} for t in
                              ("verb be", "past simple", "comparatives", "inversion")]),
    ])

    def fake_db():
        yield db

    app.dependency_overrides[get_db] = fake_db
    app.dependency_overrides[get_current_user_id] = lambda: "test-kullanici"
    try:
        focus = TestClient(app).get("/assessments/1/result").json()["focus"]
    finally:
        app.dependency_overrides.clear()
    assert focus["weak_topics"] == ["verb be", "past simple", "comparatives"]
