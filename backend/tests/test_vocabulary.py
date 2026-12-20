import pytest
from fastapi.testclient import TestClient

from app.auth import get_current_user_id
from app.db import get_db
from app.main import app
from tests.fakes import FakeDb

WORD = {"id": 31, "word": "remote", "meaning_tr": "uzaktan", "part_of_speech": "adjective",
        "pronunciation": "/rɪˈməʊt/", "example": "...", "level": "B2", "context": "business"}


def saved_state(status, step):
    return [{"item_id": 31, "status": status, "step": step, "next_review_at": "...",
             "correct_count": 1, "wrong_count": 0}]


@pytest.fixture
def client_with(request):
    state = {}

    def use(db):
        state["db"] = db

        def fake_db():
            yield db

        app.dependency_overrides[get_db] = fake_db
        app.dependency_overrides[get_current_user_id] = lambda: "test-kullanici"
        return TestClient(app)

    yield use
    app.dependency_overrides.clear()


def test_ilk_kez_kolay_3_gun_sonra(client_with):
    db = FakeDb([
        ("from vocabulary_items where id", [{"id": 31}]),
        ("select step from user_vocabulary", []),
        ("insert into user_vocabulary", saved_state("learning", 1)),
    ])
    response = client_with(db).post("/vocabulary/reviews", json={"item_id": 31, "result": "easy"})
    assert response.status_code == 200
    assert response.json()["days_until_review"] == 3
    assert db.ran("insert into vocabulary_reviews") == 1


def test_hatirlamadim_1_gun_sonra(client_with):
    db = FakeDb([
        ("from vocabulary_items where id", [{"id": 31}]),
        ("select step from user_vocabulary", [{"step": 3}]),
        ("insert into user_vocabulary", saved_state("review_needed", 0)),
    ])
    response = client_with(db).post("/vocabulary/reviews", json={"item_id": 31, "result": "forgot"})
    assert response.json()["days_until_review"] == 1
    insert_params = [p for q, p in db.queries if "insert into user_vocabulary" in q][0]
    assert insert_params[2] == "review_needed" and insert_params[3] == 0


def test_gecersiz_sonuc_422(client_with):
    client = client_with(FakeDb([]))
    assert client.post("/vocabulary/reviews", json={"item_id": 31, "result": "perfect"}).status_code == 422


def test_olmayan_kelime_404(client_with):
    client = client_with(FakeDb([]))
    assert client.post("/vocabulary/reviews", json={"item_id": 999, "result": "easy"}).status_code == 404
    assert client.post("/vocabulary/999/add").status_code == 404


def test_gunluk_yeni_kelime_hakki_dolunca_yeni_gelmez(client_with):
    db = FakeDb([
        ("uv.next_review_at <= now()", []),
        ("count(*) as total from user_vocabulary", [{"total": 5}]),
        ("select current_level", [{"current_level": "B2"}]),
        ("from vocabulary_items i where i.level", [WORD]),
    ])
    client_with(db).get("/vocabulary/review")
    new_query_params = [p for q, p in db.queries if "from vocabulary_items i where i.level" in q][0]
    assert new_query_params[-1] == 0


def test_kartlar_zamani_gelenler_ve_yeniler(client_with):
    db = FakeDb([
        ("uv.next_review_at <= now()", [{**WORD, "status": "learning", "step": 1, "next_review_at": "..."}]),
        ("count(*) as total from user_vocabulary", [{"total": 0}]),
        ("select current_level", [{"current_level": "B2"}]),
        ("from vocabulary_items i where i.level", [{**WORD, "id": 32, "word": "negotiate"}]),
    ])
    data = client_with(db).get("/vocabulary/review").json()
    assert data["level"] == "B2"
    assert len(data["due"]) == 1
    assert data["new"][0]["status"] == "new"


def test_kisisel_liste_durum_sayilari(client_with):
    db = FakeDb([
        ("from user_vocabulary uv join", [
            {**WORD, "status": "learning"}, {**WORD, "status": "strengthened"},
            {**WORD, "status": "learning"},
        ]),
    ])
    counts = client_with(db).get("/vocabulary/me").json()["counts"]
    assert counts == {"new": 0, "learning": 2, "strengthened": 1, "review_needed": 0}


def test_listeden_cikarilir(client_with):
    db = FakeDb([("delete from user_vocabulary", [{"item_id": 31}])])
    assert client_with(db).delete("/vocabulary/31").status_code == 204
    assert db.ran("vocabulary_reviews") == 0


def test_listede_olmayan_kelime_cikarilamaz_404(client_with):
    assert client_with(FakeDb([])).delete("/vocabulary/31").status_code == 404


def test_tekrar_gecmisi(client_with):
    db = FakeDb([("from vocabulary_reviews r", [
        {"id": 1, "item_id": 31, "word": "remote", "result": "easy", "step_before": 0,
         "step_after": 1, "response_time_ms": None, "reviewed_at": "2026-12-05T10:00:00Z"},
    ])])
    data = client_with(db).get("/vocabulary/history?limit=10").json()
    assert data["reviews"][0]["word"] == "remote"


def test_seviye_bitince_ust_seviyeden_kelime_onerilir(client_with):
    db = FakeDb([
        ("count(*) as total from user_vocabulary", [{"total": 0}]),
        ("select current_level", [{"current_level": "A1"}]),
    ])
    client_with(db).get("/vocabulary/review")
    params = [p for q, p in db.queries if "from vocabulary_items i where i.level" in q][0]
    assert params[0] == ["A1", "A2"]


def test_butun_kelimeler_istenebilir(client_with):
    db = FakeDb([("from vocabulary_items i", [WORD])])
    data = client_with(db).get("/vocabulary/items?level=all").json()
    assert data["level"] == "all"
    assert len(data["items"]) == 1
