# weekly.py – Haftalık hedef, öğrenme serisi ve rozetler endpoint'i
#
# Bu dosya ne işe yarar?
# - GET /progress/weekly: bu haftanın (Pazartesi–Pazar, Türkiye saatiyle) çalışma günleri,
#   haftalık hedef, öğrenme serisi ve rozetler.
# - Kurallar gamification.py'dedir (current_streak, longest_streak, earned_badges);
#   burası verileri toplar. Ayrı tablo yoktur: her şey mevcut kayıtlardan hesaplanır.
#
# README'ye uygunluk:
# - 8.3: haftalık hedef, öğrenme serisi, rozet (cezalandırıcı olmayan tasarım).
# - 8.2: haftalık görünüm, tamamlanan görev sayısı, hedef tamamlama durumu.
# - "Çalışılan gün" = o gün en az bir yazı, kelime tekrarı, alıştırma ya da test cevabı.

from datetime import timedelta

from fastapi import APIRouter, Depends

from app.auth import get_current_user_id
from app.db import get_db
from app.gamification import WEEKLY_GOAL_DAYS, current_streak, earned_badges, longest_streak

router = APIRouter(prefix="/progress", tags=["Gelişim paneli"])

LOCAL_DAY = "at time zone 'Europe/Istanbul')::date"  # zaman damgasını Türkiye gününe çevirir

ACTIVE_DAYS_QUERY = (
    f"select distinct (created_at {LOCAL_DAY} as day from writing_submissions where user_id = %s "
    f"union select distinct (reviewed_at {LOCAL_DAY} from vocabulary_reviews where user_id = %s "
    f"union select distinct (created_at {LOCAL_DAY} from practice_responses where user_id = %s "
    f"union select distinct (r.answered_at {LOCAL_DAY} from assessment_responses r "
    "join assessment_sessions s on s.id = r.session_id where s.user_id = %s"
)


@router.get("/weekly")
def get_weekly_progress(user_id=Depends(get_current_user_id), db=Depends(get_db)):
    # 1) Bugün (Türkiye saatiyle) ve haftanın başı (Pazartesi)
    today = db.execute(
        "select (now() at time zone 'Europe/Istanbul')::date as today"
    ).fetchone()["today"]
    week_start = today - timedelta(days=today.weekday())

    # 2) Çalışılan günler
    rows = db.execute(ACTIVE_DAYS_QUERY, (user_id, user_id, user_id, user_id)).fetchall()
    active_dates = {row["day"] for row in rows}
    week_days = sorted(day for day in active_dates if week_start <= day <= today)

    # 3) Bu haftanın sayıları (tamamlanan görevler, README 8.2)
    this_week = db.execute(
        "select "
        f"(select count(*) from writing_submissions where user_id = %s and (created_at {LOCAL_DAY} >= %s) as writings, "
        f"(select count(*) from vocabulary_reviews where user_id = %s and (reviewed_at {LOCAL_DAY} >= %s) as vocabulary_reviews, "
        f"(select count(*) from practice_responses where user_id = %s and (created_at {LOCAL_DAY} >= %s) as practice_answers",
        (user_id, week_start, user_id, week_start, user_id, week_start),
    ).fetchone()

    # 4) Rozet istatistikleri (toplamlar; kazanılan rozet geri alınmaz)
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
