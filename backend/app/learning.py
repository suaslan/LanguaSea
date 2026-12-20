LEARNING_RATE = 0.2
INITIAL_MASTERY = 0.5
MIN_OBSERVATIONS = 5


def update_mastery(old_mastery, result):
    new_mastery = old_mastery + LEARNING_RATE * (result - old_mastery)
    return round(new_mastery, 3)


def weak_topics(mastery_rows, limit=3):
    enough_data = []
    for row in mastery_rows:
        if row["observations"] >= MIN_OBSERVATIONS:
            enough_data.append(row)

    enough_data.sort(key=lambda row: row["mastery"])

    result = []
    for row in enough_data[:limit]:
        result.append(row["topic"])
    return result


LEVELS = ["A1", "A2", "B1", "B2", "C1", "C2"]
LEVEL_WINDOW = 5
LEVEL_UP_AVERAGE = 4.0
LEVEL_DOWN_AVERAGE = 2.0


def next_level(current_level, recent_averages, window_size=LEVEL_WINDOW):
    if len(recent_averages) < window_size:
        return current_level

    window = recent_averages[:window_size]
    average = sum(window) / len(window)
    index = LEVELS.index(current_level)

    if average >= LEVEL_UP_AVERAGE and index < len(LEVELS) - 1:
        return LEVELS[index + 1]
    if average <= LEVEL_DOWN_AVERAGE and index > 0:
        return LEVELS[index - 1]
    return current_level


# Alıştırma ve kelime sonuçları da yazı puanları gibi 1-5 ölçeğine çevrilir;
# böylece bütün beceriler aynı next_level kuralını kullanır.
PRACTICE_WINDOW = 6
VOCABULARY_WINDOW = 10
REVIEW_SCORES = {"easy": 5, "hard": 3, "forgot": 1}


def answer_score(is_correct):
    return 5 if is_correct else 1


def review_score(result):
    return REVIEW_SCORES[result]


def level_after_writing(current_level, text_level, recent_averages):
    new_level = next_level(current_level, recent_averages)
    if LEVELS.index(text_level) > LEVELS.index(current_level):
        # Daha zor görevdeki düşük puan seviyeyi düşürmez, yüksek puan bir basamak artırır.
        return max(new_level, current_level, key=LEVELS.index)
    if LEVELS.index(text_level) < LEVELS.index(current_level):
        return current_level
    return new_level
