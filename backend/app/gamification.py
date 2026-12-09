# gamification.py – Haftalık hedef, öğrenme serisi ve rozet kuralları
#
# Bu dosya ne işe yarar?
# - Öğrenme serisini (art arda çalışılan gün sayısı) ve kazanılan rozetleri hesaplar.
# - Veritabanına bağlanmaz; sadece hesap yapar (tasarım ilkesi: kurallar ayrı ve test edilebilir).
#
# README'ye uygunluk:
# - 8.3: günlük görev, haftalık hedef, öğrenme serisi ve rozet motivasyonu destekler; ama
#   oyunlaştırma öğrenmenin yerine geçmez ve CEZALANDIRICI olmamalıdır. Bu yüzden:
#   - Seri, gün bitmeden kaybolmaz (bugün henüz çalışılmadıysa dünden geriye sayılır).
#   - Kazanılan rozet geri alınmaz (en uzun seri gibi geçmişe dayalı ölçütler kullanılır).
# - 2.2 / 8.2: haftalık gelişim ve hedef tamamlama durumu.

from datetime import timedelta

# Ayarlanabilir eşikler
WEEKLY_GOAL_DAYS = 5   # haftalık hedef: haftada kaç gün çalışılsın (Pazartesi–Pazar)

# Rozetler: her rozet bir istatistiğin bir eşiğe ulaşmasıyla kazanılır.
# stat = earned_badges'e verilen istatistik sözlüğündeki anahtar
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
    # Girdiler:
    #   active_dates: kullanıcının çalıştığı günlerin kümesi (set of datetime.date)
    #   today:        bugünün tarihi (datetime.date, Türkiye saatiyle)
    # Çıktı: art arda çalışılan gün sayısı (int)
    #
    # Kural:
    # 1) Bugün çalışıldıysa saymaya bugünden başla.
    # 2) Bugün henüz çalışılmadıysa saymaya dünden başla (seri gün bitmeden kaybolmaz, README 8.3).
    # 3) Geriye doğru gün gün git; çalışılmış her gün için seriyi 1 artır, ilk boş günde dur.
    # İpucu: bir önceki gün = gun - timedelta(days=1)
    day = today
    if day not in active_dates:
        day = today - timedelta(days=1)   # bugün henüz çalışılmadı: dünden say
    streak = 0
    while day in active_dates:
        streak += 1
        day = day - timedelta(days=1)
    return streak


def longest_streak(active_dates):
    # Bugüne kadarki en uzun seri (rozetler bunu kullanır; seri bozulsa da rozet geri alınmaz).
    longest = 0
    for day in active_dates:
        # Sadece bir serinin İLK gününden saymaya başla (önceki gün boşsa)
        if day - timedelta(days=1) in active_dates:
            continue
        length = 1
        while day + timedelta(days=length) in active_dates:
            length += 1
        longest = max(longest, length)
    return longest


def earned_badges(stats):
    # Girdi:  stats = {"assessments": 1, "writings": 3, "strengthened_words": 0,
    #                  "practice_answers": 12, "longest_streak": 4}
    # Çıktı: BADGES'teki her rozet için, aynı sırayla:
    #   {"id": ..., "title": ..., "description": ...,
    #    "earned": True/False,               # istatistik eşiğe ulaştı mı?
    #    "progress": eşiği geçmeyen değer,   # ör. 3 yazı / eşik 10 → 3; 12 / eşik 10 → 10
    #    "threshold": eşik}
    # İstatistik sözlükte yoksa 0 sayılır.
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
