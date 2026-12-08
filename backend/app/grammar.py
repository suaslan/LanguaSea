"""Read-only lookups for the existing grammar explanation catalog."""

from typing import Literal

from fastapi import APIRouter, Depends, HTTPException, Query

from app.auth import get_current_user_id
from app.db import get_db

router = APIRouter(prefix="/grammar", tags=["Grammar"])
Level = Literal["A1", "A2", "B1", "B2", "C1", "C2"]


@router.get("/explanations")
def get_explanation(
    topic: str = Query(min_length=1, max_length=200),
    level: Level = Query(),
    _user_id=Depends(get_current_user_id),
    db=Depends(get_db),
):
    explanation = db.execute(
        "select topic, level, title, rule, examples, common_mistake "
        "from grammar_explanations where topic = %s and level = %s",
        (topic, level),
    ).fetchone()
    if explanation is None:
        raise HTTPException(status_code=404, detail="Grammar explanation not found")
    return {**explanation, "content_language": None}
