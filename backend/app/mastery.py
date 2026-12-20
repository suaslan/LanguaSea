from app.learning import INITIAL_MASTERY, update_mastery


def record_topic_results(db, user_id, skill, results):
    # results: [(konu, 1 ya da 0), ...]. Hepsi tek okuma ve tek yazma sorgusuyla kaydedilir.
    if not results:
        return

    topics = list(dict.fromkeys(topic for topic, _ in results))
    rows = db.execute(
        "select topic, mastery from user_topic_mastery "
        "where user_id = %s and skill = %s and topic = any(%s)",
        (user_id, skill, topics),
    ).fetchall()
    mastery = {topic: INITIAL_MASTERY for topic in topics}
    mastery.update({row["topic"]: float(row["mastery"]) for row in rows})
    counts = {topic: 0 for topic in topics}

    for topic, result in results:
        mastery[topic] = update_mastery(mastery[topic], result)
        counts[topic] += 1

    db.execute(
        "insert into user_topic_mastery (user_id, skill, topic, mastery, observations) "
        "select %s, %s, * from unnest(%s::text[], %s::numeric[], %s::integer[]) "
        "on conflict (user_id, skill, topic) do update set "
        "mastery = excluded.mastery, "
        "observations = user_topic_mastery.observations + excluded.observations, "
        "updated_at = now()",
        (user_id, skill, topics, [mastery[t] for t in topics], [counts[t] for t in topics]),
    )
