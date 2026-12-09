# assessments.py – Seviye testi endpoint'leri
#
# Bu dosya ne işe yarar?
# - Flutter'ın seviye testi için çağıracağı adresleri (endpoint) tanımlar.
# - Akış: başlat → soruları al → cevapları gönder → bitir (seviye hesaplanır) → sonucu al
#
# README'ye uygunluk:
# - 3.4: Backend gelen verinin biçimini kontrol eder ve sonucu veritabanına kaydeder.
# - 4.5: Test bitince her beceri için ayrı tahmini seviye üretilir.
# - 4.7: Sonuç "tahmini CEFR düzeyi" olarak sunulur.
# - 3.4 / 10.1: Her istekte kimlik doğrulanır (auth.py); kullanıcı yalnızca
#   kendi test oturumlarına erişebilir.
# Güvenlik: Flutter'a giden sorularda doğru cevap (correct_option) YOKTUR;
# cevabın doğru olup olmadığına backend karar verir.

from fastapi import APIRouter, Depends, HTTPException
from pydantic import BaseModel, Field

from app.auth import get_current_user_id
from app.db import get_db
from app.mastery import record_topic_result
from app.scoring import calculate_level, priority_skills
from app.writing import get_weak_topics

router = APIRouter(prefix="/assessments", tags=["Seviye testi"])

# Seviye testinde ölçülen beceriler (onaylı kapsam: Grammar, Vocabulary, Reading)
TEST_SKILLS = ["grammar", "vocabulary", "reading"]


# ---- Gelen verinin biçimi (README 3.4: biçim kontrolü) ----

class Answer(BaseModel):
    question_id: int
    # None = "Bilmiyorum"; aksi hâlde 0–3 arası şık numarası
    selected_option: int | None = Field(default=None, ge=0, le=3)
    response_time_ms: int | None = Field(default=None, ge=0)


class AnswersRequest(BaseModel):
    answers: list[Answer] = Field(min_length=1)


# ---- Yardımcı fonksiyonlar ----

def get_own_session(db, session_id, user_id):
    # Oturumu getirir; oturum yoksa ya da başka kullanıcıya aitse 404 döner (README 10.1).
    session = db.execute(
        "select id, status, started_at, finished_at from assessment_sessions "
        "where id = %s and user_id = %s",
        (session_id, user_id),
    ).fetchone()
    if session is None:
        raise HTTPException(status_code=404, detail="Test oturumu bulunamadı")
    return session


def require_in_progress(session):
    if session["status"] != "in_progress":
        raise HTTPException(status_code=409, detail="Bu test oturumu artık devam etmiyor")


# ---- Endpoint'ler ----

@router.post("", status_code=201)
def start_assessment(user_id=Depends(get_current_user_id), db=Depends(get_db)):
    # Yeni bir test oturumu başlatır.
    # 1) Önce onboarding: profil yoksa test başlatılmaz (README 4.1: onboarding → seviye tespiti)
    profile = db.execute(
        "select 1 from user_profiles where user_id = %s", (user_id,)
    ).fetchone()
    if profile is None:
        raise HTTPException(status_code=409, detail="Seviye testinden önce onboarding'i tamamla")

    # 2) Seviye testi bir kez çözülür: test sadece başlangıç tahminidir, sonrasında seviye
    #    günlük çalışmalarla güncellenir (tasarım ilkesi). Tekrar çözmek test sonucunu ve
    #    pratikle güncellenen seviyeleri ezer, konu ustalığını da ikinci kez besler.
    completed = db.execute(
        "select 1 from assessment_sessions where user_id = %s and status = 'completed' limit 1",
        (user_id,),
    ).fetchone()
    if completed is not None:
        raise HTTPException(status_code=409, detail="Seviye testini daha önce tamamladın")

    session = db.execute(
        "insert into assessment_sessions (user_id) values (%s) "
        "returning id, status, started_at",
        (user_id,),
    ).fetchone()
    return {
        "session_id": session["id"],
        "status": session["status"],
        "started_at": session["started_at"],
    }


@router.get("/{session_id}/questions")
def get_questions(session_id: int, user_id=Depends(get_current_user_id), db=Depends(get_db)):
    # Testin sorularını ve okuma metinlerini döndürür. Doğru cevaplar gönderilmez.
    session = get_own_session(db, session_id, user_id)
    require_in_progress(session)

    passages = db.execute(
        "select id, level, title, body from reading_passages "
        "where id in (select passage_id from questions "
        "where is_active and purpose = 'placement' and skill = 'reading') "
        "order by level"
    ).fetchall()

    questions = db.execute(
        "select id, skill, level, prompt, options, passage_id from questions "
        "where is_active and purpose = 'placement' and skill = any(%s) "
        "order by skill, level, id",
        (TEST_SKILLS,),
    ).fetchall()

    return {"session_id": session_id, "passages": passages, "questions": questions}


@router.post("/{session_id}/answers")
def save_answers(
    session_id: int,
    body: AnswersRequest,
    user_id=Depends(get_current_user_id),
    db=Depends(get_db),
):
    # Cevapları kaydeder. Doğru/yanlış kararını backend verir.
    # Aynı soruya tekrar cevap gelirse eski cevabın yerine yazılır.
    session = get_own_session(db, session_id, user_id)
    require_in_progress(session)

    question_ids = [answer.question_id for answer in body.answers]
    rows = db.execute(
        "select id, correct_option from questions "
        "where is_active and purpose = 'placement' and skill = any(%s) and id = any(%s)",
        (TEST_SKILLS, question_ids),
    ).fetchall()
    correct_by_id = {row["id"]: row["correct_option"] for row in rows}

    unknown = [qid for qid in question_ids if qid not in correct_by_id]
    if unknown:
        raise HTTPException(status_code=422, detail=f"Geçersiz soru numarası: {unknown}")

    for answer in body.answers:
        # "Bilmiyorum" (None) her zaman yanlış sayılır
        is_correct = (
            answer.selected_option is not None
            and answer.selected_option == correct_by_id[answer.question_id]
        )
        db.execute(
            "insert into assessment_responses "
            "(session_id, question_id, selected_option, is_correct, response_time_ms) "
            "values (%s, %s, %s, %s, %s) "
            "on conflict (session_id, question_id) do update set "
            "selected_option = excluded.selected_option, "
            "is_correct = excluded.is_correct, "
            "response_time_ms = excluded.response_time_ms, "
            "answered_at = now()",
            (session_id, answer.question_id, answer.selected_option, is_correct,
             answer.response_time_ms),
        )

    return {"session_id": session_id, "saved": len(body.answers)}


def get_focus(db, user_id, results):
    # Öncelikli gelişim alanları (README 4.5): en düşük seviyedeki beceriler ve öğrenen modelin
    # zayıf grammar konuları. Veri yetersizse listeler boş gelir (kesin hüküm verilmez).
    return {
        "skills": priority_skills(results),
        "weak_topics": get_weak_topics(db, user_id),
    }


@router.post("/{session_id}/finish")
def finish_assessment(session_id: int, user_id=Depends(get_current_user_id), db=Depends(get_db)):
    # Testi bitirir: her beceri için seviyeyi hesaplar ve kaydeder.
    session = get_own_session(db, session_id, user_id)
    require_in_progress(session)

    # Bütün test soruları + verilen cevaplar. Cevaplanmamış soru yanlış sayılır.
    rows = db.execute(
        "select q.skill, q.level, coalesce(r.is_correct, false) as is_correct "
        "from questions q "
        "left join assessment_responses r "
        "  on r.question_id = q.id and r.session_id = %s "
        "where q.is_active and q.skill = any(%s)",
        (session_id, TEST_SKILLS),
    ).fetchall()

    results = []
    for skill in TEST_SKILLS:
        answers = [
            {"level": row["level"], "is_correct": row["is_correct"]}
            for row in rows
            if row["skill"] == skill
        ]
        level = calculate_level(answers)
        correct_count = sum(1 for answer in answers if answer["is_correct"])

        # Test sonucu: tarihî kayıt, hiç değişmez
        db.execute(
            "insert into skill_assessments "
            "(session_id, skill, estimated_level, correct_count, total_count) "
            "values (%s, %s, %s, %s, %s)",
            (session_id, skill, level, correct_count, len(answers)),
        )
        # Şu anki seviye: testten gelen başlangıç değeri (tasarım ilkesi)
        db.execute(
            "insert into user_skill_levels (user_id, skill, current_level, source) "
            "values (%s, %s, %s, 'assessment') "
            "on conflict (user_id, skill) do update set "
            "current_level = excluded.current_level, "
            "source = excluded.source, "
            "updated_at = now()",
            (user_id, skill, level),
        )
        results.append({
            "skill": skill,
            "estimated_level": level,
            "correct_count": correct_count,
            "total_count": len(answers),
        })

    # Öğrenen model: cevaplanan her soru kendi konusunun ustalığını besler (README 5.5).
    # Doğru → 1 (ustalık artar), yanlış veya "Bilmiyorum" → 0 (ustalık düşer).
    # Hiç cevaplanmayan sorular işlenmez: kullanıcı o soruya ulaşmamış olabilir.
    answered = db.execute(
        "select q.skill, q.topic, r.is_correct "
        "from assessment_responses r join questions q on q.id = r.question_id "
        "where r.session_id = %s and q.topic is not null "
        "order by q.level, q.id",
        (session_id,),
    ).fetchall()
    for row in answered:
        record_topic_result(db, user_id, row["skill"], row["topic"], 1 if row["is_correct"] else 0)

    db.execute(
        "update assessment_sessions set status = 'completed', finished_at = now() "
        "where id = %s",
        (session_id,),
    )

    return {
        "session_id": session_id,
        "status": "completed",
        "results": results,
        "focus": get_focus(db, user_id, results),
    }


@router.get("/{session_id}/result")
def get_result(session_id: int, user_id=Depends(get_current_user_id), db=Depends(get_db)):
    # Tamamlanmış bir testin sonucunu döndürür.
    session = get_own_session(db, session_id, user_id)
    if session["status"] != "completed":
        raise HTTPException(status_code=409, detail="Test henüz tamamlanmadı")

    results = db.execute(
        "select skill, estimated_level, correct_count, total_count "
        "from skill_assessments where session_id = %s order by skill",
        (session_id,),
    ).fetchall()

    return {
        "session_id": session_id,
        "finished_at": session["finished_at"],
        "note": "Tahmini CEFR düzeyidir; resmî bir sınav sonucu veya sertifika değildir.",
        "results": results,
        "focus": get_focus(db, user_id, results),
    }
