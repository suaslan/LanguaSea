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

# --- next_level: şu anki seviyenin pratikle güncellenmesi ---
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
    # En yeni 5 yazı yüksek; daha eski düşük yazılar kararı etkilemez
    assert next_level("A2", [4.4] * LEVEL_WINDOW + [1.0, 1.0]) == "B1"
