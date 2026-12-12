def context_order(goals):
    specific = []
    for goal in goals or []:
        if goal != "general" and goal not in specific:
            specific.append(goal)

    if not specific:
        return []
    return specific + ["general"]
