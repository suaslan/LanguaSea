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