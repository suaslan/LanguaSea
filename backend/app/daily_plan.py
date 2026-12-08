# daily_plan.py – Günlük öğrenme planı endpoint'i
#
# Bu dosya ne işe yarar?
# - GET /plan/today: bugünün görevlerini (kelime tekrarı, Grammar Coach alıştırması, yazma)
#   süreleriyle verir ve her görevin bugün tamamlanıp tamamlanmadığını söyler.
# - Süre paylaşımı kuralı planning.py'dedir (build_daily_plan); burası verileri toplar.
# - Plan ayrı bir tabloda tutulmaz: her istekte mevcut verilerden yeniden hesaplanır
#   (README 5.7: yeni veri oluştukça plan güncellenir).
#
# README'ye uygunluk:
# - 2.4 (MVP), 5.6, 8.1: günlük öğrenme planı; ana panelde "günlük hedef ve önerilen görevler".
# - 5.1: girdiler = günlük süre, kelime tekrar geçmişi, konu ustalığı, görev tamamlama durumu.

from fastapi import APIRouter, Depends, HTTPException

from app.auth import get_current_user_id
from app.db import get_db
from app.planning import build_daily_plan
from app.vocabulary import DAILY_NEW_WORDS, TODAY_START, get_vocabulary_level
from app.writing import DAILY_WRITING_LIMIT, count_today_submissions, get_weak_topics

router = APIRouter(prefix="/plan", tags=["Günlük plan"])

PRACTICE_GOAL = 3  # Grammar görevi bugün en az kaç alıştırma cevabıyla tamamlanmış sayılır

TASK_TITLES = {
    "vocabulary": "Kelime tekrarı",
    "grammar": "Grammar alıştırması",
    "writing": "Yazma pratiği",
}


def count_words_for_today(db, user_id):
    # Bugün çalışılacak kelime sayısı = bugün zaten çalışılanlar + tekrarı gelenler + kalan yeni kelimeler.
    # Bugün çalışılanlar da sayılır; yoksa kelimeler bitince görev plandan kaybolurdu.
    reviewed_today = db.execute(
        "select count(distinct item_id) as total from vocabulary_reviews "
        f"where user_id = %s and reviewed_at >= {TODAY_START}",
        (user_id,),
    ).fetchone()["total"]
    due_now = db.execute(
        "select count(*) as total from user_vocabulary where user_id = %s and next_review_at <= now()",
        (user_id,),
    ).fetchone()["total"]
    started_today = db.execute(
        "select count(*) as total from user_vocabulary "
        f"where user_id = %s and not added_by_user and created_at >= {TODAY_START}",
        (user_id,),
    ).fetchone()["total"]
    available_new = db.execute(
        "select count(*) as total from vocabulary_items i "
        "where i.level = %s and i.is_active and not exists ("
        "  select 1 from user_vocabulary uv where uv.user_id = %s and uv.item_id = i.id)",
        (get_vocabulary_level(db, user_id), user_id),
    ).fetchone()["total"]
    new_left = min(max(DAILY_NEW_WORDS - started_today, 0), available_new)
    return reviewed_today, due_now, new_left


@router.get("/today")
def get_today_plan(user_id=Depends(get_current_user_id), db=Depends(get_db)):
    profile = db.execute(
        "select daily_minutes from user_profiles where user_id = %s", (user_id,)
    ).fetchone()
    if profile is None:
        raise HTTPException(status_code=404, detail="Profil henüz oluşturulmadı")
    daily_minutes = profile["daily_minutes"] or 15

    # 1) Planın girdileri
    reviewed_today, due_now, new_left = count_words_for_today(db, user_id)
    weak = get_weak_topics(db, user_id)
    written_today = count_today_submissions(db, user_id)
    practiced_today = db.execute(
        "select count(*) as total from practice_responses "
        f"where user_id = %s and created_at >= {TODAY_START}",
        (user_id,),
    ).fetchone()["total"]

    # 2) Süre paylaşımı (kural: planning.build_daily_plan)
    plan = build_daily_plan(
        daily_minutes,
        reviewed_today + due_now + new_left,
        weak[0] if weak else None,
        DAILY_WRITING_LIMIT - written_today,
    )

    # 3) Her görevin bugünkü durumu (görev tamamlama, README 5.1 ve 8.2)
    progress = {
        # Kelime: bugün en az bir kart çalışıldı ve bekleyen kelime kalmadı
        "vocabulary": (reviewed_today, reviewed_today + due_now + new_left,
                       reviewed_today > 0 and due_now + new_left == 0),
        "grammar": (practiced_today, PRACTICE_GOAL, practiced_today >= PRACTICE_GOAL),
        "writing": (written_today, 1, written_today >= 1),
    }
    tasks = []
    for task in plan:
        done_count, target, done = progress[task["type"]]
        tasks.append({
            **task,
            "title": TASK_TITLES[task["type"]],
            "done": done,
            "done_count": done_count,
            "target": target,
        })

    return {
        "daily_minutes": daily_minutes,
        "planned_minutes": sum(task["minutes"] for task in tasks),
        "completed_count": sum(1 for task in tasks if task["done"]),
        "tasks": tasks,
    }
