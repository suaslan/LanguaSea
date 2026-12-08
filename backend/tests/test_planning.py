# test_planning.py – Günlük plan kuralının (planning.build_daily_plan) testleri
#
# Çalıştırma (backend klasöründe, sanal ortam etkinken):
#   python -m pytest tests/test_planning.py

from app.planning import MIN_TASK_MINUTES, build_daily_plan


def minutes(plan):
    return {task["type"]: task["minutes"] for task in plan}


def test_30_dakikalik_plan():
    # README 5.6'daki gibi 30 dakika: kelime ve grammar %25'er, kalan yazma
    plan = build_daily_plan(30, due_words=8, weak_topic="past simple", writing_left=20)
    assert minutes(plan) == {"vocabulary": 8, "grammar": 8, "writing": 14}
    assert [task["type"] for task in plan] == ["vocabulary", "grammar", "writing"]
    assert plan[1]["topic"] == "past simple"


def test_toplam_gunluk_sureyi_gecmez():
    for daily in (5, 10, 15, 30, 45, 60, 240):
        plan = build_daily_plan(daily, due_words=3, weak_topic=None, writing_left=20)
        assert sum(task["minutes"] for task in plan) <= daily
        assert all(task["minutes"] >= MIN_TASK_MINUTES for task in plan)


def test_bekleyen_kelime_yoksa_kelime_gorevi_yok():
    plan = build_daily_plan(30, due_words=0, weak_topic=None, writing_left=20)
    assert "vocabulary" not in minutes(plan)
    assert minutes(plan) == {"grammar": 8, "writing": 22}


def test_yazma_hakki_bittiyse_artan_sure_son_goreve():
    plan = build_daily_plan(30, due_words=5, weak_topic=None, writing_left=0)
    assert minutes(plan) == {"vocabulary": 8, "grammar": 22}


def test_5_dakikada_sadece_kelime():
    # Süre azsa öncelik bekleyen kelimelerde (unutmayı önleme, README 5.5)
    plan = build_daily_plan(5, due_words=4, weak_topic=None, writing_left=20)
    assert minutes(plan) == {"vocabulary": 5}


def test_15_dakikada_yazmaya_sure_kalmaz():
    # 15 dk: kelime 5 (en az), grammar 5 (en az) → kalan 5 < 10 → yazma yok, 5 dk grammar'a eklenir
    plan = build_daily_plan(15, due_words=4, weak_topic=None, writing_left=20)
    assert minutes(plan) == {"vocabulary": 5, "grammar": 10}
