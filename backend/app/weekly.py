from datetime import timedelta

from fastapi import APIRouter, Depends

from app.auth import get_current_user_id
from app.db import get_db
from app.gamification import WEEKLY_GOAL_DAYS, current_streak, earned_badges, longest_streak

router = APIRouter(prefix="/progress", tags=["Gelişim paneli"])

LOCAL_DAY = "at time zone 'Europe/Istanbul')::date"

ACTIVE_DAYS_QUERY = (
    f"select distinct (created_at {LOCAL_DAY} as day from writing_submissions where user_id = %s "
    f"union select distinct (reviewed_at {LOCAL_DAY} from vocabulary_reviews where user_id = %s "
    f"union select distinct (created_at {LOCAL_DAY} from practice_responses where user_id = %s "
    f"union select distinct (r.answered_at {LOCAL_DAY} from assessment_responses r "
    "join assessment_sessions s on s.id = r.session_id where s.user_id = %s"
)


@router.get("/weekly")
def get_weekly_progress(user_id=Depends(get_current_user_id), db=Depends(get_db)):
    today = db.execute(
        "select (now() at time zone 'Europe/Istanbul')::date as today"
    ).fetchone()["today"]
    week_start = today - timedelta(days=today.weekday())

    rows = db.execute(ACTIVE_DAYS_QUERY, (user_id, user_id, user_id, user_id)).fetchall()
    active_dates = {row["day"] for row in rows}
    week_days = sorted(day for day in active_dates if week_start <= day <= today)

    this_week = db.execute(
        "select "
        f"(select count(*) from writing_submissions where user_id = %s and (created_at {LOCAL_DAY} >= %s) as writings, "
        f"(select count(*) from vocabulary_reviews where user_id = %s and (reviewed_at {LOCAL_DAY} >= %s) as vocabulary_reviews, "
        "(select count(*) from practice_responses r join questions q on q.id = r.question_id "
        f" where r.user_id = %s and q.skill = 'grammar' and (r.created_at {LOCAL_DAY} >= %s) as practice_answers, "
        "(select count(*) from practice_responses r join questions q on q.id = r.question_id "
        f" where r.user_id = %s and q.skill = 'reading' and (r.created_at {LOCAL_DAY} >= %s) as reading_answers",
        (user_id, week_start) * 4,
    ).fetchone()

    totals = db.execute(
        "select "
        "(select count(*) from assessment_sessions where user_id = %s and status = 'completed') as assessments, "
        "(select count(*) from writing_submissions where user_id = %s) as writings, "
        "(select count(*) from user_vocabulary where user_id = %s and status = 'strengthened') as strengthened_words, "
        "(select count(*) from practice_responses where user_id = %s) as practice_answers",
        (user_id, user_id, user_id, user_id),
    ).fetchone()
    longest = longest_streak(active_dates)

    return {
        "today": today,
        "week_start": week_start,
        "weekly_goal_days": WEEKLY_GOAL_DAYS,
        "active_days_this_week": len(week_days),
        "active_dates_this_week": week_days,
        "goal_met": len(week_days) >= WEEKLY_GOAL_DAYS,
        "this_week": this_week,
        "streak": {
            "current": current_streak(active_dates, today),
            "longest": longest,
        },
        "badges": earned_badges({**totals, "longest_streak": longest}),
    }
