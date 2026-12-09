# profiles.py – Kullanıcı profili endpoint'leri
#
# Bu dosya ne işe yarar?
# - Flutter'ın onboarding ekranında toplanan bilgileri kaydeder ve geri verir.
# - Kullanıcının şu anki beceri seviyelerini (user_skill_levels) döndürür.
#
# README'ye uygunluk:
# - 3.6 UserProfiles: öğrenme hedefi, çalışma süresi ve kullanıcı tercihleri
# - 2.3: öğrenme amaçlarından biri veya birkaçı seçilebilir
# - 4.1: isteğe bağlı öz değerlendirme; test sonucunun yerine geçmez
# - 10.3: yazının yapay zekâya gönderilmesine kalıcı izin (PUT /profile/me/ai-writing-consent)
# - 10.1: kullanıcı yalnızca KENDİ profilini okuyup değiştirebilir
#   (adreslerde kullanıcı numarası yok; kimlik her zaman token'dan gelir: /profile/me)

from typing import Literal

from fastapi import APIRouter, Depends, HTTPException, Query, Response
from pydantic import BaseModel, Field

from app.auth import get_current_user_id
from app.db import get_db

router = APIRouter(prefix="/profile", tags=["Profil"])

# README 2.3'teki öğrenme amaçları
LearningGoal = Literal["daily", "business", "academic", "general"]
Level = Literal["A1", "A2", "B1", "B2", "C1", "C2"]


# ---- Gelen verinin biçimi (README 3.4: biçim kontrolü) ----

class ProfileRequest(BaseModel):
    learning_goals: list[LearningGoal] = Field(min_length=1)
    daily_minutes: int = Field(ge=5, le=240)
    preferred_language: Literal["tr", "en"] = "tr"
    # None = kullanıcı seviyesini bilmiyor (README 4.1: isteğe bağlı)
    self_assessed_level: Level | None = None


class AiConsentRequest(BaseModel):
    # README 10.3: yazının yapay zekâya gönderilmesine kalıcı izin (true = izin, false = geri al)
    allow_ai_writing_evaluation: bool


PROFILE_COLUMNS = (
    "learning_goals, daily_minutes, preferred_language, self_assessed_level, "
    "allow_ai_writing_evaluation, created_at, updated_at"
)


# ---- Endpoint'ler ----

@router.get("/me")
def get_my_profile(user_id=Depends(get_current_user_id), db=Depends(get_db)):
    # Profili döndürür. Profil yoksa 404: Flutter bunu görünce onboarding ekranını açar.
    profile = db.execute(
        f"select {PROFILE_COLUMNS} from user_profiles where user_id = %s",
        (user_id,),
    ).fetchone()
    if profile is None:
        raise HTTPException(status_code=404, detail="Profil henüz oluşturulmadı")

    # Seviye testi tamamlandı mı? Flutter açılışta buna göre test ekranını ya da ana sayfayı açar.
    completed = db.execute(
        "select 1 from assessment_sessions where user_id = %s and status = 'completed' limit 1",
        (user_id,),
    ).fetchone()
    return {**profile, "assessment_completed": completed is not None}


@router.put("/me")
def save_my_profile(
    body: ProfileRequest,
    user_id=Depends(get_current_user_id),
    db=Depends(get_db),
):
    # Profili oluşturur; varsa günceller (onboarding ve ayarlar ekranı aynı adresi kullanır).
    # Aynı amaç iki kez gönderilirse bir kez kaydedilir; sıra korunur.
    goals = list(dict.fromkeys(body.learning_goals))

    profile = db.execute(
        "insert into user_profiles "
        "(user_id, learning_goals, daily_minutes, preferred_language, self_assessed_level) "
        "values (%s, %s, %s, %s, %s) "
        "on conflict (user_id) do update set "
        "learning_goals = excluded.learning_goals, "
        "daily_minutes = excluded.daily_minutes, "
        "preferred_language = excluded.preferred_language, "
        "self_assessed_level = excluded.self_assessed_level, "
        "updated_at = now() "
        f"returning {PROFILE_COLUMNS}",
        (user_id, goals, body.daily_minutes, body.preferred_language,
         body.self_assessed_level),
    ).fetchone()
    return profile


@router.put("/me/ai-writing-consent")
def set_ai_writing_consent(
    body: AiConsentRequest,
    user_id=Depends(get_current_user_id),
    db=Depends(get_db),
):
    # Kalıcı AI iznini açar ya da kapatır (README 10.3). Profil ekranındaki anahtar bunu kullanır.
    # İzin kapalıyken Writing değerlendirmesi 403 verir ve yapay zekâ hiç çağrılmaz (writing.py).
    profile = db.execute(
        "update user_profiles set allow_ai_writing_evaluation = %s, updated_at = now() "
        f"where user_id = %s returning {PROFILE_COLUMNS}",
        (body.allow_ai_writing_evaluation, user_id),
    ).fetchone()
    if profile is None:
        raise HTTPException(status_code=404, detail="Profil henüz oluşturulmadı")
    return profile


@router.get("/me/levels")
def get_my_levels(user_id=Depends(get_current_user_id), db=Depends(get_db)):
    # Kullanıcının şu anki beceri seviyelerini döndürür (ana sayfa ve gelişim paneli için).
    # Henüz test çözülmediyse boş liste döner.
    levels = db.execute(
        "select skill, current_level, source, updated_at "
        "from user_skill_levels where user_id = %s order by skill",
        (user_id,),
    ).fetchall()
    return {"levels": levels}


# Kullanıcının bütün öğrenme verileri. Sıra önemlidir: önce bağlı kayıtlar, en sonda profil.
# - writing_submissions silinince hata kayıtları (writing_errors) da silinir (ON DELETE CASCADE).
# - assessment_sessions silinince cevaplar ve test sonuçları da silinir (ON DELETE CASCADE).
# Giriş hesabı (Supabase Auth) bu işlemle silinmez; bunun için servis anahtarı gerekir.
USER_DATA_TABLES = [
    "practice_responses",
    "vocabulary_reviews",
    "user_vocabulary",
    "writing_submissions",
    "assessment_sessions",
    "user_skill_levels",
    "user_topic_mastery",
    "user_profiles",
]


@router.delete("/me/data", status_code=204)
def delete_my_data(
    confirm: bool = Query(False),
    user_id=Depends(get_current_user_id),
    db=Depends(get_db),
):
    # "Verilerimi sil" (README 10.1, 10.2): kullanıcının bütün öğrenme verisini kalıcı olarak siler.
    # Yanlışlıkla çağrılmasın diye ?confirm=true zorunludur. Sadece giriş yapan kullanıcının
    # kayıtları silinir (user_id her sorguda bağlanır). Geri alınamaz; hesabın kendisi kalır.
    if not confirm:
        raise HTTPException(status_code=422, detail="Silme işlemi için confirm=true gerekli")

    for table in USER_DATA_TABLES:
        db.execute(f"delete from {table} where user_id = %s", (user_id,))
    return Response(status_code=204)
