# planning.py – Günlük öğrenme planının kuralları
#
# Bu dosya ne işe yarar?
# - Kullanıcının günlük çalışma süresini görevlere paylaştırır (build_daily_plan).
# - Veritabanına bağlanmaz; sadece hesap yapar. Bu yüzden kolayca test edilir
#   (tasarım ilkesi: kurallar ayrı, bağımsız ve test edilebilir fonksiyonlardır).
#
# README'ye uygunluk:
# - 2.4 (MVP) ve 5.6: günlük öğrenme planı; dağılım sabit değil, kullanıcıya göre değişir.
# - 5.4 / 5.5: zayıf konuya öncelik ve günlük süre sınırına göre görev seçimi.
# - 8.3: plan cezalandırıcı değil; süre yetmeyen görev plana hiç konmaz.

# Ayarlanabilir eşikler (koda gömülmez, buradan değiştirilir)
VOCABULARY_SHARE = 0.25     # günlük sürenin kelime tekrarına ayrılan payı
GRAMMAR_SHARE = 0.25        # günlük sürenin Grammar Coach alıştırmasına ayrılan payı
MIN_TASK_MINUTES = 5        # bir görev en az kaç dakika olabilir
MIN_WRITING_MINUTES = 10    # yazma görevi en az kaç dakika olabilir


def build_daily_plan(daily_minutes, due_words, weak_topic, writing_left):
    # Girdiler:
    #   daily_minutes: kullanıcının günlük çalışma süresi (5–240)
    #   due_words:     bugün çalışılabilecek kelime sayısı (tekrarı gelen + yeni)
    #   weak_topic:    Grammar Coach'un konusu (yoksa None)
    #   writing_left:  bugün kalan yazma hakkı
    # Çıktı: [{"type": "vocabulary" | "grammar" | "writing", "minutes": dakika, "topic": ...}, ...]
    #
    # Kural (sırayla):
    # 1) Bekleyen kelime varsa: kelime tekrarı = günlük sürenin VOCABULARY_SHARE kadarı
    #    (en az MIN_TASK_MINUTES, kalan süreden fazla değil).
    # 2) Kalan süre MIN_TASK_MINUTES'tan az değilse: grammar = günlük sürenin GRAMMAR_SHARE kadarı
    #    (en az MIN_TASK_MINUTES, kalan süreden fazla değil); "topic" = weak_topic.
    # 3) Yazma hakkı varsa ve kalan süre MIN_WRITING_MINUTES'tan az değilse: yazma = kalan sürenin tamamı.
    # 4) Hâlâ süre arttıysa ve planda görev varsa: artan süre son göreve eklenir.
    # Toplam süre hiçbir zaman daily_minutes'ı geçmez.
    tasks = []
    remaining = daily_minutes

    # 1) Kelime tekrarı
    if due_words > 0:
        minutes = max(MIN_TASK_MINUTES, round(daily_minutes * VOCABULARY_SHARE))
        minutes = min(minutes, remaining)
        tasks.append({"type": "vocabulary", "minutes": minutes})
        remaining -= minutes

    # 2) Grammar Coach alıştırması
    if remaining >= MIN_TASK_MINUTES:
        minutes = max(MIN_TASK_MINUTES, round(daily_minutes * GRAMMAR_SHARE))
        minutes = min(minutes, remaining)
        tasks.append({"type": "grammar", "minutes": minutes, "topic": weak_topic})
        remaining -= minutes

    # 3) Yazma görevi: kalan sürenin tamamı
    if writing_left > 0 and remaining >= MIN_WRITING_MINUTES:
        tasks.append({"type": "writing", "minutes": remaining})
        remaining = 0

    # 4) Artan süre son göreve eklenir
    if remaining > 0 and tasks:
        tasks[-1]["minutes"] += remaining

    return tasks
