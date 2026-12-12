from datetime import timedelta

WEEKLY_GOAL_DAYS = 5

BADGES = [
    {"id": "first_dive", "title": "İlk dalış", "description": "Seviye testini tamamla",
     "stat": "assessments", "threshold": 1},
    {"id": "first_writing", "title": "İlk yazı", "description": "İlk yazını değerlendirt",
     "stat": "writings", "threshold": 1},
    {"id": "writer_10", "title": "Kalem ustası", "description": "10 yazı değerlendirt",
     "stat": "writings", "threshold": 10},
    {"id": "word_hunter", "title": "Kelime avcısı", "description": "10 kelimeyi güçlendir",
     "stat": "strengthened_words", "threshold": 10},
    {"id": "grammar_explorer", "title": "Grammar kâşifi", "description": "30 alıştırma sorusu çöz",
     "stat": "practice_answers", "threshold": 30},
    {"id": "streak_7", "title": "7 günlük seri", "description": "7 gün art arda çalış",
     "stat": "longest_streak", "threshold": 7},
]


def current_streak(active_dates, today):
    day = today
    if day not in active_dates:
        day = today - timedelta(days=1)
    streak = 0
    while day in active_dates:
        streak += 1
        day = day - timedelta(days=1)
    return streak


def longest_streak(active_dates):
    longest = 0
    for day in active_dates:
        if day - timedelta(days=1) in active_dates:
            continue
        length = 1
        while day + timedelta(days=length) in active_dates:
            length += 1
        longest = max(longest, length)
    return longest


def earned_badges(stats):
    result = []
    for badge in BADGES:
        value = stats.get(badge["stat"], 0)
        result.append({
            "id": badge["id"],
            "title": badge["title"],
            "description": badge["description"],
            "earned": value >= badge["threshold"],
            "progress": min(value, badge["threshold"]),
            "threshold": badge["threshold"],
        })
    return result
