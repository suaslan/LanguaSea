import os
from typing import Literal

from fastapi import APIRouter, Depends, HTTPException, Query
from pydantic import BaseModel, Field

from app.auth import get_current_user_id
from app.db import get_db
from app.srs import days_until_review, next_status, next_step
from app.word_selection import context_order

router = APIRouter(prefix="/vocabulary", tags=["Kelime tekrarı"])

Level = Literal["A1", "A2", "B1", "B2", "C1", "C2"]

DAILY_NEW_WORDS = int(os.getenv("DAILY_NEW_WORDS", "5"))
MAX_DUE_CARDS = 30

ITEM_COLUMNS = (
    "i.id, i.word, i.meaning_tr, i.part_of_speech, i.pronunciation, "
    "i.example, i.level, i.context"
)
TODAY_START = "date_trunc('day', now() at time zone 'Europe/Istanbul') at time zone 'Europe/Istanbul'"


class ReviewRequest(BaseModel):
    item_id: int
    result: Literal["easy", "hard", "forgot"]
    response_time_ms: int | None = Field(default=None, ge=0)


def get_vocabulary_level(db, user_id):
    row = db.execute(
        "select current_level from user_skill_levels where user_id = %s and skill = 'vocabulary'",
        (user_id,),
    ).fetchone()
    if row:
        return row["current_level"]
    profile = db.execute(
        "select self_assessed_level from user_profiles where user_id = %s", (user_id,)
    ).fetchone()
    return (profile and profile["self_assessed_level"]) or "A1"


def get_item(db, item_id):
    item = db.execute(
        "select id from vocabulary_items where id = %s and is_active", (item_id,)
    ).fetchone()
    if item is None:
        raise HTTPException(status_code=404, detail="Kelime bulunamadı")
    return item


@router.get("/review")
def get_review_cards(user_id=Depends(get_current_user_id), db=Depends(get_db)):
    due = db.execute(
        f"select {ITEM_COLUMNS}, uv.status, uv.step, uv.next_review_at "
        "from user_vocabulary uv join vocabulary_items i on i.id = uv.item_id "
        "where uv.user_id = %s and uv.next_review_at <= now() and i.is_active "
        "order by uv.next_review_at limit %s",
        (user_id, MAX_DUE_CARDS),
    ).fetchall()

    started_today = db.execute(
        "select count(*) as total from user_vocabulary "
        f"where user_id = %s and not added_by_user and created_at >= {TODAY_START}",
        (user_id,),
    ).fetchone()["total"]
    new_limit = max(DAILY_NEW_WORDS - started_today, 0)

    level = get_vocabulary_level(db, user_id)

    profile = db.execute(
        "select learning_goals from user_profiles where user_id = %s", (user_id,)
    ).fetchone()
    order = context_order(profile["learning_goals"] if profile else [])

    new_words = db.execute(
        f"select {ITEM_COLUMNS} from vocabulary_items i "
        "where i.level = %s and i.is_active and not exists ("
        "  select 1 from user_vocabulary uv where uv.user_id = %s and uv.item_id = i.id) "
        "order by coalesce(array_position(%s::text[], i.context), 99), i.id limit %s",
        (level, user_id, order, new_limit),
    ).fetchall()

    return {
        "level": level,
        "due": due,
        "new": [{**word, "status": "new"} for word in new_words],
    }


@router.post("/reviews")
def save_review(body: ReviewRequest, user_id=Depends(get_current_user_id), db=Depends(get_db)):
    get_item(db, body.item_id)

    current = db.execute(
        "select step from user_vocabulary where user_id = %s and item_id = %s",
        (user_id, body.item_id),
    ).fetchone()
    step_before = current["step"] if current else 0

    step_after = next_step(step_before, body.result)
    status = next_status(step_after, body.result)
    days = days_until_review(step_after)
    correct = 0 if body.result == "forgot" else 1

    state = db.execute(
        "insert into user_vocabulary "
        "(user_id, item_id, status, step, next_review_at, last_reviewed_at, correct_count, wrong_count) "
        "values (%s, %s, %s, %s, now() + make_interval(days => %s), now(), %s, %s) "
        "on conflict (user_id, item_id) do update set "
        "status = excluded.status, step = excluded.step, "
        "next_review_at = excluded.next_review_at, last_reviewed_at = now(), "
        "correct_count = user_vocabulary.correct_count + excluded.correct_count, "
        "wrong_count = user_vocabulary.wrong_count + excluded.wrong_count "
        "returning item_id, status, step, next_review_at, correct_count, wrong_count",
        (user_id, body.item_id, status, step_after, days, correct, 1 - correct),
    ).fetchone()

    db.execute(
        "insert into vocabulary_reviews "
        "(user_id, item_id, result, step_before, step_after, response_time_ms) "
        "values (%s, %s, %s, %s, %s, %s)",
        (user_id, body.item_id, body.result, step_before, step_after, body.response_time_ms),
    )

    return {**state, "days_until_review": days}


@router.get("/items")
def list_items(
    level: Level | None = None,
    user_id=Depends(get_current_user_id),
    db=Depends(get_db),
):
    if level is None:
        level = get_vocabulary_level(db, user_id)
    items = db.execute(
        f"select {ITEM_COLUMNS}, (uv.item_id is not null) as in_my_list, uv.status as my_status "
        "from vocabulary_items i "
        "left join user_vocabulary uv on uv.item_id = i.id and uv.user_id = %s "
        "where i.level = %s and i.is_active order by i.word",
        (user_id, level),
    ).fetchall()
    return {"level": level, "items": items}


@router.post("/{item_id}/add", status_code=201)
def add_to_my_list(item_id: int, user_id=Depends(get_current_user_id), db=Depends(get_db)):
    get_item(db, item_id)
    state = db.execute(
        "insert into user_vocabulary (user_id, item_id, added_by_user) values (%s, %s, true) "
        "on conflict (user_id, item_id) do update set added_by_user = true "
        "returning item_id, status, step, next_review_at",
        (user_id, item_id),
    ).fetchone()
    return state


@router.delete("/{item_id}", status_code=204)
def remove_from_my_list(item_id: int, user_id=Depends(get_current_user_id), db=Depends(get_db)):
    removed = db.execute(
        "delete from user_vocabulary where user_id = %s and item_id = %s returning item_id",
        (user_id, item_id),
    ).fetchone()
    if removed is None:
        raise HTTPException(status_code=404, detail="Kelime listende yok")


@router.get("/history")
def get_review_history(
    limit: int = Query(default=50, ge=1, le=200),
    user_id=Depends(get_current_user_id),
    db=Depends(get_db),
):
    reviews = db.execute(
        "select r.id, r.item_id, i.word, r.result, r.step_before, r.step_after, "
        "r.response_time_ms, r.reviewed_at "
        "from vocabulary_reviews r join vocabulary_items i on i.id = r.item_id "
        "where r.user_id = %s order by r.reviewed_at desc, r.id desc limit %s",
        (user_id, limit),
    ).fetchall()
    return {"reviews": reviews}


@router.get("/me")
def get_my_vocabulary(user_id=Depends(get_current_user_id), db=Depends(get_db)):
    words = db.execute(
        f"select {ITEM_COLUMNS}, uv.status, uv.step, uv.next_review_at, uv.last_reviewed_at, "
        "uv.correct_count, uv.wrong_count, uv.added_by_user "
        "from user_vocabulary uv join vocabulary_items i on i.id = uv.item_id "
        "where uv.user_id = %s order by uv.next_review_at",
        (user_id,),
    ).fetchall()

    counts = {"new": 0, "learning": 0, "strengthened": 0, "review_needed": 0}
    for word in words:
        counts[word["status"]] += 1

    return {"counts": counts, "words": words}
