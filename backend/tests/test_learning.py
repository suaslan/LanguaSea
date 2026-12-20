from app.learning import update_mastery, weak_topics


def test_hata_ustaligi_dusurur():
    assert update_mastery(0.5, 0) == 0.4


def test_dogru_ustaligi_artirir():
    assert update_mastery(0.4, 1) == 0.52


def test_tek_hata_ustaligi_cokertmez():
    assert update_mastery(0.9, 0) > 0.7


def test_ustalik_0_ile_1_arasinda_kalir():
    assert update_mastery(1.0, 1) == 1.0
    assert update_mastery(0.0, 0) == 0.0


def test_yetersiz_gozlemli_konu_secilmez():
    rows = [
        {"topic": "past simple", "mastery": 0.3, "observations": 6},
        {"topic": "present perfect", "mastery": 0.1, "observations": 2},
    ]
    assert weak_topics(rows) == ["past simple"]


def test_en_zayif_konular_siralanir():
    rows = [
        {"topic": "verb be", "mastery": 0.9, "observations": 8},
        {"topic": "past simple", "mastery": 0.3, "observations": 6},
        {"topic": "comparatives", "mastery": 0.5, "observations": 5},
    ]
    assert weak_topics(rows, limit=2) == ["past simple", "comparatives"]

from app.learning import LEVEL_WINDOW, next_level


def test_yeterli_yazi_yoksa_seviye_degismez():
    assert next_level("B1", [5.0] * (LEVEL_WINDOW - 1)) == "B1"


def test_yuksek_ortalama_seviyeyi_artirir():
    assert next_level("B1", [4.0, 4.2, 4.6, 4.0, 4.2]) == "B2"


def test_dusuk_ortalama_seviyeyi_dusurur():
    assert next_level("B1", [2.0, 1.8, 2.2, 2.0, 2.0]) == "A2"


def test_orta_ortalama_seviyeyi_korur():
    assert next_level("B1", [3.0, 3.4, 2.8, 3.6, 3.2]) == "B1"


def test_c2_ustune_a1_altina_gecilmez():
    assert next_level("C2", [5.0] * LEVEL_WINDOW) == "C2"
    assert next_level("A1", [1.0] * LEVEL_WINDOW) == "A1"


def test_sadece_son_yazilar_dikkate_alinir():
    assert next_level("A2", [4.4] * LEVEL_WINDOW + [1.0, 1.0]) == "B1"


from app.learning import PRACTICE_WINDOW, answer_score, level_after_writing, review_score


def scores(correct, wrong):
    return [answer_score(True)] * correct + [answer_score(False)] * wrong


def test_alistirma_cevaplari_ayni_kuralla_seviyeyi_gunceller():
    assert next_level("A2", scores(5, 1), PRACTICE_WINDOW) == "B1"
    assert next_level("A2", scores(4, 2), PRACTICE_WINDOW) == "A2"
    assert next_level("A2", scores(1, 5), PRACTICE_WINDOW) == "A1"
    assert next_level("A2", scores(5, 0), PRACTICE_WINDOW) == "A2"


def test_kelime_degerlendirmesi_puana_cevrilir():
    assert [review_score(r) for r in ("easy", "hard", "forgot")] == [5, 3, 1]


def test_zor_gorevde_iyi_yazilar_seviyeyi_bir_basamak_artirir():
    assert level_after_writing("A1", "B1", [4.5] * LEVEL_WINDOW) == "A2"


def test_zor_gorevdeki_dusuk_puan_seviyeyi_dusurmez():
    assert level_after_writing("A2", "B1", [1.5] * LEVEL_WINDOW) == "A2"


def test_kolay_gorev_seviyeyi_degistirmez():
    assert level_after_writing("B1", "A1", [5.0] * LEVEL_WINDOW) == "B1"
