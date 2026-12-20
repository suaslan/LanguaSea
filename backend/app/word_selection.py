from app.learning import LEVELS


def word_levels(level):
    # Kullanıcının seviyesindeki kelimeler bitince bir üst seviyeden kelime önerilir.
    index = LEVELS.index(level)
    return LEVELS[index:index + 2]


def context_order(goals):
    specific = []
    for goal in goals or []:
        if goal != "general" and goal not in specific:
            specific.append(goal)

    if not specific:
        return []
    return specific + ["general"]
