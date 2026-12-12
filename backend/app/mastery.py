from app.learning import INITIAL_MASTERY, update_mastery


def record_topic_result(db, user_id, skill, topic, result):
    row = db.execute(
        "select mastery from user_topic_mastery "
        "where user_id = %s and skill = %s and topic = %s",
        (user_id, skill, topic),
    ).fetchone()
    old_mastery = float(row["mastery"]) if row else INITIAL_MASTERY

    new_mastery = update_mastery(old_mastery, result)

    db.execute(
        "insert into user_topic_mastery (user_id, skill, topic, mastery, observations) "
        "values (%s, %s, %s, %s, 1) "
        "on conflict (user_id, skill, topic) do update set "
        "mastery = excluded.mastery, "
        "observations = user_topic_mastery.observations + 1, "
        "updated_at = now()",
        (user_id, skill, topic, new_mastery),
    )
    return new_mastery
