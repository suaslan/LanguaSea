# test_srs.py – Kelime tekrarı (aralıklı tekrar) kurallarının testleri
#
# Çalıştırma (backend klasöründe, sanal ortam etkinken):
#   python -m pytest

from app.srs import (
    REVIEW_INTERVALS_DAYS,
    days_until_review,
    next_status,
    next_step,
)

LAST_STEP = len(REVIEW_INTERVALS_DAYS) - 1


def test_kolay_bir_sonraki_araliga_gecer():
    assert next_step(0, "easy") == 1


def test_son_aralikta_kolay_son_aralikta_kalir():
    assert next_step(LAST_STEP, "easy") == LAST_STEP


def test_zorlandim_ayni_aralikta_kalir():
    assert next_step(2, "hard") == 2


def test_hatirlamadim_basa_doner():
    # README 7.2: unutulursa aralık kısalır
    assert next_step(3, "forgot") == 0


def test_hatirlamadim_tekrar_gerekli_olur():
    assert next_status(0, "forgot") == "review_needed"


def test_yedi_gune_ulasan_kelime_guclenir():
    # README 7.3: birden fazla oturumda başarılı hatırlama
    assert next_status(2, "easy") == "strengthened"


def test_erken_adimlarda_ogreniliyor():
    assert next_status(1, "easy") == "learning"
    assert next_status(0, "hard") == "learning"


def test_araliklar_readme_ile_ayni():
    # README 7.1: 1, 3, 7, 14, 30 gün
    assert [days_until_review(step) for step in range(LAST_STEP + 1)] == [1, 3, 7, 14, 30]
