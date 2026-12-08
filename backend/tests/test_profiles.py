
import pytest
from fastapi.testclient import TestClient

from app.auth import get_current_user_id
from app.db import get_db
from app.main import app

USER_ID = "11111111-2222-3333-4444-555555555555"


class FakeCursor:
    def __init__(self, row=None, rows=None):
        self._row = row
        self._rows = rows or []

    def fetchone(self):
        return self._row

    def fetchall(self):
        return self._rows


class FakeDatabase:
    def __init__(self):
        self.completed = False
        self.write = None
        self.profile = {
            "user_id": USER_ID,
            "learning_goals": ["daily", "business"],
            "daily_minutes": 30,
            "preferred_language": "tr",
            "self_assessed_level": "B1",
            "onboarding_completed": True,
            "allow_ai_writing_evaluation": None,
            "created_at": "2026-12-07T10:00:00+00:00",
            "updated_at": "2026-12-07T10:00:00+00:00",
        }
        self.profiles = {USER_ID: self.profile}
        self.skill_levels = [
            {
                "skill": "grammar",
                "current_level": "A2",
                "source": "assessment",
                "updated_at": "2026-12-07T10:00:00+00:00",
            },
            {
                "skill": "vocabulary",
                "current_level": "B1",
                "source": "assessment",
                "updated_at": "2026-12-07T10:00:00+00:00",
            },
            {
                "skill": "reading",
                "current_level": "A2",
                "source": "assessment",
                "updated_at": "2026-12-07T10:00:00+00:00",
            },
        ]

    def execute(self, query, params=None):
        params = params or ()
        if query.startswith("select user_id"):
            profile = self.profiles.get(params[0])
            include_consent = "allow_ai_writing_evaluation" in query
            return FakeCursor(
                row={
                    key: value
                    for key, value in profile.items()
                    if include_consent or key != "allow_ai_writing_evaluation"
                }
                if profile is not None
                else None
            )

        if query.startswith("update user_profiles set allow_ai_writing_evaluation"):
            self.write = (query, params)
            allowed, user_id = params
            profile = self.profiles.get(user_id)
            if profile is None:
                return FakeCursor()
            profile["allow_ai_writing_evaluation"] = allowed
            return FakeCursor(row={"allow_ai_writing_evaluation": allowed})

        if query.startswith("select exists"):
            return FakeCursor(row={"completed": self.completed})

        if query.startswith("select skill, current_level"):
            return FakeCursor(rows=self.skill_levels)

        if query.startswith("insert into user_profiles"):
            self.write = (query, params)
            (
                user_id,
                learning_goals,
                daily_minutes,
                preferred_language,
                self_assessed_level,
            ) = params
            profile = self.profiles.setdefault(
                user_id,
                {"created_at": "2026-12-08T10:00:00+00:00"},
            )
            profile.update(
                user_id=user_id,
                learning_goals=learning_goals,
                daily_minutes=daily_minutes,
                preferred_language=preferred_language,
                self_assessed_level=self_assessed_level,
                onboarding_completed=True,
                updated_at="2026-12-08T10:00:00+00:00",
            )
            self.profiles[user_id] = profile
            return FakeCursor()

        self.write = (query, params)
        return FakeCursor()


def make_client(database, *, user_id=USER_ID):
    app.dependency_overrides[get_current_user_id] = lambda: user_id
    app.dependency_overrides[get_db] = lambda: database
    return TestClient(app)


def teardown_function():
    app.dependency_overrides.clear()


@pytest.fixture(autouse=True)
def disable_ai_consent_feature_by_default(monkeypatch):
    monkeypatch.setenv("AI_WRITING_CONSENT_ENABLED", "false")


def test_get_me_returns_authenticated_user_profile_and_assessment_status():
    database = FakeDatabase()
    database.completed = True

    response = make_client(database).get("/profiles/me")

    assert response.status_code == 200
    assert response.json()["user_id"] == USER_ID
    assert response.json()["assessment_completed"] is True
    assert len(response.json()["skill_levels"]) == 3
    assert response.json()["skill_levels"][0]["skill"] == "grammar"


def test_profile_lookup_does_not_return_another_users_profile():
    response = make_client(
        FakeDatabase(), user_id="aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee"
    ).get("/profiles/me")

    assert response.status_code == 404


def test_put_me_validates_and_upserts_onboarding_data():
    database = FakeDatabase()
    body = {
        "learning_goals": ["daily", "academic"],
        "daily_minutes": 45,
        "preferred_language": "en",
        "self_assessed_level": None,
    }

    response = make_client(database).put("/profiles/me", json=body)

    assert response.status_code == 200
    assert response.json()["onboarding_completed"] is True
    assert "on conflict (user_id) do update" in database.write[0]
    assert database.write[1] == (
        USER_ID,
        ["daily", "academic"],
        45,
        "en",
        None,
    )


def test_ai_preference_is_unavailable_without_schema_and_feature_flag(monkeypatch):
    monkeypatch.setenv("AI_WRITING_CONSENT_ENABLED", "false")
    database = FakeDatabase()
    client = make_client(database)
    response = client.get("/profiles/me")
    update = client.put(
        "/profiles/me/ai-writing-consent",
        json={"allow_ai_writing_evaluation": True},
    )

    assert response.status_code == 200
    assert response.json()["ai_writing_consent_available"] is False
    assert response.json()["allow_ai_writing_evaluation"] is None
    assert update.status_code == 503
    assert database.write is None


def test_ai_preference_can_be_granted_and_revoked_persistently(monkeypatch):
    monkeypatch.setenv("AI_WRITING_CONSENT_ENABLED", "true")
    client = make_client(FakeDatabase())

    granted = client.put(
        "/profiles/me/ai-writing-consent",
        json={"allow_ai_writing_evaluation": True},
    )
    reloaded = client.get("/profiles/me")
    revoked = client.put(
        "/profiles/me/ai-writing-consent",
        json={"allow_ai_writing_evaluation": False},
    )
    reloaded_after_revoke = client.get("/profiles/me")

    assert granted.status_code == 200
    assert granted.json()["allow_ai_writing_evaluation"] is True
    assert reloaded.json()["allow_ai_writing_evaluation"] is True
    assert revoked.status_code == 200
    assert reloaded_after_revoke.json()["allow_ai_writing_evaluation"] is False
    assert reloaded_after_revoke.json()["ai_writing_consent_available"] is True


def test_updated_profile_preferences_are_persisted_after_reload():
    client = make_client(FakeDatabase())
    body = {
        "learning_goals": ["academic", "general"],
        "daily_minutes": 45,
        "preferred_language": "en",
        "self_assessed_level": "C1",
    }

    updated = client.put("/profiles/me", json=body)
    reloaded = client.get("/profiles/me")

    assert updated.status_code == reloaded.status_code == 200
    for key, value in body.items():
        assert reloaded.json()[key] == value
    assert reloaded.json()["allow_ai_writing_evaluation"] is None
    assert reloaded.json()["ai_writing_consent_available"] is False


def test_put_me_rejects_unknown_learning_goals():
    response = make_client(FakeDatabase()).put(
        "/profiles/me",
        json={
            "learning_goals": ["travel"],
            "daily_minutes": 15,
            "preferred_language": "tr",
            "self_assessed_level": None,
        },
    )

    assert response.status_code == 422
