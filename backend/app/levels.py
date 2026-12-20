# Şu anki seviye (user_skill_levels) pratikle güncellenir. Artırma/düşürme kuralı tektir:
# learning.next_level. Buradaki fonksiyonlar yalnızca o kurala verilecek kanıtı toplar.

from app.learning import (
    PRACTICE_WINDOW, VOCABULARY_WINDOW, answer_score, next_level, review_score,
)

# Son seviye değişikliğinden sonraki cevaplar sayılır; aynı cevaplar iki kez seviye değiştirmez.
SINCE_LAST_CHANGE = (
    "coalesce((select updated_at from user_skill_levels "
    "where user_id = %s and skill = %s), '-infinity'::timestamptz)"
)


def get_skill_level(db, user_id, skill):
    row = db.execute(
        "select current_level from user_skill_levels where user_id = %s and skill = %s",
        (user_id, skill),
    ).fetchone()
    if row:
        return row["current_level"]
    profile = db.execute(
        "select self_assessed_level from user_profiles where user_id = %s", (user_id,)
    ).fetchone()
    return (profile and profile["self_assessed_level"]) or "A1"


def save_level(db, user_id, skill, level):
    # clock_timestamp: bu değişikliğe yol açan cevap, yeni seviyenin kanıtı sayılmasın.
    db.execute(
        "insert into user_skill_levels (user_id, skill, current_level, source, updated_at) "
        "values (%s, %s, %s, 'practice', clock_timestamp()) "
        "on conflict (user_id, skill) do update set "
        "current_level = excluded.current_level, source = excluded.source, "
        "updated_at = excluded.updated_at",
        (user_id, skill, level),
    )


def apply_rule(db, user_id, skill, level, scores, window_size):
    new_level = next_level(level, scores, window_size)
    if new_level == level:
        return None
    save_level(db, user_id, skill, new_level)
    return {"from": level, "to": new_level}


def update_level_from_practice(db, user_id, skill):
    # Grammar ve Reading: aynı soru tekrar çözülürse yalnızca son cevabı sayılır.
    level = get_skill_level(db, user_id, skill)
    rows = db.execute(
        "select is_correct from ("
        "  select distinct on (r.question_id) r.id, r.is_correct, r.created_at "
        "  from practice_responses r join questions q on q.id = r.question_id "
        "  where r.user_id = %s and q.skill = %s and q.level = %s "
        f"  and r.created_at >= {SINCE_LAST_CHANGE} "
        "  order by r.question_id, r.created_at desc, r.id desc"
        ") latest order by created_at desc, id desc limit %s",
        (user_id, skill, level, user_id, skill, PRACTICE_WINDOW),
    ).fetchall()
    scores = [answer_score(row["is_correct"]) for row in rows]
    return apply_rule(db, user_id, skill, level, scores, PRACTICE_WINDOW)


def update_level_from_reviews(db, user_id):
    # Vocabulary: aynı kelimenin yalnızca son tekrarı sayılır.
    level = get_skill_level(db, user_id, "vocabulary")
    rows = db.execute(
        "select result from ("
        "  select distinct on (r.item_id) r.id, r.result, r.reviewed_at "
        "  from vocabulary_reviews r join vocabulary_items i on i.id = r.item_id "
        "  where r.user_id = %s and i.level = %s "
        f"  and r.reviewed_at >= {SINCE_LAST_CHANGE} "
        "  order by r.item_id, r.reviewed_at desc, r.id desc"
        ") latest order by reviewed_at desc, id desc limit %s",
        (user_id, level, user_id, "vocabulary", VOCABULARY_WINDOW),
    ).fetchall()
    scores = [review_score(row["result"]) for row in rows]
    return apply_rule(db, user_id, "vocabulary", level, scores, VOCABULARY_WINDOW)
