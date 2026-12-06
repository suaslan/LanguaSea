"""Authenticated profile and onboarding endpoints."""

from typing import Literal

from fastapi import APIRouter, Depends, HTTPException
from pydantic import BaseModel, ConfigDict, Field

from app.auth import get_current_user_id
from app.db import get_db

router = APIRouter(prefix="/profiles", tags=["Kullanıcı profili"])

LearningGoal = Literal["daily", "business", "academic", "general"]
Level = Literal["A1", "A2", "B1", "B2", "C1", "C2"]


class OnboardingUpdate(BaseModel):
    model_config = ConfigDict(extra="forbid")

    learning_goals: list[LearningGoal] = Field(min_length=1)
    daily_minutes: int = Field(ge=5, le=240)
    preferred_language: Literal["tr", "en"]
    self_assessed_level: Level | None = None


def _profile_response(db, user_id: str):
    profile = db.execute(
        "select user_id, learning_goals, daily_minutes, preferred_language, "
        "self_assessed_level, onboarding_completed, created_at, updated_at "
        "from user_profiles where user_id = %s",
        (user_id,),
    ).fetchone()
    if profile is None:
        raise HTTPException(status_code=404, detail="Kullanıcı profili bulunamadı")

    assessment = db.execute(
        "select exists (select 1 from assessment_sessions "
        "where user_id = %s and status = 'completed') as completed",
        (user_id,),
    ).fetchone()
    return {**profile, "assessment_completed": assessment["completed"]}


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
