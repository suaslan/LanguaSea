from app.learning import PRACTICE_WINDOW, VOCABULARY_WINDOW
from app.levels import update_level_from_practice, update_level_from_reviews
from tests.fakes import FakeDb

LEVEL = ("select current_level", [{"current_level": "A2"}])


def test_dogru_cevaplar_grammar_seviyesini_artirir():
    db = FakeDb([LEVEL, ("select is_correct", [{"is_correct": True}] * PRACTICE_WINDOW)])
    assert update_level_from_practice(db, "k", "grammar") == {"from": "A2", "to": "B1"}
    assert db.ran("insert into user_skill_levels") == 1


def test_az_cevapla_seviye_degismez():
    db = FakeDb([LEVEL, ("select is_correct", [{"is_correct": True}] * (PRACTICE_WINDOW - 1))])
    assert update_level_from_practice(db, "k", "reading") is None
    assert db.ran("insert into user_skill_levels") == 0


def test_yalnizca_son_degisiklikten_sonraki_cevaplar_sayilir():
    db = FakeDb([LEVEL])
    update_level_from_practice(db, "k", "grammar")
    query = next(q for q, _ in db.queries if "select is_correct" in q)
    assert "r.created_at >= coalesce((select updated_at from user_skill_levels" in query
    assert "distinct on (r.question_id)" in query


def test_hatirlanmayan_kelimeler_seviyeyi_dusurur():
    db = FakeDb([LEVEL, ("select result", [{"result": "forgot"}] * VOCABULARY_WINDOW)])
    assert update_level_from_reviews(db, "k") == {"from": "A2", "to": "A1"}


def test_kolay_kelimeler_seviyeyi_artirir():
    db = FakeDb([LEVEL, ("select result", [{"result": "easy"}] * VOCABULARY_WINDOW)])
    assert update_level_from_reviews(db, "k") == {"from": "A2", "to": "B1"}
