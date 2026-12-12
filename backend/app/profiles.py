from typing import Literal

from fastapi import APIRouter, Depends, HTTPException, Query, Response
from pydantic import BaseModel, Field

from app.auth import get_current_user_id
from app.db import get_db

router = APIRouter(prefix="/profile", tags=["Profil"])

LearningGoal = Literal["daily", "business", "academic", "general"]
Level = Literal["A1", "A2", "B1", "B2", "C1", "C2"]


class ProfileRequest(BaseModel):
    learning_goals: list[LearningGoal] = Field(min_length=1)
    daily_minutes: int = Field(ge=5, le=240)
    preferred_language: Literal["tr", "en"] = "tr"
    self_assessed_level: Level | None = None


class AiConsentRequest(BaseModel):
    allow_ai_writing_evaluation: bool


PROFILE_COLUMNS = (
    "learning_goals, daily_minutes, preferred_language, self_assessed_level, "
    "allow_ai_writing_evaluation, created_at, updated_at"
)


@router.get("/me")
def get_my_profile(user_id=Depends(get_current_user_id), db=Depends(get_db)):
    profile = db.execute(
        f"select {PROFILE_COLUMNS} from user_profiles where user_id = %s",
        (user_id,),
    ).fetchone()
    if profile is None:
        raise HTTPException(status_code=404, detail="Profil henüz oluşturulmadı")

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
    if not confirm:
        raise HTTPException(status_code=422, detail="Silme işlemi için confirm=true gerekli")

    for table in USER_DATA_TABLES:
        db.execute(f"delete from {table} where user_id = %s", (user_id,))
    return Response(status_code=204)
