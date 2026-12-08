# srs.py – Kelime tekrarı (aralıklı tekrar) kuralları
#
# README 7.1: başlangıç aralıkları 1, 3, 7, 14, 30 gün (kesin değil, ayarlanabilir)
# README 7.2: kolay hatırlanırsa aralık uzar, zorlanırsa / unutulursa kısalır
# README 7.3: kelime durumları (öğreniliyor, güçlendi, tekrar gerekli)
# Veritabanına bağlı değildir: tek başına test edilebilir.

REVIEW_INTERVALS_DAYS = [1, 3, 7, 14, 30]
STRENGTHENED_STEP = 2   # 7 günlük aralığa ulaşan kelime "güçlendi" sayılır


def next_step(step, result):
    # Kolay: bir sonraki aralığa geç (son aralıkta kal)
    if result == "easy":
        return min(step + 1, len(REVIEW_INTERVALS_DAYS) - 1)
    # Zorlandım: aynı aralıkta kal
    if result == "hard":
        return step
    # Hatırlamadım: başa dön
    return 0


def next_status(new_step, result):
    if result == "forgot":
        return "review_needed"
    if new_step >= STRENGTHENED_STEP:
        return "strengthened"
    return "learning"


def days_until_review(step):
    # Bu adımda kaç gün sonra tekrar gösterilecek
    return REVIEW_INTERVALS_DAYS[step]