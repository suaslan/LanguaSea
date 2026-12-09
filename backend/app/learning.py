# learning.py - Ogrenen model: konu ogrenilmesindeki seviyeleri güncelleyen kurallar
#
# README 5.5 : her konu için 0-1 arasında ustalık göstergesi
# README 5.7: tek bir yanlış cevap planı bozmamalı 
# veritabanında ve yapay zekaya bağlı değildir: tek başına test edilebilir
LEARNING_RATE = 0.2
INITIAL_MASTERY = 0.5
MIN_OBSERVATIONS = 5


def update_mastery(old_mastery, result):
    new_mastery = old_mastery + LEARNING_RATE * (result - old_mastery)
    return round(new_mastery, 3)


def weak_topics(mastery_rows, limit=3):
    # Yeterli gözlemi olan konuları al (README 5.5: karar için yeterli veri)
    enough_data = []
    for row in mastery_rows:
        if row["observations"] >= MIN_OBSERVATIONS:
            enough_data.append(row)

    # Ustalığı en düşük olandan en yükseğe sırala
    enough_data.sort(key=lambda row: row["mastery"])

    # İlk "limit" tanesinin konu adlarını döndür
    result = []
    for row in enough_data[:limit]:
        result.append(row["topic"])
    return result


# --- Şu anki seviyenin pratikle güncellenmesi (tasarım ilkesi: test sadece başlangıçtır) ---
# Aynı seviyede yazılan son LEVEL_WINDOW yazının ortalamasına bakılır (README 5.7: yeterli gözlem).
LEVELS = ["A1", "A2", "B1", "B2", "C1", "C2"]
LEVEL_WINDOW = 5         # karar için gereken yazı sayısı
LEVEL_UP_AVERAGE = 4.0   # ortalama bu ve üstüyse bir basamak artar
LEVEL_DOWN_AVERAGE = 2.0 # ortalama bu ve altıysa bir basamak düşer


def next_level(current_level, recent_averages):
    # recent_averages: bu seviyede yazılan son yazıların ortalama puanları (1-5)
    if len(recent_averages) < LEVEL_WINDOW:
        return current_level

    window = recent_averages[:LEVEL_WINDOW]
    average = sum(window) / len(window)
    index = LEVELS.index(current_level)

    if average >= LEVEL_UP_AVERAGE and index < len(LEVELS) - 1:
        return LEVELS[index + 1]
    if average <= LEVEL_DOWN_AVERAGE and index > 0:
        return LEVELS[index - 1]
    return current_level
