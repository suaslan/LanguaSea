import pytest
from fastapi.testclient import TestClient

import app.writing as writing
from app.auth import get_current_user_id
from app.db import get_db
from app.main import app
from app.writing_ai import WritingAIError
from tests.fakes import FakeDb

SCORES = {"grammar": 3, "vocabulary": 3, "mechanics": 4, "sentence_structure": 3,
          "coherence": 4, "task_completion": None}
ERROR = {"criterion": "grammar", "topic": "past simple", "original": "I go",
         "correction": "I went", "explanation": "...", "alternative": None}
NOTE = {"topic": "past simple", "title": "Geçmiş zaman", "rule": "...",
        "examples": ["I went home."], "common_mistake": "...", "source": "ekip"}


def make_db(used_today=0, task=None, profile=True, consent=True):
    return FakeDb([
        ("count(*) as total from writing_submissions", [{"total": used_today}]),
        ("from writing_tasks where id", [task] if task else []),
        ("from user_profiles", [{"learning_goals": ["daily"], "self_assessed_level": "B1",
                                 "allow_ai_writing_evaluation": consent}] if profile else []),
        ("from user_skill_levels", []),
        ("from user_topic_mastery", []),
        ("insert into writing_submissions", [{"id": 1, "created_at": "2026-12-05T10:00:00Z"}]),
        ("from writing_submissions where user_id", []),
        ("from grammar_explanations", [NOTE]),
    ])


def fake_evaluate(text, level, goals, weak, task=None):
    return {"feedback": {"scores": dict(SCORES), "errors": [dict(ERROR)], "summary": "Özet"},
            "model": "fake", "input_tokens": 1, "output_tokens": 1}


@pytest.fixture
def setup(monkeypatch):
    state = {"db": make_db()}

    def fake_db():
        yield state["db"]

    app.dependency_overrides[get_db] = fake_db
    app.dependency_overrides[get_current_user_id] = lambda: "test-kullanici"
    monkeypatch.setattr(writing, "evaluate_writing", fake_evaluate)
    yield state, TestClient(app)
    app.dependency_overrides.clear()


def test_gecerli_yazi_degerlendirilir_ve_kaydedilir(setup):
    state, client = setup
    response = client.post("/writing/submissions", json={"body": "Yesterday I go home."})
    assert response.status_code == 201
    data = response.json()
    assert data["scores"]["grammar"] == 3
    assert data["remaining_today"] == writing.DAILY_WRITING_LIMIT - 1
    assert state["db"].ran("insert into writing_submissions") == 1
    assert state["db"].ran("insert into writing_errors") == 1


def test_hataya_dogrulanmis_anlatim_eklenir(setup):
    _, client = setup
    error = client.post("/writing/submissions", json={"body": "Yesterday I go home."}).json()["errors"][0]
    assert error["grammar_note"]["title"] == "Geçmiş zaman"


def test_hata_ustaligi_gunceller(setup):
    state, client = setup
    client.post("/writing/submissions", json={"body": "Yesterday I go home."})
    assert state["db"].ran("insert into user_topic_mastery") == 1


def test_gunluk_limit_dolunca_429_ve_yapay_zeka_cagrilmaz(setup, monkeypatch):
    state, client = setup
    state["db"] = make_db(used_today=writing.DAILY_WRITING_LIMIT)
    monkeypatch.setattr(writing, "evaluate_writing", lambda *a, **k: pytest.fail("yapay zekâ çağrıldı"))
    response = client.post("/writing/submissions", json={"body": "Hello."})
    assert response.status_code == 429


def test_olmayan_gorev_404(setup):
    _, client = setup
    assert client.post("/writing/submissions", json={"task_id": 999, "body": "Hello."}).status_code == 404


def test_400_kelimeden_uzun_yazi_422(setup):
    _, client = setup
    assert client.post("/writing/submissions", json={"body": "word " * 401}).status_code == 422


def test_gorevin_kelime_siniri_uygulanir(setup):
    state, client = setup
    state["db"] = make_db(task={"id": 7, "instructions": "Write...", "min_words": 1, "max_words": 10})
    response = client.post("/writing/submissions", json={"task_id": 7, "body": "word " * 11})
    assert response.status_code == 422


def test_gorevin_en_az_kelime_siniri_uygulanir(setup):
    state, client = setup
    state["db"] = make_db(task={"id": 7, "instructions": "Write...", "min_words": 30, "max_words": 100})
    response = client.post("/writing/submissions", json={"task_id": 7, "body": "word " * 10})
    assert response.status_code == 422
    assert "30 ile 100" in response.json()["detail"]


def test_bos_yazi_422(setup):
    _, client = setup
    assert client.post("/writing/submissions", json={"body": ""}).status_code == 422


def test_profil_yoksa_404(setup):
    state, client = setup
    state["db"] = make_db(profile=False)
    assert client.post("/writing/submissions", json={"body": "Hello."}).status_code == 404


def test_yapay_zeka_hatasinda_503_ve_kayit_yapilmaz(setup, monkeypatch):
    state, client = setup

    def broken(*args, **kwargs):
        raise WritingAIError("servis yok")

    monkeypatch.setattr(writing, "evaluate_writing", broken)
    response = client.post("/writing/submissions", json={"body": "Hello."})
    assert response.status_code == 503
    assert state["db"].ran("insert into writing_submissions") == 0


def test_gorevler_kullanicinin_seviyesinden_gelir(setup):
    state, client = setup
    state["db"] = FakeDb([
        ("from user_profiles", [{"learning_goals": ["daily"], "self_assessed_level": "B1"}]),
        ("from user_skill_levels", []),
        ("from writing_tasks", [{"id": 5, "level": "B1", "title": "...", "instructions": "...",
                                 "min_words": 80, "max_words": 150}]),
    ])
    data = client.get("/writing/tasks").json()
    assert data["level"] == "B1"
    assert data["tasks"][0]["id"] == 5


@pytest.mark.parametrize("consent", [None, False])
def test_ai_izni_yoksa_403_ve_yapay_zeka_cagrilmaz(setup, monkeypatch, consent):
    state, client = setup
    state["db"] = make_db(consent=consent)
    monkeypatch.setattr(writing, "evaluate_writing", lambda *a, **k: pytest.fail("yapay zekâ çağrıldı"))
    response = client.post("/writing/submissions", json={"body": "Hello."})
    assert response.status_code == 403
    assert state["db"].ran("insert into writing_submissions") == 0


def test_onceki_yazilar_listelenir(setup):
    state, client = setup
    state["db"] = FakeDb([("from writing_submissions s", [
        {"id": 3, "task_id": None, "task_title": None, "level": "B1", "word_count": 40,
         "created_at": "2026-12-05T10:00:00Z", "average_score": 3.4, "error_count": 2},
    ])])
    data = client.get("/writing/submissions").json()
    assert data["submissions"][0]["id"] == 3
    assert state["db"].queries[0][1] == ("test-kullanici",)


def test_yazi_ayrintisi_puan_ve_hatalarla_doner(setup):
    state, client = setup
    state["db"] = FakeDb([
        ("from writing_submissions s", [{
            "id": 3, "task_id": None, "task_title": None, "body": "Yesterday I go home.",
            "word_count": 4, "level": "B1", "created_at": "2026-12-05T10:00:00Z",
            "overall_comment": "Özet", "grammar_score": 3, "vocabulary_score": 3,
            "mechanics_score": 4, "sentence_structure_score": 3, "coherence_score": 4,
            "task_completion_score": None}]),
        ("from writing_errors", [dict(ERROR)]),
        ("from grammar_explanations", [NOTE]),
    ])
    data = client.get("/writing/submissions/3").json()
    assert data["scores"]["grammar"] == 3
    assert data["errors"][0]["grammar_note"]["title"] == "Geçmiş zaman"


def test_baskasinin_yazisi_404(setup):
    state, client = setup
    state["db"] = FakeDb([])
    assert client.get("/writing/submissions/3").status_code == 404


def test_olmayan_gorev_ayrintisi_404(setup):
    state, client = setup
    state["db"] = FakeDb([])
    assert client.get("/writing/tasks/999").status_code == 404


def test_token_yoksa_401():
    app.dependency_overrides.clear()
    assert TestClient(app).post("/writing/submissions", json={"body": "Hello."}).status_code == 401


def test_yazi_gorevin_seviyesine_gore_degerlendirilir(setup, monkeypatch):
    state, client = setup
    seen = []

    def evaluate(text, level, *args):
        seen.append(level)
        return fake_evaluate(text, level, *args)

    monkeypatch.setattr(writing, "evaluate_writing", evaluate)
    state["db"] = make_db(task={"id": 7, "level": "A2", "instructions": "Write...",
                                "min_words": 1, "max_words": 100})
    data = client.post("/writing/submissions", json={"task_id": 7, "body": "I go home."}).json()
    assert seen == ["A2"]
    assert data["level"] == "A2"


def test_ilk_yazidan_sonra_writing_seviyesi_kaydedilir(setup):
    state, client = setup
    data = client.post("/writing/submissions", json={"body": "Yesterday I go home."}).json()
    assert state["db"].ran("insert into user_skill_levels") == 1
    assert data["level_change"] is None
    assert data["level_progress"]["needed"] == 5
