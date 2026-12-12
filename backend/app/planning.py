VOCABULARY_SHARE = 0.25
GRAMMAR_SHARE = 0.25
MIN_TASK_MINUTES = 5
MIN_WRITING_MINUTES = 10


def build_daily_plan(daily_minutes, due_words, weak_topic, writing_left):
    tasks = []
    remaining = daily_minutes

    if due_words > 0:
        minutes = max(MIN_TASK_MINUTES, round(daily_minutes * VOCABULARY_SHARE))
        minutes = min(minutes, remaining)
        tasks.append({"type": "vocabulary", "minutes": minutes})
        remaining -= minutes

    if remaining >= MIN_TASK_MINUTES:
        minutes = max(MIN_TASK_MINUTES, round(daily_minutes * GRAMMAR_SHARE))
        minutes = min(minutes, remaining)
        tasks.append({"type": "grammar", "minutes": minutes, "topic": weak_topic})
        remaining -= minutes

    if writing_left > 0 and remaining >= MIN_WRITING_MINUTES:
        tasks.append({"type": "writing", "minutes": remaining})
        remaining = 0

    if remaining > 0 and tasks:
        tasks[-1]["minutes"] += remaining

    return tasks
