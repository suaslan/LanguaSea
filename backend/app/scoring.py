LEVELS = ["A1", "A2", "B1", "B2", "C1", "C2"]

PASS_THRESHOLD = 2 / 3

DEFAULT_LEVEL = "A1"

def calculate_level(answers):
    result = DEFAULT_LEVEL

    for level in LEVELS:
        total = 0
        correct = 0
        for answer in answers:
            if answer["level"] == level:
                total = total + 1
                if answer["is_correct"]:
                    correct = correct + 1

        if total == 0:
            break

        ratio = correct / total
        if ratio >= PASS_THRESHOLD:
            result = level
        else:
            break

    return result

def priority_skills(results):
    if not results:
        return []
    ranks = [LEVELS.index(result["estimated_level"]) for result in results]
    lowest = min(ranks)
    if lowest == max(ranks):
        return []
    return [result["skill"] for result, rank in zip(results, ranks) if rank == lowest]
