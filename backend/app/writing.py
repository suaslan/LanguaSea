# writing.py – Writing Assistant endpoint'leri
#
# Bu dosya ne işe yarar?
# - GET  /writing/tasks:       kullanıcının seviyesine uygun yazma görevlerini verir.
# - GET  /writing/tasks/{id}:  tek bir görevin ayrıntısı.
# - POST /writing/submissions: yazıyı yapay zekâya değerlendirtir, sonucu kaydeder ve
#                              öğrenen modeli (konu ustalığı) günceller.
# - GET  /writing/submissions: önceki yazılar; /writing/submissions/{id}: bir yazının geri bildirimi.
#
# README'ye uygunluk:
# - 6.2: 6 ölçütlü rubrik; geri bildirim = orijinal ifade, düzeltme, açıklama, alternatif
# - 3.6: WritingSubmissions tablosu; 5.1 / 5.5: hatalar konu ustalığını besler
# - 3.1 / 10.1: yapay zekâya sadece backend bağlanır; kimlik her istekte token'dan gelir
# - 11.2: yapay zekâ cevap veremezse kontrollü hata (503)
# - Günlük limit: kullanıcı başına DAILY_WRITING_LIMIT metin (aşılınca 429),
#   Türkiye saatiyle 00:00'da yenilenir.

import logging
import os
from typing import Literal

from fastapi import APIRouter, Depends, HTTPException
from pydantic import BaseModel, Field

from app.auth import get_current_user_id
from app.db import get_db
from app.learning import LEVEL_WINDOW, next_level, weak_topics
from app.mastery import record_topic_result
from app.writing_ai import WritingAIError, evaluate_writing

router = APIRouter(prefix="/writing", tags=["Writing Assistant"])
logger = logging.getLogger(__name__)

Level = Literal["A1", "A2", "B1", "B2", "C1", "C2"]

# Ayarlanabilir sınırlar (koda gömülmez; .env'den okunur)
DAILY_WRITING_LIMIT = int(os.getenv("DAILY_WRITING_LIMIT", "20"))
MAX_WORDS = 400  # veritabanındaki word_count sınırıyla aynı


# ---- Gelen verinin biçimi (README 3.4: biçim kontrolü) ----

class SubmissionRequest(BaseModel):
    task_id: int | None = None                     # None = serbest yazı
    body: str = Field(min_length=1, max_length=4000)


# ---- Yardımcı fonksiyonlar ----

def count_words(text):
    # Boşluklara göre kelime sayar: "I went  home." → 3
    return len(text.split())


def get_profile(db, user_id):
    # Profil yoksa 404: Flutter bunu görünce onboarding ekranını açar (profiles.py ile aynı kural).
    profile = db.execute(
        "select learning_goals, self_assessed_level, allow_ai_writing_evaluation "
        "from user_profiles where user_id = %s",
        (user_id,),
    ).fetchone()
    if profile is None:
        raise HTTPException(status_code=404, detail="Profil henüz oluşturulmadı")
    return profile


def get_writing_level(db, user_id, profile):
    # Yazma seviyesi henüz ölçülmediği için sırayla bakılır:
    # writing seviyesi → grammar seviyesi (seviye testinden) → öz değerlendirme → A1
    rows = db.execute(
        "select skill, current_level from user_skill_levels "
        "where user_id = %s and skill in ('writing', 'grammar')",
        (user_id,),
    ).fetchall()
    levels = {row["skill"]: row["current_level"] for row in rows}
    return (levels.get("writing") or levels.get("grammar")
            or profile["self_assessed_level"] or "A1")


def count_today_submissions(db, user_id):
    # Bugün (Türkiye saatiyle 00:00'dan beri) gönderilen yazı sayısı
    row = db.execute(
        "select count(*) as total from writing_submissions "
        "where user_id = %s and created_at >= "
        "date_trunc('day', now() at time zone 'Europe/Istanbul') at time zone 'Europe/Istanbul'",
        (user_id,),
    ).fetchone()
    return row["total"]


def get_weak_topics(db, user_id):
    # Öğrenen modelden zayıf grammar konuları (learning.weak_topics, README 5.5)
    rows = db.execute(
        "select topic, mastery, observations from user_topic_mastery "
        "where user_id = %s and skill = 'grammar'",
        (user_id,),
    ).fetchall()
    return weak_topics(rows)


def update_topic_mastery(db, user_id, errors):
    # Yazıdaki hatalara göre konu ustalığını günceller (README 5.5, 5.7).
    # Yazıda hata bulunmayan konular "doğru" sayılmaz; sadece hata kanıtı işlenir.
    # Aynı konuda birden çok hata olsa da bir yazı = o konu için bir kanıt
    topics = set()
    for error in errors:
        if error["topic"]:
            topics.add(error["topic"])

    for topic in topics:
        # Hata = 0 sonucu; okuma ve kaydetme ortak fonksiyonda (mastery.py)
        record_topic_result(db, user_id, "grammar", topic, 0)


def attach_grammar_notes(db, errors):
    # RAG (etikete dayalı getirme): yapay zekâ hatayı sabit listeden bir konuyla etiketler,
    # kural açıklaması ise ekibin doğruladığı grammar_explanations tablosundan getirilir.
    # Böylece kullanıcı yapay zekânın kısa açıklamasının yanında doğrulanmış kuralı görür;
    # yapay zekâ kendi hafızasından kural uydurmak zorunda kalmaz (README 6.3, 6.7).
    topics = list({error["topic"] for error in errors if error["topic"]})
    notes = {}
    if topics:
        rows = db.execute(
            "select topic, title, rule, examples, common_mistake, source "
            "from grammar_explanations where topic = any(%s)",
            (topics,),
        ).fetchall()
        notes = {row["topic"]: row for row in rows}

    # Konusu olmayan ya da anlatımı bulunmayan hatada grammar_note = None
    return [{**error, "grammar_note": notes.get(error["topic"])} for error in errors]


def update_writing_level(db, user_id, level):
    # Şu anki writing seviyesini son yazılara göre günceller (learning.next_level).
    # Sadece bu seviyede yazılan yazılar sayılır: seviye değişince sayım sıfırlanır.
    rows = db.execute(
        "select round((grammar_score + vocabulary_score + mechanics_score "
        "+ sentence_structure_score + coherence_score)::numeric / 5, 2) as average "
        "from writing_submissions where user_id = %s and level_at_submission = %s "
        "order by created_at desc, id desc limit %s",
        (user_id, level, LEVEL_WINDOW),
    ).fetchall()
    new_level = next_level(level, [float(row["average"]) for row in rows])
    if new_level == level:
        return None

    db.execute(
        "insert into user_skill_levels (user_id, skill, current_level, source) "
        "values (%s, 'writing', %s, 'practice') "
        "on conflict (user_id, skill) do update set "
        "current_level = excluded.current_level, source = excluded.source, updated_at = now()",
        (user_id, new_level),
    )
    return {"from": level, "to": new_level}


# ---- Endpoint'ler ----

@router.get("/tasks")
def list_tasks(
    level: Level | None = None,
    user_id=Depends(get_current_user_id),
    db=Depends(get_db),
):
    # Seviye verilmezse kullanıcının kendi seviyesindeki görevler döner.
    if level is None:
        level = get_writing_level(db, user_id, get_profile(db, user_id))

    tasks = db.execute(
        "select id, level, title, instructions, min_words, max_words "
        "from writing_tasks where level = %s and is_active order by id",
        (level,),
    ).fetchall()
    return {"level": level, "tasks": tasks}


@router.get("/tasks/{task_id}")
def get_task(task_id: int, _user_id=Depends(get_current_user_id), db=Depends(get_db)):
    # Tek bir görevin ayrıntısı (Flutter'da görev sayfası doğrudan açıldığında)
    task = db.execute(
        "select id, level, title, instructions, min_words, max_words "
        "from writing_tasks where id = %s and is_active",
        (task_id,),
    ).fetchone()
    if task is None:
        raise HTTPException(status_code=404, detail="Yazma görevi bulunamadı")
    return task


@router.get("/submissions")
def list_submissions(user_id=Depends(get_current_user_id), db=Depends(get_db)):
    # Kullanıcının önceki yazıları, yeniden eskiye (README 8.1: geçmiş yazılar).
    # Sadece kendi yazıları döner (README 10.1).
    submissions = db.execute(
        "select s.id, s.task_id, t.title as task_title, s.level_at_submission as level, "
        "s.word_count, s.created_at, "
        "round((s.grammar_score + s.vocabulary_score + s.mechanics_score "
        "+ s.sentence_structure_score + s.coherence_score)::numeric / 5, 1) as average_score, "
        "(select count(*) from writing_errors e where e.submission_id = s.id) as error_count "
        "from writing_submissions s left join writing_tasks t on t.id = s.task_id "
        "where s.user_id = %s order by s.created_at desc, s.id desc limit 50",
        (user_id,),
    ).fetchall()
    return {"submissions": submissions}


@router.get("/submissions/{submission_id}")
def get_submission(submission_id: int, user_id=Depends(get_current_user_id), db=Depends(get_db)):
    # Tek bir yazının metni, puanları ve hataları (geri bildirimi daha sonra yeniden görmek için).
    # Başkasının yazısı istenirse de 404 döner: yazının var olduğu bile belli edilmez (README 10.1).
    row = db.execute(
        "select s.id, s.task_id, t.title as task_title, s.body, s.word_count, "
        "s.level_at_submission as level, s.created_at, s.overall_comment, "
        "s.grammar_score, s.vocabulary_score, s.mechanics_score, s.sentence_structure_score, "
        "s.coherence_score, s.task_completion_score "
        "from writing_submissions s left join writing_tasks t on t.id = s.task_id "
        "where s.id = %s and s.user_id = %s",
        (submission_id, user_id),
    ).fetchone()
    if row is None:
        raise HTTPException(status_code=404, detail="Yazı bulunamadı")

    errors = db.execute(
        "select criterion, topic, original, correction, explanation, alternative "
        "from writing_errors where submission_id = %s order by id",
        (submission_id,),
    ).fetchall()

    return {
        "submission_id": row["id"],
        "task_id": row["task_id"],
        "task_title": row["task_title"],
        "body": row["body"],
        "created_at": row["created_at"],
        "level": row["level"],
        "word_count": row["word_count"],
        "scores": {
            "grammar": row["grammar_score"],
            "vocabulary": row["vocabulary_score"],
            "mechanics": row["mechanics_score"],
            "sentence_structure": row["sentence_structure_score"],
            "coherence": row["coherence_score"],
            "task_completion": row["task_completion_score"],
        },
        "errors": attach_grammar_notes(db, errors),
        "summary": row["overall_comment"],
    }


@router.post("/submissions", status_code=201)
def create_submission(
    body: SubmissionRequest,
    user_id=Depends(get_current_user_id),
    db=Depends(get_db),
):
    # 1) Günlük limit: yapay zekâ çağrılmadan ÖNCE kontrol edilir (gereksiz harcama olmasın)
    used_today = count_today_submissions(db, user_id)
    if used_today >= DAILY_WRITING_LIMIT:
        raise HTTPException(
            status_code=429,
            detail=f"Günlük {DAILY_WRITING_LIMIT} yazı hakkın doldu. Türkiye saatiyle 00:00'da yenilenir.",
        )

    # 2) Görev (varsa) gerçekten var ve etkin mi?
    task = None
    if body.task_id is not None:
        task = db.execute(
            "select id, instructions, min_words, max_words from writing_tasks where id = %s and is_active",
            (body.task_id,),
        ).fetchone()
        if task is None:
            raise HTTPException(status_code=404, detail="Yazma görevi bulunamadı")

    # 3) Kelime sınırı: görevin alt ve üst sınırı; serbest yazıda 1–MAX_WORDS
    text = body.body.strip()
    word_count = count_words(text)
    min_words = task["min_words"] if task else 1
    max_words = task["max_words"] if task else MAX_WORDS
    if word_count < max(min_words, 1) or word_count > max_words:
        raise HTTPException(
            status_code=422,
            detail=f"Yazı {min_words} ile {max_words} kelime arasında olmalı (şu an {word_count}).",
        )

    # 4) Kalıcı AI izni (README 10.3): izin yoksa (NULL veya false) yazı yapay zekâya gönderilmez
    profile = get_profile(db, user_id)
    if profile["allow_ai_writing_evaluation"] is not True:
        raise HTTPException(
            status_code=403,
            detail="Yazının yapay zekâyla değerlendirilmesine izin vermedin. Profil > Gizlilik bölümünden açabilirsin.",
        )

    # 5) Kişiselleştirme bilgileri: seviye, hedefler, zayıf konular (README 5.1)
    level = get_writing_level(db, user_id, profile)
    weak = get_weak_topics(db, user_id)

    # 6) Yapay zekâ değerlendirmesi
    try:
        result = evaluate_writing(
            text, level, profile["learning_goals"], weak,
            task["instructions"] if task else None,
        )
    except WritingAIError as error:
        logger.warning("Yazı değerlendirilemedi: %s", error)
        raise HTTPException(
            status_code=503,
            detail="Yazın şu an değerlendirilemedi. Lütfen biraz sonra tekrar dene.",
        )

    feedback = result["feedback"]
    scores = feedback["scores"]

    # 7) Yazıyı ve puanları kaydet (README 3.6)
    submission = db.execute(
        "insert into writing_submissions "
        "(user_id, task_id, body, word_count, level_at_submission, "
        "grammar_score, vocabulary_score, mechanics_score, sentence_structure_score, "
        "coherence_score, task_completion_score, overall_comment, model, input_tokens, output_tokens) "
        "values (%s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s, %s) "
        "returning id, created_at",
        (user_id, body.task_id, text, word_count, level,
         scores["grammar"], scores["vocabulary"], scores["mechanics"],
         scores["sentence_structure"], scores["coherence"], scores["task_completion"],
         feedback["summary"], result["model"], result["input_tokens"], result["output_tokens"]),
    ).fetchone()

    # 8) Her hatayı ayrı satır olarak kaydet (README 5.1: hata örüntüleri)
    for error in feedback["errors"]:
        db.execute(
            "insert into writing_errors "
            "(submission_id, criterion, topic, original, correction, explanation, alternative) "
            "values (%s, %s, %s, %s, %s, %s, %s)",
            (submission["id"], error["criterion"], error["topic"], error["original"],
             error["correction"], error["explanation"], error["alternative"]),
        )

    # 9) Öğrenen modeli güncelle (README 5.5)
    update_topic_mastery(db, user_id, feedback["errors"])

    # 10) Şu anki writing seviyesini pratikle güncelle (tasarım ilkesi: test sadece başlangıçtır)
    level_change = update_writing_level(db, user_id, level)

    # 11) RAG: her hatanın yanına konusunun doğrulanmış anlatımını ekle (README 6.3, 6.7)
    errors = attach_grammar_notes(db, feedback["errors"])

    # 12) Flutter'a geri bildirimi gönder
    return {
        "submission_id": submission["id"],
        "created_at": submission["created_at"],
        "level": level,
        "word_count": word_count,
        "scores": scores,
        "errors": errors,
        "summary": feedback["summary"],
        "remaining_today": DAILY_WRITING_LIMIT - used_today - 1,
        # Seviye değiştiyse {"from": "B1", "to": "B2"}; değişmediyse None
        "level_change": level_change,
    }
