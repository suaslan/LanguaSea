# Flutter'a giden sorularda doğru cevap YOKTUR; cevap gönderildikten sonra açıklamayla birlikte verilir.

from fastapi import APIRouter, Depends, HTTPException

from app.auth import get_current_user_id
from app.db import get_db
from app.learning import MIN_OBSERVATIONS
from app.practice import PracticeRequest, grade_practice
from app.writing import get_profile, get_weak_topics, get_writing_level
from app.writing_ai import GRAMMAR_TOPICS

router = APIRouter(prefix="/grammar", tags=["Grammar Coach"])

PRACTICE_SIZE = 5


@router.get("/coach")
def get_coach(
    topic: str | None = None,
    user_id=Depends(get_current_user_id),
    db=Depends(get_db),
):
    if topic is not None and topic not in GRAMMAR_TOPICS:
        raise HTTPException(status_code=422, detail="Bilinmeyen grammar konusu")

    profile = get_profile(db, user_id)
    weak = get_weak_topics(db, user_id)
    reason = "chosen" if topic else "weak_topic"
    topic = topic or (weak[0] if weak else None)

    if topic is None:
        return {
            "topic": None,
            "reason": "not_enough_data",
            "message": "Henüz zayıf bir konu belirlenecek kadar veri yok. Listeden bir konu seçebilirsin.",
            "weak_topics": [],
            "topics": GRAMMAR_TOPICS,
        }

    explanation = db.execute(
        "select topic, title, rule, examples, common_mistake, source "
        "from grammar_explanations where topic = %s",
        (topic,),
    ).fetchone()

    mastery = db.execute(
        "select mastery, observations from user_topic_mastery "
        "where user_id = %s and skill = 'grammar' and topic = %s",
        (user_id, topic),
    ).fetchone()

    questions = db.execute(
        "select id, level, topic, prompt, options from questions "
        "where is_active and purpose = 'practice' and skill = 'grammar' and topic = %s "
        "order by id limit %s",
        (topic, PRACTICE_SIZE),
    ).fetchall()

    level = get_writing_level(db, user_id, profile)
    task = db.execute(
        "select id, level, title, min_words, max_words from writing_tasks "
        "where level = %s and is_active order by random() limit 1",
        (level,),
    ).fetchone()

    return {
        "topic": topic,
        "reason": reason,
        "message": None if explanation else
            "Bu konu için doğrulanmış bir anlatım henüz yok; kural uydurmamak için gösterilmiyor.",
        "weak_topics": weak,
        "topics": GRAMMAR_TOPICS,
        "explanation": explanation,
        "mastery": None if mastery is None else {
            "mastery": float(mastery["mastery"]),
            "observations": mastery["observations"],
            "enough_data": mastery["observations"] >= MIN_OBSERVATIONS,
        },
        "questions": questions,
        "suggested_task": task,
    }


@router.post("/practice")
def submit_practice(
    body: PracticeRequest,
    user_id=Depends(get_current_user_id),
    db=Depends(get_db),
):
    return grade_practice(db, user_id, "grammar", body.answers)
