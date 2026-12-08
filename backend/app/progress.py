# progress.py – Gelişim paneli endpoint'i
#
# Bu dosya ne işe yarar?
# - GET /progress/me: kullanıcının gelişim panelinde gösterilecek bilgileri tek seferde verir:
#   beceri seviyeleri, konu ustalıkları (zayıf konular), Writing oturumları ve puan eğilimi.
#
# README'ye uygunluk:
# - 8.1: ana panelde beceri gelişimi ve kullanıcının bir sonraki adımı
# - 8.2: beceri bazlı performans eğilimi, tamamlanan görevler, Writing oturumları;
#        "veri yetersiz olduğunda kesin gelişim iddiası yapılmamalı" → enough_data alanı
# - 5.5: konu ustalığı 0–1; karar için en az MIN_OBSERVATIONS gözlem
# - 10.1: kullanıcı yalnızca kendi verisini görür (kimlik token'dan gelir)

from fastapi import APIRouter, Depends

from app.auth import get_current_user_id
from app.db import get_db
from app.learning import MIN_OBSERVATIONS, weak_topics

router = APIRouter(prefix="/progress", tags=["Gelişim paneli"])

RECENT_WRITINGS = 10  # panelde gösterilecek son yazı sayısı


@router.get("/me")
def get_my_progress(user_id=Depends(get_current_user_id), db=Depends(get_db)):
    # 1) Şu anki beceri seviyeleri (seviye testi ve alıştırmalarla güncellenir)
    levels = db.execute(
        "select skill, current_level, source, updated_at "
        "from user_skill_levels where user_id = %s order by skill",
        (user_id,),
    ).fetchall()

    # 2) Konu ustalıkları (öğrenen model)
    topic_rows = db.execute(
        "select skill, topic, mastery, observations, updated_at "
        "from user_topic_mastery where user_id = %s order by mastery",
        (user_id,),
    ).fetchall()
    topics = [
        {
            "skill": row["skill"],
            "topic": row["topic"],
            "mastery": float(row["mastery"]),
            "observations": row["observations"],
            # README 8.2: yeterli gözlem yoksa Flutter "henüz yeterli veri yok" göstersin
            "enough_data": row["observations"] >= MIN_OBSERVATIONS,
        }
        for row in topic_rows
    ]
    grammar_rows = [row for row in topics if row["skill"] == "grammar"]

    # 3) Writing özeti: toplam, son 7 gün, son 30 günün ortalama puanları
    writing_summary = db.execute(
        "select count(*) as total, "
        "count(*) filter (where created_at >= now() - interval '7 days') as last_7_days, "
        "count(*) filter (where created_at >= now() - interval '30 days') as last_30_days, "
        "(select count(*) from writing_errors e join writing_submissions s on s.id = e.submission_id "
        " where s.user_id = %s and s.created_at >= now() - interval '30 days') as errors_last_30_days, "
        "round(avg(grammar_score) filter (where created_at >= now() - interval '30 days'), 1) as grammar, "
        "round(avg(vocabulary_score) filter (where created_at >= now() - interval '30 days'), 1) as vocabulary, "
        "round(avg(mechanics_score) filter (where created_at >= now() - interval '30 days'), 1) as mechanics, "
        "round(avg(sentence_structure_score) filter (where created_at >= now() - interval '30 days'), 1) as sentence_structure, "
        "round(avg(coherence_score) filter (where created_at >= now() - interval '30 days'), 1) as coherence, "
        "round(avg(task_completion_score) filter (where created_at >= now() - interval '30 days'), 1) as task_completion "
        "from writing_submissions where user_id = %s",
        (user_id, user_id),
    ).fetchone()

    # 4) Son yazılar (eğilim grafiği ve geçmiş listesi için; en yeni önce)
    recent = db.execute(
        "select s.id, s.created_at, s.task_id, t.title as task_title, s.word_count, "
        "s.level_at_submission as level, "
        "round((s.grammar_score + s.vocabulary_score + s.mechanics_score "
        "+ s.sentence_structure_score + s.coherence_score)::numeric / 5, 1) as average_score, "
        "(select count(*) from writing_errors e where e.submission_id = s.id) as error_count "
        "from writing_submissions s left join writing_tasks t on t.id = s.task_id "
        "where s.user_id = %s order by s.created_at desc limit %s",
        (user_id, RECENT_WRITINGS),
    ).fetchall()

    # 4b) Son 7 günün grafiği: her gün (Türkiye saatiyle) yazı sayısı ve 5 ölçüt ortalaması.
    #     Yazı olmayan günde ortalama None (grafikte boşluk; 0 puan gibi gösterilmez).
    daily = db.execute(
        "select d::date as day, count(s.id) as count, "
        "round(avg((s.grammar_score + s.vocabulary_score + s.mechanics_score "
        "+ s.sentence_structure_score + s.coherence_score)::numeric / 5), 2) as average_score "
        "from generate_series((now() at time zone 'Europe/Istanbul')::date - 6, "
        "(now() at time zone 'Europe/Istanbul')::date, interval '1 day') as d "
        "left join writing_submissions s on s.user_id = %s "
        "and (s.created_at at time zone 'Europe/Istanbul')::date = d::date "
        "group by d order by d",
        (user_id,),
    ).fetchall()

    # 5) Kelime tekrarı (README 8.2: kelime tekrar başarısı)
    vocab_counts = db.execute(
        "select count(*) as total, "
        "count(*) filter (where status = 'new') as new, "
        "count(*) filter (where status = 'learning') as learning, "
        "count(*) filter (where status = 'strengthened') as strengthened, "
        "count(*) filter (where status = 'review_needed') as review_needed, "
        "count(*) filter (where next_review_at <= now()) as due_now "
        "from user_vocabulary where user_id = %s",
        (user_id,),
    ).fetchone()
    vocab_reviews = db.execute(
        "select count(*) as total, count(*) filter (where result <> 'forgot') as remembered "
        "from vocabulary_reviews where user_id = %s and reviewed_at >= now() - interval '7 days'",
        (user_id,),
    ).fetchone()

    total = writing_summary["total"]
    return {
        "levels": levels,
        "weak_topics": weak_topics(grammar_rows),
        "topics": topics,
        "writing": {
            "total": total,
            "last_7_days": writing_summary["last_7_days"],
            "last_30_days": writing_summary["last_30_days"],
            "errors_last_30_days": writing_summary["errors_last_30_days"],
            # Hiç yazı yoksa ortalama yok (None); 0 puan gibi gösterilmesin
            "average_scores_30_days": None if total == 0 else {
                key: (float(writing_summary[key]) if writing_summary[key] is not None else None)
                for key in ("grammar", "vocabulary", "mechanics",
                            "sentence_structure", "coherence", "task_completion")
            },
            "daily_last_7_days": [
                {"day": row["day"], "count": row["count"],
                 "average_score": float(row["average_score"]) if row["average_score"] is not None else None}
                for row in daily
            ],
            "recent": [
                {**row, "average_score": float(row["average_score"])} for row in recent
            ],
        },
        "vocabulary": {
            **vocab_counts,
            "reviews_last_7_days": vocab_reviews["total"],
            # Son 7 günde hatırlama oranı; hiç tekrar yoksa None (0 gibi gösterilmesin)
            "recall_rate_7_days": (
                round(vocab_reviews["remembered"] / vocab_reviews["total"], 2)
                if vocab_reviews["total"] else None
            ),
        },
    }
