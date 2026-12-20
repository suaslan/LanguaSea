from typing import Literal

from fastapi import APIRouter, Depends

from app.auth import get_current_user_id
from app.db import get_db
from app.levels import get_skill_level
from app.practice import PracticeRequest, grade_practice

router = APIRouter(prefix="/reading", tags=["Reading"])

Level = Literal["A1", "A2", "B1", "B2", "C1", "C2"]


@router.get("/practice")
def get_reading_practice(
    level: Level | None = None,
    user_id=Depends(get_current_user_id),
    db=Depends(get_db),
):
    if level is None:
        level = get_skill_level(db, user_id, "reading")

    # Önce hiç çözülmemiş metin, hepsi çözüldüyse en eski çözülen gelir.
    passage = db.execute(
        "select p.id, p.level, p.title, p.body from reading_passages p "
        "where p.level = %s and exists ("
        "  select 1 from questions q where q.passage_id = p.id "
        "  and q.is_active and q.purpose = 'practice') "
        "order by (select max(r.created_at) from practice_responses r "
        "  join questions q on q.id = r.question_id "
        "  where q.passage_id = p.id and r.user_id = %s) nulls first, p.id limit 1",
        (level, user_id),
    ).fetchone()

    if passage is None:
        return {
            "level": level,
            "passage": None,
            "questions": [],
            "message": "Bu seviye için henüz okuma metni yok.",
        }

    questions = db.execute(
        "select id, level, topic, prompt, options from questions "
        "where is_active and purpose = 'practice' and skill = 'reading' and passage_id = %s "
        "order by id",
        (passage["id"],),
    ).fetchall()
    return {"level": level, "passage": passage, "questions": questions, "message": None}


@router.post("/practice")
def submit_reading_practice(
    body: PracticeRequest,
    user_id=Depends(get_current_user_id),
    db=Depends(get_db),
):
    return grade_practice(db, user_id, "reading", body.answers)
