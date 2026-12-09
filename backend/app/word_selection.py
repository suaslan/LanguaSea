# word_selection.py – Yeni kelimelerin kullanıcının öğrenme hedefine göre sıralanması
#
# Bu dosya ne işe yarar?
# - Kullanıcının hedefine (günlük, iş, akademik) uyan kelimeleri yeni kelime listesinde öne alır.
# - Veritabanına bağlanmaz; sadece hesap yapar (tasarım ilkesi: kurallar ayrı ve test edilebilir).
#
# README'ye uygunluk:
# - 2.3: kullanıcı öğrenme amacını seçer (günlük, iş, akademik, genel).
# - 5.5: motor, kullanıcının hedefiyle ilişkili içerikleri seçer.
# - Seviye filtresi değişmez: sadece kullanıcının seviyesindeki kelimelerin SIRASI değişir.


def context_order(goals):
    # Girdi:  goals = kullanıcının öğrenme hedefleri, ör. ["business", "general"]
    # Çıktı:  kelime bağlamlarının öncelik sırası (önce gelen önce gösterilir), ör. ["business", "general"]
    #
    # Kural:
    # 1) "general" dışındaki hedefler, kullanıcının verdiği sırayla en öne gelir.
    # 2) Bunların ardından "general" (her hedefe yarayan genel kelimeler) gelir.
    # 3) Listede olmayan bağlamlar (kullanıcının seçmediği hedefler) en sona kalır; hiç elenmez.
    # 4) Kullanıcı sadece "general" seçtiyse ya da hedef yoksa tercih yoktur: boş liste döner.
    specific = []
    for goal in goals or []:
        if goal != "general" and goal not in specific:
            specific.append(goal)

    if not specific:
        return []
    return specific + ["general"]
