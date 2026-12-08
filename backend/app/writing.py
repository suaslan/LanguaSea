"""Authenticated writing task, legacy submission, and new workflow endpoints."""

import json
from typing import Literal

from fastapi import APIRouter, Depends, HTTPException, Query
from pydantic import BaseModel, ConfigDict, Field

from app.auth import get_current_user_id
from app.db import get_db
from app.privacy import ai_writing_consent_enabled
from app.writing_evaluation import (
    EvaluationProviderError,
    EvaluationUnavailableError,
    WritingEvaluationService,
)

router = APIRouter(prefix="/writing", tags=["Writing"])

CEFRLevel = Literal["A1", "A2", "B1", "B2", "C1", "C2"]
TASK_FIELDS = (
    "id, title, null::text as description, level, null::text as topic, "
    "instructions, null::text as example_text, "
    "min_words as minimum_words, max_words as maximum_words, "
    "null::smallint as estimated_minutes, created_at, is_free_write"
)


class SubmissionWrite(BaseModel):
    model_config = ConfigDict(extra="forbid")

    task_id: int = Field(ge=1)
    content: str = Field(max_length=10000)
    is_draft: bool = False


class SubmissionUpdate(BaseModel):
    model_config = ConfigDict(extra="forbid")

    content: str = Field(max_length=10000)
    is_draft: bool = False


def get_writing_evaluation_service():
    return WritingEvaluationService()


def _get_task(db, task_id):
    return db.execute(
        f"select {TASK_FIELDS} from writing_tasks "
        "where id = %s and is_active = true",
        (task_id,),
    ).fetchone()


def _new_submission_query(where_clause):
    return (
        "select 'new:' || ws.id::text as id, ws.id as storage_id, "
        "ws.user_id, ws.task_id, ws.content, ws.word_count, ws.status, "
        "ws.created_at, ws.updated_at, "
        "wt.title as task_title, null::text as task_description, "
        "wt.level as task_level, null::text as task_topic, "
        "wt.instructions as task_instructions, null::text as task_example_text, "
        "wt.min_words as task_minimum_words, wt.max_words as task_maximum_words, "
        "null::smallint as task_estimated_minutes, "
        "wt.is_free_write as task_is_free_write, "
        "wf.overall_feedback as feedback_overall_feedback, "
        "wf.grammar_score as feedback_grammar_score, "
        "wf.vocabulary_score as feedback_vocabulary_score, "
        "wf.spelling_punctuation_score as feedback_spelling_punctuation_score, "
        "wf.sentence_structure_score as feedback_sentence_structure_score, "
        "wf.coherence_score as feedback_coherence_score, "
        "wf.task_completion_score as feedback_task_completion_score, "
        "wf.corrections as feedback_corrections, "
        "wf.improved_version as feedback_improved_version, "
        "wf.strengths as feedback_strengths, "
        "wf.improvement_areas as feedback_improvement_areas, "
        "null::jsonb as legacy_feedback, '[]'::jsonb as legacy_errors "
        "from writing_submissions_v2 ws "
        "join writing_tasks wt on wt.id = ws.task_id "
        "left join writing_feedback wf on wf.submission_id = ws.id "
        f"{where_clause}"
    )


def _legacy_submission_query(where_clause):
    return (
        "select 'legacy:' || ws.id::text as id, ws.id as storage_id, "
        "ws.user_id, ws.task_id, ws.body as content, ws.word_count, "
        "null::text as status, ws.created_at, null::timestamptz as updated_at, "
        "wt.title as task_title, null::text as task_description, "
        "wt.level as task_level, null::text as task_topic, "
        "wt.instructions as task_instructions, null::text as task_example_text, "
        "wt.min_words as task_minimum_words, wt.max_words as task_maximum_words, "
        "null::smallint as task_estimated_minutes, "
        "false as task_is_free_write, "
        "null::text as feedback_overall_feedback, "
        "null::smallint as feedback_grammar_score, "
        "null::smallint as feedback_vocabulary_score, "
        "null::smallint as feedback_spelling_punctuation_score, "
        "null::smallint as feedback_sentence_structure_score, "
        "null::smallint as feedback_coherence_score, "
        "null::smallint as feedback_task_completion_score, "
        "null::jsonb as feedback_corrections, "
        "null::text as feedback_improved_version, "
        "null::jsonb as feedback_strengths, "
        "null::jsonb as feedback_improvement_areas, "
        "jsonb_build_object("
        "'scale', 5, 'grammar_score', ws.grammar_score, "
        "'vocabulary_score', ws.vocabulary_score, "
        "'mechanics_score', ws.mechanics_score, "
        "'sentence_structure_score', ws.sentence_structure_score, "
        "'coherence_score', ws.coherence_score, "
        "'task_completion_score', ws.task_completion_score, "
        "'overall_comment', ws.overall_comment) as legacy_feedback, "
        "coalesce((select jsonb_agg(jsonb_build_object("
        "'criterion', we.criterion, 'topic', we.topic, "
        "'original', we.original, 'correction', we.correction, "
        "'explanation', we.explanation, 'alternative', we.alternative, "
        "'grammar_explanation', case when ge.topic is null then null else "
        "jsonb_build_object('topic', ge.topic, 'level', ge.level, "
        "'title', ge.title, 'rule', ge.rule, 'examples', ge.examples, "
        "'common_mistake', ge.common_mistake) end) order by we.id) "
        "from writing_errors we "
        "left join grammar_explanations ge "
        "on ge.topic = we.topic and ge.level = wt.level "
        "where we.submission_id = ws.id), '[]'::jsonb) as legacy_errors "
        "from writing_submissions ws "
        "left join writing_tasks wt on wt.id = ws.task_id "
        f"{where_clause}"
    )


def _format_submission(row, db=None):
    task = None
    if row["task_id"] is not None and row["task_title"] is not None:
        task = {
            "id": row["task_id"],
            "title": row["task_title"],
            "description": row["task_description"],
            "level": row["task_level"],
            "topic": row["task_topic"],
            "instructions": row["task_instructions"],
            "example_text": row["task_example_text"],
            "minimum_words": row["task_minimum_words"],
            "maximum_words": row["task_maximum_words"],
            "estimated_minutes": row["task_estimated_minutes"],
            "is_free_write": row["task_is_free_write"],
        }

    feedback = None
    if row["feedback_overall_feedback"] is not None:
        feedback = {
            key: row[f"feedback_{key}"]
            for key in (
                "overall_feedback", "grammar_score", "vocabulary_score",
                "spelling_punctuation_score", "sentence_structure_score",
                "coherence_score", "task_completion_score", "corrections",
                "improved_version", "strengths", "improvement_areas",
            )
        }
        grammar_topics = sorted({
            correction["grammar_topic"]
            for correction in feedback["corrections"]
            if correction.get("grammar_topic")
        })
        if grammar_topics and db is not None:
            explanations = db.execute(
                "select topic, level, title, rule, examples, common_mistake "
                "from grammar_explanations where topic = any(%s) and level = %s",
                (grammar_topics, row["task_level"]),
            ).fetchall()
            by_topic = {item["topic"]: item for item in explanations}
            for correction in feedback["corrections"]:
                correction["grammar_explanation"] = by_topic.get(
                    correction.get("grammar_topic")
                )

    return {
        "id": row["id"],
        "task_id": row["task_id"],
        "user_id": row["user_id"],
        "content": row["content"],
        "word_count": row["word_count"],
        "status": row["status"],
        "created_at": row["created_at"],
        "updated_at": row["updated_at"],
        "task": task,
        "feedback": feedback,
        "legacy_feedback": row["legacy_feedback"],
        "legacy_errors": row["legacy_errors"],
    }


def _parse_submission_id(submission_id: str):
    prefix, separator, raw_id = submission_id.partition(":")
    if prefix not in ("new", "legacy") or not separator:
        raise HTTPException(status_code=404, detail="Writing submission not found")
    try:
        parsed_id = int(raw_id)
    except ValueError as error:
        raise HTTPException(
            status_code=404,
            detail="Writing submission not found",
        ) from error
    if parsed_id < 1:
        raise HTTPException(status_code=404, detail="Writing submission not found")
    return prefix, parsed_id


def _get_own_submission(db, submission_id, user_id, *, for_update=False):
    lock_clause = " for update of ws" if for_update else ""
    row = db.execute(
        _new_submission_query(
            "where ws.id = %s and ws.user_id = %s" + lock_clause
        ),
        (submission_id, user_id),
    ).fetchone()
    if row is None:
        raise HTTPException(status_code=404, detail="Writing submission not found")
    return row


def _get_own_legacy_submission(db, submission_id, user_id):
    row = db.execute(
        _legacy_submission_query("where ws.id = %s and ws.user_id = %s"),
        (submission_id, user_id),
    ).fetchone()
    if row is None:
        raise HTTPException(status_code=404, detail="Writing submission not found")
    return row


def _word_count(content):
    return len(content.split())


def _validate_submission(content, task, is_draft):
    count = _word_count(content)
    if count > task["maximum_words"]:
        raise HTTPException(
            status_code=422,
            detail=f"Writing cannot exceed {task['maximum_words']} words",
        )
    if is_draft:
        return count
    if not content.strip():
        raise HTTPException(status_code=422, detail="Writing content cannot be empty")
    if count < task["minimum_words"]:
        raise HTTPException(
            status_code=422,
            detail=f"Writing must contain at least {task['minimum_words']} words",
        )
    return count


@router.get("/tasks")
def list_tasks(
    level: CEFRLevel | None = Query(default=None),
    _user_id=Depends(get_current_user_id),
    db=Depends(get_db),
):
    query = (
        f"select {TASK_FIELDS} from writing_tasks "
        "where is_active = true and is_free_write = false"
    )
    params = ()
    if level is not None:
        query += " and level = %s"
        params = (level,)
    rows = db.execute(query + " order by level, id", params).fetchall()
    return rows


@router.get("/tasks/free")
def get_free_writing_task(
    level: CEFRLevel = Query(),
    _user_id=Depends(get_current_user_id),
    db=Depends(get_db),
):
    task = db.execute(
        f"select {TASK_FIELDS} from writing_tasks "
        "where is_active = true and is_free_write = true and level = %s",
        (level,),
    ).fetchone()
    if task is None:
        raise HTTPException(status_code=404, detail="Free writing task not found")
    return task


@router.get("/tasks/{task_id}")
def get_task(task_id: int, _user_id=Depends(get_current_user_id), db=Depends(get_db)):
    task = _get_task(db, task_id)
    if task is None:
        raise HTTPException(status_code=404, detail="Writing task not found")
    return task


@router.post("/submissions", status_code=201)
def create_submission(
    body: SubmissionWrite,
    user_id=Depends(get_current_user_id),
    db=Depends(get_db),
):
    task = _get_task(db, body.task_id)
    if task is None:
        raise HTTPException(status_code=404, detail="Writing task not found")
    word_count = _validate_submission(body.content, task, body.is_draft)
    status = "draft" if body.is_draft else "submitted"
    created = db.execute(
        "insert into writing_submissions_v2 "
        "(user_id, task_id, content, word_count, status) "
        "values (%s, %s, %s, %s, %s) returning id",
        (user_id, body.task_id, body.content, word_count, status),
    ).fetchone()
    return _format_submission(_get_own_submission(db, created["id"], user_id), db)


@router.get("/submissions")
def list_submissions(user_id=Depends(get_current_user_id), db=Depends(get_db)):
    new_rows = db.execute(
        _new_submission_query(
            "where ws.user_id = %s order by ws.updated_at desc"
        ),
        (user_id,),
    ).fetchall()
    legacy_rows = db.execute(
        _legacy_submission_query(
            "where ws.user_id = %s order by ws.created_at desc"
        ),
        (user_id,),
    ).fetchall()
    rows = sorted(
        [*new_rows, *legacy_rows],
        key=lambda row: row["created_at"],
        reverse=True,
    )
    return [_format_submission(row, db) for row in rows]


@router.get("/submissions/{submission_id}")
def get_submission(
    submission_id: str,
    user_id=Depends(get_current_user_id),
    db=Depends(get_db),
):
    source, parsed_id = _parse_submission_id(submission_id)
    if source == "legacy":
        row = _get_own_legacy_submission(db, parsed_id, user_id)
    else:
        row = _get_own_submission(db, parsed_id, user_id)
    return _format_submission(row, db)


@router.put("/submissions/{submission_id}")
def update_submission(
    submission_id: str,
    body: SubmissionUpdate,
    user_id=Depends(get_current_user_id),
    db=Depends(get_db),
):
    source, parsed_id = _parse_submission_id(submission_id)
    if source == "legacy":
        _get_own_legacy_submission(db, parsed_id, user_id)
        raise HTTPException(
            status_code=409,
            detail="Legacy writing submissions are read-only",
        )
    existing = _get_own_submission(db, parsed_id, user_id)
    if existing["status"] == "evaluated":
        raise HTTPException(status_code=409, detail="An evaluated submission is read-only")
    task = _get_task(db, existing["task_id"])
    word_count = _validate_submission(body.content, task, body.is_draft)
    status = "draft" if body.is_draft else "submitted"
    updated = db.execute(
        "update writing_submissions_v2 set content = %s, word_count = %s, "
        "status = %s, updated_at = now() where id = %s and user_id = %s "
        "returning id",
        (body.content, word_count, status, parsed_id, user_id),
    ).fetchone()
    if updated is None:
        raise HTTPException(status_code=404, detail="Writing submission not found")
    return _format_submission(_get_own_submission(db, parsed_id, user_id), db)


@router.post("/submissions/{submission_id}/evaluate")
def evaluate_submission(
    submission_id: str,
    user_id=Depends(get_current_user_id),
    db=Depends(get_db),
    service=Depends(get_writing_evaluation_service),
):
    source, parsed_id = _parse_submission_id(submission_id)
    if source == "legacy":
        _get_own_legacy_submission(db, parsed_id, user_id)
        raise HTTPException(
            status_code=409,
            detail="Legacy writing submissions cannot be evaluated again",
        )

    row = _get_own_submission(db, parsed_id, user_id, for_update=True)
    if row["status"] == "evaluated":
        return _format_submission(row, db)
    if row["status"] != "submitted":
        raise HTTPException(status_code=409, detail="Save and submit the writing before evaluation")
    if not ai_writing_consent_enabled():
        raise HTTPException(
            status_code=503,
            detail="AI writing evaluation is unavailable until consent storage is enabled",
        )

    consent = db.execute(
        "select allow_ai_writing_evaluation from user_profiles where user_id = %s",
        (user_id,),
    ).fetchone()
    if consent is None or consent["allow_ai_writing_evaluation"] is not True:
        raise HTTPException(
            status_code=403,
            detail="AI writing evaluation requires explicit user consent",
        )

    topics = db.execute(
        "select topic from grammar_explanations where level = %s order by topic",
        (row["task_level"],),
    ).fetchall()
    task = {
        key: row[f"task_{key}"]
        for key in ("title", "level", "instructions", "minimum_words", "maximum_words")
    }
    task["grammar_topics"] = [item["topic"] for item in topics]

    profile = db.execute(
        "select preferred_language from user_profiles where user_id = %s",
        (user_id,),
    ).fetchone()
    preferred_language = (
        profile["preferred_language"]
        if profile and profile["preferred_language"] in ("tr", "en")
        else "en"
    )
    try:
        feedback = service.evaluate(task, row["content"], preferred_language)
    except EvaluationUnavailableError as error:
        raise HTTPException(status_code=503, detail=str(error)) from error
    except EvaluationProviderError as error:
        raise HTTPException(status_code=502, detail=str(error)) from error

    feedback = WritingEvaluationService.validate_feedback(
        feedback.model_dump() if hasattr(feedback, "model_dump") else feedback
    )
    db.execute(
        "insert into writing_feedback "
        "(submission_id, overall_feedback, grammar_score, vocabulary_score, "
        "spelling_punctuation_score, sentence_structure_score, coherence_score, "
        "task_completion_score, corrections, improved_version, strengths, improvement_areas) "
        "values (%s, %s, %s, %s, %s, %s, %s, %s, %s::jsonb, %s, %s::jsonb, %s::jsonb)",
        (
            parsed_id,
            feedback.overall_feedback,
            feedback.grammar_score,
            feedback.vocabulary_score,
            feedback.spelling_punctuation_score,
            feedback.sentence_structure_score,
            feedback.coherence_score,
            feedback.task_completion_score,
            json.dumps([item.model_dump() for item in feedback.corrections]),
            feedback.improved_version,
            json.dumps(feedback.strengths),
            json.dumps(feedback.improvement_areas),
        ),
    )
    db.execute(
        "update writing_submissions_v2 set status = 'evaluated', updated_at = now() "
        "where id = %s and user_id = %s",
        (parsed_id, user_id),
    )
    return _format_submission(_get_own_submission(db, parsed_id, user_id), db)
