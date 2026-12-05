# mastery.py – Öğrenen modelin veritabanı kısmı: konu ustalığını kaydeder
#
# Bu dosya ne işe yarar?
# - Bir konudaki tek bir sonucu (doğru = 1, yanlış = 0) kullanıcının ustalık puanına işler.
# - Seviye testi, Writing ve ileride alıştırmalar aynı fonksiyonu kullanır:
#   tasarım ilkesi "test, alıştırma ve yazı aynı ustalığı besler" (README 5.5).
# - Hesaplama kuralı learning.py'dedir (update_mastery); burası sadece okur ve kaydeder.

from app.learning import INITIAL_MASTERY, update_mastery


def record_topic_result(db, user_id, skill, topic, result):
    # Eski ustalığı oku; kayıt yoksa başlangıç değeri (0.5)
    row = db.execute(
        "select mastery from user_topic_mastery "
        "where user_id = %s and skill = %s and topic = %s",
        (user_id, skill, topic),
    ).fetchone()
    old_mastery = float(row["mastery"]) if row else INITIAL_MASTERY

    # Doğru = 1, yanlış = 0 (learning.py'deki üstel hareketli ortalama)
    new_mastery = update_mastery(old_mastery, result)

    # Kaydet: yoksa ekle, varsa güncelle ve gözlem sayısını 1 artır
    db.execute(
        "insert into user_topic_mastery (user_id, skill, topic, mastery, observations) "
        "values (%s, %s, %s, %s, 1) "
        "on conflict (user_id, skill, topic) do update set "
        "mastery = excluded.mastery, "
        "observations = user_topic_mastery.observations + 1, "
        "updated_at = now()",
        (user_id, skill, topic, new_mastery),
    )
    return new_mastery
