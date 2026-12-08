"""Authenticated vocabulary pool and legacy spaced-repetition endpoints."""

from typing import Literal

from fastapi import APIRouter, Depends, HTTPException, Query
from pydantic import BaseModel, ConfigDict, Field

from app.auth import get_current_user_id
from app.db import get_db

router = APIRouter(prefix="/vocabulary", tags=["Vocabulary"])

Level = Literal["A1", "A2", "B1", "B2", "C1", "C2"]
LegacyStatus = Literal["new", "learning", "strengthened", "review_needed"]
Rating = Literal["forgot", "hard", "easy"]
REVIEW_INTERVAL_DAYS = (1, 3, 7, 14, 30)


class ReviewAnswer(BaseModel):
    model_config = ConfigDict(extra="forbid")

    rating: Rating
    response_time_ms: int | None = Field(default=None, ge=0)


def _word_query(where_clause):
    return (
        "select vw.id, vw.word, vw.level as cefr_level, "
        "vw.meaning_tr as meaning, vw.part_of_speech, "
        "vw.pronunciation as phonetic, vw.example as example_sentence, "
        "null::text as example_translation, uv.status as saved_status, "
        "uv.next_review_at as due_at, uv.created_at as added_at "
        "from vocabulary_items vw "
        "left join user_vocabulary uv "
        "on uv.item_id = vw.id and uv.user_id = %s "
        f"{where_clause}"
    )


@router.get("/words")
def list_word_pool(
    level: Level | None = Query(default=None),
    user_id=Depends(get_current_user_id),
    db=Depends(get_db),
):
    where = "where vw.is_active = true"
    params = [user_id]
    if level is not None:
        where += " and vw.level = %s"
        params.append(level)
    return db.execute(
        _word_query(where) + " order by vw.level, vw.word",
        tuple(params),
    ).fetchall()


@router.get("/mine")
def list_my_words(
    level: Level | None = Query(default=None),
    status: LegacyStatus | None = Query(default=None),
    user_id=Depends(get_current_user_id),
    db=Depends(get_db),
):
    where = "where uv.user_id = %s"
    params = [user_id, user_id]
    if level is not None:
        where += " and vw.level = %s"
        params.append(level)
    if status is not None:
        where += " and uv.status = %s"
        params.append(status)
    return db.execute(
        _word_query(where) + " order by uv.next_review_at, vw.word",
        tuple(params),
    ).fetchall()


@router.post("/words/{word_id}", status_code=201)
def save_word(
    word_id: int,
    user_id=Depends(get_current_user_id),
    db=Depends(get_db),
):
    exists = db.execute(
        "select id from vocabulary_items where id = %s and is_active = true",
        (word_id,),
    ).fetchone()
    if exists is None:
        raise HTTPException(status_code=404, detail="Vocabulary word not found")
    db.execute(
        "insert into user_vocabulary (user_id, item_id) values (%s, %s) "
        "on conflict (user_id, item_id) do nothing",
        (user_id, word_id),
    )
    return {"word_id": word_id, "saved": True}


@router.delete("/words/{word_id}", status_code=204)
def remove_word(
    word_id: int,
    user_id=Depends(get_current_user_id),
    db=Depends(get_db),
):
    db.execute(
        "delete from user_vocabulary where user_id = %s and item_id = %s",
        (user_id, word_id),
    )


@router.get("/study-session")
def get_study_session(
    user_id=Depends(get_current_user_id),
    db=Depends(get_db),
):
    due = db.execute(
        _word_query(
            "where uv.user_id = %s and uv.next_review_at <= now()"
        ) + " order by uv.next_review_at, vw.word limit 10",
        (user_id, user_id),
    ).fetchall()
    return {"cards": due, "total": len(due)}


@router.get("/reviews")
def list_review_history(
    item_id: int | None = Query(default=None, ge=1),
    limit: int = Query(default=50, ge=1, le=100),
    user_id=Depends(get_current_user_id),
    db=Depends(get_db),
):
    query = (
        "select vr.id, vr.item_id, vw.word, vr.result, vr.step_before, "
        "vr.step_after, vr.response_time_ms, vr.reviewed_at "
        "from vocabulary_reviews vr "
        "join vocabulary_items vw on vw.id = vr.item_id "
        "where vr.user_id = %s"
    )
    params = [user_id]
    if item_id is not None:
        query += " and vr.item_id = %s"
        params.append(item_id)
    query += " order by vr.reviewed_at desc, vr.id desc limit %s"
    params.append(limit)
    return db.execute(query, tuple(params)).fetchall()


@router.post("/words/{word_id}/review")
def review_word(
    word_id: int,
    body: ReviewAnswer,
    user_id=Depends(get_current_user_id),
    db=Depends(get_db),
):
    row = db.execute(
        "select step, status, next_review_at, correct_count, wrong_count "
        "from user_vocabulary "
        "where user_id = %s and item_id = %s and next_review_at <= now() "
        "for update",
        (user_id, word_id),
    ).fetchone()
    if row is None:
        raise HTTPException(status_code=404, detail="Due vocabulary word not found")

    step_before = row["step"]
    if body.rating == "forgot":
        step_after = 0
        delay = "10 minutes"
        status = "review_needed"
        correct_count = row["correct_count"]
        wrong_count = row["wrong_count"] + 1
    elif body.rating == "hard":
        step_after = step_before
        delay = "1 day"
        status = "learning"
        correct_count = row["correct_count"] + 1
        wrong_count = row["wrong_count"]
    else:
        step_after = step_before + 1
        interval_index = min(step_before, len(REVIEW_INTERVAL_DAYS) - 1)
        delay = f"{REVIEW_INTERVAL_DAYS[interval_index]} days"
        status = "strengthened"
        correct_count = row["correct_count"] + 1
        wrong_count = row["wrong_count"]

    updated = db.execute(
        "update user_vocabulary set step = %s, status = %s, "
        "next_review_at = now() + %s::interval, last_reviewed_at = now(), "
        "correct_count = %s, wrong_count = %s "
        "where user_id = %s and item_id = %s returning next_review_at",
        (
            step_after,
            status,
            delay,
            correct_count,
            wrong_count,
            user_id,
            word_id,
        ),
    ).fetchone()
    db.execute(
        "insert into vocabulary_reviews "
        "(user_id, item_id, result, step_before, step_after, response_time_ms) "
        "values (%s, %s, %s, %s, %s, %s)",
        (
            user_id,
            word_id,
            body.rating,
            step_before,
            step_after,
            body.response_time_ms,
        ),
    )
    return {
        "word_id": word_id,
        "status": status,
        "step": step_after,
        "next_review_at": updated["next_review_at"],
    }


@router.get("/stats")
def vocabulary_stats(
    user_id=Depends(get_current_user_id),
    db=Depends(get_db),
):
    return db.execute(
        "select count(*)::int as total, "
        "count(*) filter (where status = 'new')::int as new, "
        "count(*) filter (where status = 'learning')::int as learning, "
        "count(*) filter (where status = 'strengthened')::int as strengthened, "
        "count(*) filter (where status = 'review_needed')::int as review_needed, "
        "count(*) filter (where next_review_at <= now())::int as due "
        "from user_vocabulary where user_id = %s",
        (user_id,),
    ).fetchone()
