# Grammar ve Reading alıştırmalarının ortak kısmı: cevapları kontrol et, kaydet, ustalığı ve
# seviyeyi güncelle. Doğru cevap Flutter'a ancak cevap gönderildikten sonra verilir.

from fastapi import HTTPException
from pydantic import BaseModel, Field

from app.learning import MIN_OBSERVATIONS
from app.levels import update_level_from_practice
from app.mastery import record_topic_results


class PracticeAnswer(BaseModel):
    question_id: int
    selected_option: int | None = Field(default=None, ge=0, le=3)
    response_time_ms: int | None = Field(default=None, ge=0)


class PracticeRequest(BaseModel):
    answers: list[PracticeAnswer] = Field(min_length=1, max_length=20)


def grade_practice(db, user_id, skill, answers):
    question_ids = [answer.question_id for answer in answers]
    rows = db.execute(
        "select id, topic, correct_option, explanation from questions "
        "where is_active and purpose = 'practice' and skill = %s and id = any(%s)",
        (skill, question_ids),
    ).fetchall()
    questions = {row["id"]: row for row in rows}

    unknown = sorted(set(question_ids) - questions.keys())
    if unknown:
        raise HTTPException(status_code=422, detail=f"Geçersiz alıştırma sorusu: {unknown}")

    results = []
    for answer in answers:
        question = questions[answer.question_id]
        results.append({
            "question_id": answer.question_id,
            "is_correct": answer.selected_option == question["correct_option"],
            "correct_option": question["correct_option"],
            "explanation": question["explanation"],
        })

    db.execute(
        "insert into practice_responses "
        "(user_id, question_id, selected_option, is_correct, response_time_ms) "
        "select %s, * from unnest(%s::bigint[], %s::smallint[], %s::boolean[], %s::integer[])",
        (user_id, question_ids,
         [answer.selected_option for answer in answers],
         [result["is_correct"] for result in results],
         [answer.response_time_ms for answer in answers]),
    )
    record_topic_results(db, user_id, skill, [
        (questions[result["question_id"]]["topic"], 1 if result["is_correct"] else 0)
        for result in results
    ])
    level_change = update_level_from_practice(db, user_id, skill)

    topics = list({question["topic"] for question in questions.values()})
    mastery = db.execute(
        "select topic, mastery, observations from user_topic_mastery "
        "where user_id = %s and skill = %s and topic = any(%s)",
        (user_id, skill, topics),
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
        "level_change": level_change,
    }
