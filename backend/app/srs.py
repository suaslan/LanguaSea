REVIEW_INTERVALS_DAYS = [1, 3, 7, 14, 30]
STRENGTHENED_STEP = 2


def next_step(step, result):
    if result == "easy":
        return min(step + 1, len(REVIEW_INTERVALS_DAYS) - 1)
    if result == "hard":
        return step
    return 0


def next_status(new_step, result):
    if result == "forgot":
        return "review_needed"
    if new_step >= STRENGTHENED_STEP:
        return "strengthened"
    return "learning"


def days_until_review(step):
    return REVIEW_INTERVALS_DAYS[step]
