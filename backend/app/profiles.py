
"""Authenticated profile and onboarding endpoints."""

from typing import Literal

from fastapi import APIRouter, Depends, HTTPException
from pydantic import BaseModel, ConfigDict, Field

from app.auth import get_current_user_id
from app.db import get_db
from app.privacy import ai_writing_consent_enabled

router = APIRouter(prefix="/profiles", tags=["Kullanıcı profili"])

LearningGoal = Literal["daily", "business", "academic", "general"]
Level = Literal["A1", "A2", "B1", "B2", "C1", "C2"]


class OnboardingUpdate(BaseModel):
    model_config = ConfigDict(extra="forbid")

    learning_goals: list[LearningGoal] = Field(min_length=1)
    daily_minutes: int = Field(ge=5, le=240)
    preferred_language: Literal["tr", "en"]
    self_assessed_level: Level | None = None


class AiWritingConsentUpdate(BaseModel):
    model_config = ConfigDict(extra="forbid")

    allow_ai_writing_evaluation: bool


def _profile_response(db, user_id: str):
    consent_enabled = ai_writing_consent_enabled()
    consent_column = ", allow_ai_writing_evaluation" if consent_enabled else ""
    profile = db.execute(
        "select user_id, learning_goals, daily_minutes, preferred_language, "
        "self_assessed_level, onboarding_completed, created_at, updated_at"
        f"{consent_column} from user_profiles where user_id = %s",
        (user_id,),
    ).fetchone()

    if profile is None:
        raise HTTPException(
            status_code=404,
            detail="Kullanıcı profili bulunamadı",
        )

    assessment = db.execute(
        "select exists (select 1 from assessment_sessions "
        "where user_id = %s and status = 'completed') as completed",
        (user_id,),
    ).fetchone()

    skill_levels = db.execute(
        "select skill, current_level, source, updated_at "
        "from user_skill_levels "
        "where user_id = %s "
        "order by skill",
        (user_id,),
    ).fetchall()

    response = {
        **profile,
        "assessment_completed": assessment["completed"],
        "skill_levels": skill_levels,
        "ai_writing_consent_available": consent_enabled,
    }
    if not consent_enabled:
        response["allow_ai_writing_evaluation"] = None
    return response


@router.get("/me")
def get_my_profile(user_id=Depends(get_current_user_id), db=Depends(get_db)):
    return _profile_response(db, user_id)


@router.put("/me")
def update_my_profile(
    body: OnboardingUpdate,
    user_id=Depends(get_current_user_id),
    db=Depends(get_db),
):
    db.execute(
        "insert into user_profiles "
        "(user_id, learning_goals, daily_minutes, preferred_language, "
        "self_assessed_level, onboarding_completed) "
        "values (%s, %s, %s, %s, %s, true) "
        "on conflict (user_id) do update set "
        "learning_goals = excluded.learning_goals, "
        "daily_minutes = excluded.daily_minutes, "
        "preferred_language = excluded.preferred_language, "
        "self_assessed_level = excluded.self_assessed_level, "
        "onboarding_completed = true, updated_at = now()",
        (
            user_id,
            body.learning_goals,
            body.daily_minutes,
            body.preferred_language,
            body.self_assessed_level,
        ),
    )

    return _profile_response(db, user_id)


@router.put("/me/ai-writing-consent")
def update_ai_writing_consent(
    body: AiWritingConsentUpdate,
    user_id=Depends(get_current_user_id),
    db=Depends(get_db),
):
    if not ai_writing_consent_enabled():
        raise HTTPException(
            status_code=503,
            detail="AI writing consent is unavailable until its migration is deployed",
        )

    result = db.execute(
        "update user_profiles set allow_ai_writing_evaluation = %s, "
        "updated_at = now() where user_id = %s "
        "returning allow_ai_writing_evaluation",
        (body.allow_ai_writing_evaluation, user_id),
    ).fetchone()
    if result is None:
        raise HTTPException(status_code=404, detail="Kullanıcı profili bulunamadı")
    return result
