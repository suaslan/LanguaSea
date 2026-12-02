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
