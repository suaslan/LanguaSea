# scoring.py – Seviye testinin puanlama kuralları
#
# Bu dosya ne işe yarar?
# - Bir becerideki cevaplara bakarak kullanıcının tahmini CEFR seviyesini hesaplar.
# - Yöntem: kademeli eşik (seviyeler kolaydan zora sırayla kontrol edilir,
#   ilk geçilemeyen seviyede durulur).
# - Veritabanından ve endpoint'lerden bağımsızdır; bu sayede kolayca test edilir
#   ve ileride (ör. IRT) tek başına değiştirilebilir.

# CEFR seviyeleri, kolaydan zora sıralı.
# Sıra önemli: merdiven bu sırayla çıkılır.
LEVELS = ["A1", "A2", "B1", "B2", "C1", "C2"]

# Bir seviyenin "geçildi" sayılması için gereken en düşük doğru oranı.
# 2/3 = seviye başına 3 sorudan en az 2'si doğru olmalı.
PASS_THRESHOLD = 2 / 3

# Hiçbir seviye geçilemezse verilecek sonuç.
DEFAULT_LEVEL = "A1"

def calculate_level(answers):
     # Bir becerideki cevaplara bakarak tahmini CEFR seviyesini döndürür.
    # answers: [{"level": "A1", "is_correct": True}, ...] biçiminde liste
    result = DEFAULT_LEVEL

    # Merdiveni kolaydan zora sırayla çık
    for level in LEVELS:
        # Bu seviyedeki toplam ve doğru cevap sayısını say
        total = 0
        correct = 0
        for answer in answers:
            if answer["level"] == level:
                total = total + 1
                if answer["is_correct"]:
                    correct = correct + 1

        # Bu seviyeden hiç soru yoksa merdiveni burada bitir
        if total == 0:
            break

        # Doğru oranını hesapla ve karar ver
        ratio = correct / total
        if ratio >= PASS_THRESHOLD:
            result = level    # basamak geçildi
        else:
            break             # geçilemedi, dur

    return result

def priority_skills(results):
    # Seviye testi sonrası "öncelikli gelişim alanı" (README 4.5): en düşük seviyedeki beceriler.
    # results: [{"skill": "grammar", "estimated_level": "B1"}, ...]
    # Bütün beceriler aynı seviyedeyse öncelik belirtilmez (boş liste): ayırt edici bir fark yoktur.
    if not results:
        return []
    ranks = [LEVELS.index(result["estimated_level"]) for result in results]
    lowest = min(ranks)
    if lowest == max(ranks):
        return []
    return [result["skill"] for result, rank in zip(results, ranks) if rank == lowest]
