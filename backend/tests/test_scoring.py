# test_scoring.py – scoring.py dosyasındaki calculate_level fonksiyonunun testleri
#
# Çalıştırma (backend klasöründe, sanal ortam etkinken):
#   python -m pytest

from app.scoring import calculate_level, priority_skills


def make_answers(results):
    # Yardımcı fonksiyon: {"A1": [True, True, False], ...} biçimindeki
    # sonuçları calculate_level'ın beklediği cevap listesine çevirir.
    answers = []
    for level, corrects in results.items():
        for is_correct in corrects:
            answers.append({"level": level, "is_correct": is_correct})
    return answers


def test_normal_kullanici():
    # A1, A2 ve B1 geçildi, B2'de takıldı → sonuç B1 olmalı
    answers = make_answers({
        "A1": [True, True, True],
        "A2": [True, True, True],
        "B1": [True, True, False],
        "B2": [True, False, False],
        "C1": [False, False, False],
        "C2": [False, False, False],
    })
    assert calculate_level(answers) == "B1"


def test_sansla_bilinen_zor_sorular_sayilmaz():
    # A2 geçilemedi; C1'deki doğrular şans sayılır → sonuç A1 olmalı
    answers = make_answers({
        "A1": [True, True, True],
        "A2": [False, False, False],
        "B1": [False, False, False],
        "B2": [False, False, False],
        "C1": [True, True, False],
        "C2": [False, False, False],
    })
    assert calculate_level(answers) == "A1"


def test_hic_seviye_gecilemezse_A1():
    # Hiçbir seviye geçilemedi → varsayılan sonuç A1 olmalı
    answers = make_answers({
        "A1": [False, False, False],
        "A2": [False, False, False],
        "B1": [False, False, False],
        "B2": [False, False, False],
        "C1": [False, False, False],
        "C2": [False, False, False],
    })
    assert calculate_level(answers) == "A1"


def test_tum_seviyeler_gecilirse_C2():
    # Her seviyede en az 2/3 doğru → sonuç C2 olmalı
    answers = make_answers({
        "A1": [True, True, True],
        "A2": [True, True, False],
        "B1": [True, True, True],
        "B2": [True, False, True],
        "C1": [True, True, True],
        "C2": [False, True, True],
    })
    assert calculate_level(answers) == "C2"


def test_bos_cevap_listesi_cokmez():
    # Uç durum: hiç cevap yoksa program çökmemeli, A1 dönmeli
    assert calculate_level([]) == "A1"

def result(skill, level):
    return {"skill": skill, "estimated_level": level}


def test_oncelikli_beceri_en_dusuk_seviyedekilerdir():
    # README 4.5: öncelikli gelişim alanları
    results = [result("grammar", "B1"), result("vocabulary", "A2"), result("reading", "B1")]
    assert priority_skills(results) == ["vocabulary"]


def test_en_dusuk_seviyede_birden_cok_beceri_varsa_hepsi_gelir():
    results = [result("grammar", "A2"), result("vocabulary", "A2"), result("reading", "B2")]
    assert priority_skills(results) == ["grammar", "vocabulary"]


def test_bütün_beceriler_ayni_seviyedeyse_oncelik_belirtilmez():
    results = [result("grammar", "B1"), result("vocabulary", "B1"), result("reading", "B1")]
    assert priority_skills(results) == []


def test_sonuc_yoksa_oncelik_belirtilmez():
    assert priority_skills([]) == []
