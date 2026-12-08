# test_gamification.py – Seri ve rozet kurallarının (gamification.py) testleri
#
# Çalıştırma (backend klasöründe, sanal ortam etkinken):
#   python -m pytest tests/test_gamification.py

from datetime import date, timedelta

from app.gamification import BADGES, current_streak, earned_badges, longest_streak

TODAY = date(2026, 12, 9)


def days_ago(*numbers):
    return {TODAY - timedelta(days=n) for n in numbers}


# ---- current_streak (Elif yazar) ----

def test_bugun_dahil_art_arda_gunler():
    assert current_streak(days_ago(0, 1, 2), TODAY) == 3


def test_bugun_henuz_calisilmadiysa_seri_kaybolmaz():
    # README 8.3: cezalandırıcı değil; gün bitmeden seri sıfırlanmaz
    assert current_streak(days_ago(1, 2, 3), TODAY) == 3


def test_bosluktan_sonraki_gunler_sayilmaz():
    assert current_streak(days_ago(0, 1, 3, 4, 5), TODAY) == 2


def test_dun_de_bugun_de_calisilmadiysa_seri_sifir():
    assert current_streak(days_ago(2, 3), TODAY) == 0
    assert current_streak(set(), TODAY) == 0


# ---- longest_streak (Claude yazdı) ----

def test_en_uzun_seri():
    assert longest_streak(days_ago(0, 1, 5, 6, 7, 8, 20)) == 4
    assert longest_streak(set()) == 0


# ---- earned_badges (Elif yazar) ----

def test_rozetler_esige_gore_kazanilir():
    badges = earned_badges({"assessments": 1, "writings": 3, "strengthened_words": 0,
                            "practice_answers": 45, "longest_streak": 7})
    earned = {badge["id"]: badge["earned"] for badge in badges}
    assert earned == {"first_dive": True, "first_writing": True, "writer_10": False,
                      "word_hunter": False, "grammar_explorer": True, "streak_7": True}


def test_ilerleme_esigi_gecmez_ve_sira_korunur():
    badges = earned_badges({"writings": 3, "practice_answers": 45})
    assert [badge["id"] for badge in badges] == [badge["id"] for badge in BADGES]
    writer = next(badge for badge in badges if badge["id"] == "writer_10")
    assert (writer["progress"], writer["threshold"]) == (3, 10)
    explorer = next(badge for badge in badges if badge["id"] == "grammar_explorer")
    assert explorer["progress"] == 30


def test_eksik_istatistik_sifir_sayilir():
    badges = earned_badges({})
    assert not any(badge["earned"] for badge in badges)
    assert all(badge["progress"] == 0 for badge in badges)
    assert {"id", "title", "description", "earned", "progress", "threshold"} <= set(badges[0])
