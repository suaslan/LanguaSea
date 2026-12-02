# test_learning.py – Öğrenen model kurallarının testleri
#
# Çalıştırma (backend klasöründe, sanal ortam etkinken):
#   python -m pytest

from app.learning import update_mastery, weak_topics


def test_hata_ustaligi_dusurur():
    assert update_mastery(0.5, 0) == 0.4


def test_dogru_ustaligi_artirir():
    assert update_mastery(0.4, 1) == 0.52


def test_tek_hata_ustaligi_cokertmez():
    # README 5.7: tek bir yanlış planı bozmamalı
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