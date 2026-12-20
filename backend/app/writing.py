import logging
import os
from typing import Literal

from fastapi import APIRouter, Depends, HTTPException
from pydantic import BaseModel, Field

from app.auth import get_current_user_id
from app.db import get_db
from app.learning import LEVEL_WINDOW, level_after_writing, weak_topics
from app.levels import SINCE_LAST_CHANGE, save_level
from app.mastery import record_topic_results
from app.writing_ai import WritingAIError, evaluate_writing

router = APIRouter(prefix="/writing", tags=["Writing Assistant"])
logger = logging.getLogger(__name__)

Level = Literal["A1", "A2", "B1", "B2", "C1", "C2"]

DAILY_WRITING_LIMIT = int(os.getenv("DAILY_WRITING_LIMIT", "20"))
MAX_WORDS = 400


class SubmissionRequest(BaseModel):
    task_id: int | None = None
    body: str = Field(min_length=1, max_length=4000)


def count_words(text):
    return len(text.split())


def get_profile(db, user_id):
    profile = db.execute(
        "select learning_goals, self_assessed_level, allow_ai_writing_evaluation "
        "from user_profiles where user_id = %s",
        (user_id,),
    ).fetchone()
    if profile is None:
        raise HTTPException(status_code=404, detail="Profil henüz oluşturulmadı")
    return profile


def get_writing_level(db, user_id, profile):
    rows = db.execute(
        "select skill, current_level from user_skill_levels "
        "where user_id = %s and skill in ('writing', 'grammar')",
        (user_id,),
    ).fetchall()
    levels = {row["skill"]: row["current_level"] for row in rows}
    return (levels.get("writing") or levels.get("grammar")
            or profile["self_assessed_level"] or "A1")


def count_today_submissions(db, user_id):
    row = db.execute(
        "select count(*) as total from writing_submissions "
        "where user_id = %s and created_at >= "
        "date_trunc('day', now() at time zone 'Europe/Istanbul') at time zone 'Europe/Istanbul'",
        (user_id,),
    ).fetchone()
    return row["total"]


def get_weak_topics(db, user_id):
    rows = db.execute(
        "select topic, mastery, observations from user_topic_mastery "
        "where user_id = %s and skill = 'grammar'",
        (user_id,),
    ).fetchall()
    return weak_topics(rows)


def update_topic_mastery(db, user_id, errors):
    topics = {error["topic"] for error in errors if error["topic"]}
    record_topic_results(db, user_id, "grammar", [(topic, 0) for topic in sorted(topics)])


def attach_grammar_notes(db, errors):
    topics = list({error["topic"] for error in errors if error["topic"]})
    notes = {}
    if topics:
        rows = db.execute(
            "select topic, title, rule, examples, common_mistake, source "
            "from grammar_explanations where topic = any(%s)",
            (topics,),
        ).fetchall()
        notes = {row["topic"]: row for row in rows}

    return [{**error, "grammar_note": notes.get(error["topic"])} for error in errors]


def update_writing_level(db, user_id, level, text_level):
    rows = db.execute(
        "select round((grammar_score + vocabulary_score + mechanics_score "
        "+ sentence_structure_score + coherence_score)::numeric / 5, 2) as average "
        "from writing_submissions where user_id = %s and level_at_submission = %s "
        f"and created_at >= {SINCE_LAST_CHANGE} "
        "order by created_at desc, id desc limit %s",
        (user_id, text_level, user_id, "writing", LEVEL_WINDOW),
    ).fetchall()
    progress = {"level": text_level, "count": len(rows), "needed": LEVEL_WINDOW}

    new_level = level_after_writing(level, text_level, [float(row["average"]) for row in rows])
    if new_level != level:
        save_level(db, user_id, "writing", new_level)
        return {"from": level, "to": new_level}, progress

    # İlk yazıdan itibaren seviye kayıtlı olsun; tarih ilk yazının tarihidir ki
    # daha önceki yazılar da kanıt sayılsın.
    db.execute(
        "insert into user_skill_levels (user_id, skill, current_level, source, updated_at) "
        "select %s, 'writing', %s, 'practice', min(created_at) "
        "from writing_submissions where user_id = %s "
        "on conflict (user_id, skill) do nothing",
        (user_id, level, user_id),
    )
    return None, progress


@router.get("/tasks")
def list_tasks(
    level: Level | None = None,
    user_id=Depends(get_current_user_id),
    db=Depends(get_db),
):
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
    used_today = count_today_submissions(db, user_id)
    if used_today >= DAILY_WRITING_LIMIT:
        raise HTTPException(
            status_code=429,
            detail=f"Günlük {DAILY_WRITING_LIMIT} yazı hakkın doldu. Türkiye saatiyle 00:00'da yenilenir.",
        )

    task = None
    if body.task_id is not None:
        task = db.execute(
            "select id, level, instructions, min_words, max_words from writing_tasks where id = %s and is_active",
            (body.task_id,),
        ).fetchone()
        if task is None:
            raise HTTPException(status_code=404, detail="Yazma görevi bulunamadı")

    text = body.body.strip()
    word_count = count_words(text)
    min_words = task["min_words"] if task else 1
    max_words = task["max_words"] if task else MAX_WORDS
    if word_count < max(min_words, 1) or word_count > max_words:
        raise HTTPException(
            status_code=422,
            detail=f"Yazı {min_words} ile {max_words} kelime arasında olmalı (şu an {word_count}).",
        )

    profile = get_profile(db, user_id)
    if profile["allow_ai_writing_evaluation"] is not True:
        raise HTTPException(
            status_code=403,
            detail="Yazının yapay zekâyla değerlendirilmesine izin vermedin. Profil > Gizlilik bölümünden açabilirsin.",
        )

    user_level = get_writing_level(db, user_id, profile)
    # Görev seçildiyse yazı, görevin seviyesine göre değerlendirilir.
    level = task["level"] if task else user_level
    weak = get_weak_topics(db, user_id)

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

    for error in feedback["errors"]:
        db.execute(
            "insert into writing_errors "
            "(submission_id, criterion, topic, original, correction, explanation, alternative) "
            "values (%s, %s, %s, %s, %s, %s, %s)",
            (submission["id"], error["criterion"], error["topic"], error["original"],
             error["correction"], error["explanation"], error["alternative"]),
        )

    update_topic_mastery(db, user_id, feedback["errors"])

    level_change, level_progress = update_writing_level(db, user_id, user_level, level)

    errors = attach_grammar_notes(db, feedback["errors"])

    return {
        "submission_id": submission["id"],
        "created_at": submission["created_at"],
        "level": level,
        "word_count": word_count,
        "scores": scores,
        "errors": errors,
        "summary": feedback["summary"],
        "remaining_today": DAILY_WRITING_LIMIT - used_today - 1,
        "level_change": level_change,
        "level_progress": level_progress,
    }
