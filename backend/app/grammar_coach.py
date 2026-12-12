# Flutter'a giden sorularda doğru cevap YOKTUR; cevap gönderildikten sonra açıklamayla birlikte verilir.

from fastapi import APIRouter, Depends, HTTPException
from pydantic import BaseModel, Field

from app.auth import get_current_user_id
from app.db import get_db
from app.learning import MIN_OBSERVATIONS
from app.mastery import record_topic_result
from app.writing import get_profile, get_weak_topics, get_writing_level
from app.writing_ai import GRAMMAR_TOPICS

router = APIRouter(prefix="/grammar", tags=["Grammar Coach"])

PRACTICE_SIZE = 5


class PracticeAnswer(BaseModel):
    question_id: int
    selected_option: int | None = Field(default=None, ge=0, le=3)
    response_time_ms: int | None = Field(default=None, ge=0)


class PracticeRequest(BaseModel):
    answers: list[PracticeAnswer] = Field(min_length=1, max_length=20)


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
    question_ids = [answer.question_id for answer in body.answers]
    rows = db.execute(
        "select id, topic, correct_option, explanation from questions "
        "where is_active and purpose = 'practice' and skill = 'grammar' and id = any(%s)",
        (question_ids,),
    ).fetchall()
    questions = {row["id"]: row for row in rows}

    unknown = sorted(set(question_ids) - questions.keys())
    if unknown:
        raise HTTPException(status_code=422, detail=f"Geçersiz alıştırma sorusu: {unknown}")

    results = []
    for answer in body.answers:
        question = questions[answer.question_id]
        is_correct = answer.selected_option == question["correct_option"]

        db.execute(
            "insert into practice_responses "
            "(user_id, question_id, selected_option, is_correct, response_time_ms) "
            "values (%s, %s, %s, %s, %s)",
            (user_id, answer.question_id, answer.selected_option, is_correct,
             answer.response_time_ms),
        )
        record_topic_result(db, user_id, "grammar", question["topic"], 1 if is_correct else 0)

        results.append({
            "question_id": answer.question_id,
            "is_correct": is_correct,
            "correct_option": question["correct_option"],
            "explanation": question["explanation"],
        })

    topics = list({question["topic"] for question in questions.values()})
    mastery = db.execute(
        "select topic, mastery, observations from user_topic_mastery "
        "where user_id = %s and skill = 'grammar' and topic = any(%s)",
        (user_id, topics),
    ).fetchall()

    return {
        "correct_count": sum(1 for result in results if result["is_correct"]),
        "total_count": len(results),
        "results": results,
        "mastery": [
            {"topic": row["topic"], "mastery": float(row["mastery"]),
             "observations": row["observations"],
             "enough_data": row["observations"] >= MIN_OBSERVATIONS}
            for row in mastery
        ],
    }
