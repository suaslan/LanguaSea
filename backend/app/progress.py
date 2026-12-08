"""Authenticated progress aggregates over legacy and new workflow records."""

from fastapi import APIRouter, Depends

from app.auth import get_current_user_id
from app.db import get_db

router = APIRouter(prefix="/progress", tags=["Progress"])


@router.get("/me")
def get_my_progress(user_id=Depends(get_current_user_id), db=Depends(get_db)):
    writing = db.execute(
        "with own_submissions as ("
        "select id, created_at, null::text as status, "
        "'legacy'::text as source from writing_submissions "
        "where user_id = %s union all "
        "select id, created_at, status, 'new'::text as source "
        "from writing_submissions_v2 where user_id = %s) "
        "select count(*) filter "
        "(where source = 'legacy' or status <> 'draft')::int as total_submissions, "
        "count(*) filter (where (source = 'legacy' or status <> 'draft') "
        "and created_at >= now() - interval '7 days')::int "
        "as submissions_last_7_days, "
        "count(*) filter (where source = 'legacy')::int as legacy_submissions "
        "from own_submissions",
        (user_id, user_id),
    ).fetchone()

    feedback = db.execute(
        "select count(wf.submission_id) filter "
        "(where wf.created_at >= now() - interval '30 days')::int "
        "as evaluations_last_30_days, "
        "avg(wf.grammar_score) filter "
        "(where wf.created_at >= now() - interval '30 days')::float8 "
        "as grammar_average, "
        "avg(wf.vocabulary_score) filter "
        "(where wf.created_at >= now() - interval '30 days')::float8 "
        "as vocabulary_average, "
        "avg(wf.spelling_punctuation_score) filter "
        "(where wf.created_at >= now() - interval '30 days')::float8 "
        "as spelling_punctuation_average, "
        "avg(wf.sentence_structure_score) filter "
        "(where wf.created_at >= now() - interval '30 days')::float8 "
        "as sentence_structure_average, "
        "avg(wf.coherence_score) filter "
        "(where wf.created_at >= now() - interval '30 days')::float8 "
        "as coherence_average, "
        "avg(wf.task_completion_score) filter "
        "(where wf.created_at >= now() - interval '30 days')::float8 "
        "as task_completion_average, "
        "coalesce(sum(jsonb_array_length(wf.corrections)) filter "
        "(where wf.created_at >= now() - interval '30 days'), 0)::int "
        "as corrections_last_30_days "
        "from writing_feedback wf "
        "join writing_submissions_v2 ws on ws.id = wf.submission_id "
        "where ws.user_id = %s",
        (user_id,),
    ).fetchone()

    chart = db.execute(
        "select day::date as day, "
        "avg(wf.grammar_score)::float8 as grammar_average, "
        "avg(wf.vocabulary_score)::float8 as vocabulary_average, "
        "avg(wf.spelling_punctuation_score)::float8 as spelling_punctuation_average, "
        "avg(wf.sentence_structure_score)::float8 as sentence_structure_average, "
        "avg(wf.coherence_score)::float8 as coherence_average, "
        "avg(wf.task_completion_score)::float8 as task_completion_average "
        "from generate_series(current_date - interval '6 days', current_date, "
        "interval '1 day') as day "
        "left join writing_feedback wf on wf.created_at::date = day::date "
        "and wf.submission_id in ("
        "select id from writing_submissions_v2 where user_id = %s) "
        "group by day order by day",
        (user_id,),
    ).fetchall()

    recent_writings = db.execute(
        "select * from ("
        "select 'legacy:' || ws.id::text as id, ws.task_id, wt.title, wt.level, "
        "null::text as status, ws.word_count, ws.created_at, "
        "null::timestamptz as updated_at, "
        "(select count(*)::int from writing_errors we "
        "where we.submission_id = ws.id) as correction_count "
        "from writing_submissions ws "
        "left join writing_tasks wt on wt.id = ws.task_id "
        "where ws.user_id = %s union all "
        "select 'new:' || ws.id::text as id, ws.task_id, wt.title, wt.level, "
        "ws.status, ws.word_count, ws.created_at, ws.updated_at, "
        "case when wf.submission_id is null then null "
        "else jsonb_array_length(wf.corrections) end as correction_count "
        "from writing_submissions_v2 ws "
        "join writing_tasks wt on wt.id = ws.task_id "
        "left join writing_feedback wf on wf.submission_id = ws.id "
        "where ws.user_id = %s) entries "
        "order by created_at desc limit 5",
        (user_id, user_id),
    ).fetchall()

    vocabulary = db.execute(
        "select count(*)::int as total, "
        "count(*) filter (where status = 'new')::int as new, "
        "count(*) filter (where status = 'learning')::int as learning, "
        "count(*) filter (where status = 'strengthened')::int as strengthened, "
        "count(*) filter (where status = 'review_needed')::int as review_needed, "
        "count(*) filter (where next_review_at <= now())::int as due "
        "from user_vocabulary where user_id = %s",
        (user_id,),
    ).fetchone()
    recall = db.execute(
        "select count(*)::int as reviews_last_7_days, "
        "(count(*) filter (where result in ('hard', 'easy')) * 100.0 "
        "/ nullif(count(*), 0))::float8 as recall_rate_last_7_days "
        "from vocabulary_reviews where user_id = %s "
        "and reviewed_at >= now() - interval '7 days'",
        (user_id,),
    ).fetchone()

    topic_masteries = db.execute(
        "select skill, topic, mastery, observations, updated_at "
        "from user_topic_mastery where user_id = %s "
        "order by skill, topic",
        (user_id,),
    ).fetchall()

    return {
        "writing": {**writing, **feedback},
        "writing_chart_last_7_days": chart,
        "recent_writings": recent_writings,
        "vocabulary": {**vocabulary, **recall},
        "topic_masteries": topic_masteries,
    }
