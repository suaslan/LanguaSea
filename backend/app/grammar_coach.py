# grammar_coach.py – Grammar Coach endpoint'leri
#
# Bu dosya ne işe yarar?
# - GET  /grammar/coach:    kullanıcının en zayıf grammar konusu için kısa anlatım, örnekler,
#                           kontrollü alıştırma soruları ve yeni bir yazma görevi önerir.
# - POST /grammar/practice: alıştırma cevaplarını değerlendirir, kaydeder ve konu ustalığını günceller.
#
# README'ye uygunluk:
# - 6.3: tekrar eden hata örüntüsü (öğrenen modelin zayıf konusu) → kısa konu anlatımı, örnekler,
#   kontrollü alıştırma ve yeni uygulama görevi. Anlatım doğrulanmış havuzdan gelir (RAG);
#   havuzda anlatım yoksa kural uydurulmaz, "doğrulanmış anlatım yok" denir (6.3 adım 6, 11.2).
# - 5.5 / 5.7: alıştırma cevapları aynı konu ustalığını besler (record_topic_result).
# - Tasarım ilkesi: test ve alıştırma tek soru havuzunu kullanır (questions.purpose = 'practice');
#   her cevap soru, doğru/yanlış, süre ve zamanla kaydedilir (practice_responses).
# - Flutter'a giden sorularda doğru cevap YOKTUR; cevap gönderildikten sonra açıklamayla birlikte verilir.

from fastapi import APIRouter, Depends, HTTPException
from pydantic import BaseModel, Field

from app.auth import get_current_user_id
from app.db import get_db
from app.learning import MIN_OBSERVATIONS
from app.mastery import record_topic_result
from app.writing import get_profile, get_weak_topics, get_writing_level
from app.writing_ai import GRAMMAR_TOPICS

router = APIRouter(prefix="/grammar", tags=["Grammar Coach"])

PRACTICE_SIZE = 5  # bir alıştırmada en fazla kaç soru


# ---- Gelen verinin biçimi (README 3.4) ----

class PracticeAnswer(BaseModel):
    question_id: int
    # None = "Bilmiyorum" (yanlış sayılır); aksi hâlde 0–3 arası şık numarası
    selected_option: int | None = Field(default=None, ge=0, le=3)
    response_time_ms: int | None = Field(default=None, ge=0)


class PracticeRequest(BaseModel):
    answers: list[PracticeAnswer] = Field(min_length=1, max_length=20)


# ---- Endpoint'ler ----

@router.get("/coach")
def get_coach(
    topic: str | None = None,
    user_id=Depends(get_current_user_id),
    db=Depends(get_db),
):
    # Konu verilmezse öğrenen modelin en zayıf konusu seçilir; kullanıcı başka bir konuyu da seçebilir.
    if topic is not None and topic not in GRAMMAR_TOPICS:
        raise HTTPException(status_code=422, detail="Bilinmeyen grammar konusu")

    profile = get_profile(db, user_id)
    weak = get_weak_topics(db, user_id)
    reason = "chosen" if topic else "weak_topic"
    topic = topic or (weak[0] if weak else None)

    if topic is None:
        # README 8.2: veri yetersizken kesin iddia yok → konu dayatılmaz, liste sunulur
        return {
            "topic": None,
            "reason": "not_enough_data",
            "message": "Henüz zayıf bir konu belirlenecek kadar veri yok. Listeden bir konu seçebilirsin.",
            "weak_topics": [],
            "topics": GRAMMAR_TOPICS,
        }

    # 1) Doğrulanmış konu anlatımı (RAG)
    explanation = db.execute(
        "select topic, title, rule, examples, common_mistake, source "
        "from grammar_explanations where topic = %s",
        (topic,),
    ).fetchone()

    # 2) Konu ustalığı (öğrenen model)
    mastery = db.execute(
        "select mastery, observations from user_topic_mastery "
        "where user_id = %s and skill = 'grammar' and topic = %s",
        (user_id, topic),
    ).fetchone()

    # 3) Kontrollü alıştırma: alıştırma havuzundan bu konunun soruları (doğru cevap gönderilmez)
    questions = db.execute(
        "select id, level, topic, prompt, options from questions "
        "where is_active and purpose = 'practice' and skill = 'grammar' and topic = %s "
        "order by id limit %s",
        (topic, PRACTICE_SIZE),
    ).fetchall()

    # 4) Yeni uygulama görevi: kullanıcının seviyesinde bir yazma görevi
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
    # Cevapları değerlendirir. Doğru/yanlış kararını backend verir.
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

        # Her cevap kaydedilir (tasarım ilkesi; Faz-2 analizleri için veri)
        db.execute(
            "insert into practice_responses "
            "(user_id, question_id, selected_option, is_correct, response_time_ms) "
            "values (%s, %s, %s, %s, %s)",
            (user_id, answer.question_id, answer.selected_option, is_correct,
             answer.response_time_ms),
        )
        # Öğrenen model: doğru → 1, yanlış veya "Bilmiyorum" → 0 (seviye testiyle aynı kural)
        record_topic_result(db, user_id, "grammar", question["topic"], 1 if is_correct else 0)

        results.append({
            "question_id": answer.question_id,
            "is_correct": is_correct,
            "correct_option": question["correct_option"],
            "explanation": question["explanation"],
        })

    # Güncel ustalık (sonuç ekranında "ustalığın %40 → %52" gibi gösterilebilir)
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
