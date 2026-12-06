from fastapi.testclient import TestClient

from app.auth import get_current_user_id
from app.db import get_db
from app.main import app

USER_ID = "11111111-2222-3333-4444-555555555555"


class FakeCursor:
    def __init__(self, row):
        self._row = row

    def fetchone(self):
        return self._row


class FakeDatabase:
    def __init__(self):
        self.completed = False
        self.write = None

    def execute(self, query, params=None):
        if query.startswith("select user_id"):
            return FakeCursor({
                "user_id": USER_ID,
                "learning_goals": ["daily", "business"],
                "daily_minutes": 30,
                "preferred_language": "tr",
                "self_assessed_level": "B1",
                "onboarding_completed": True,
                "created_at": "2026-12-07T10:00:00+00:00",
                "updated_at": "2026-12-07T10:00:00+00:00",
            })
        if query.startswith("select exists"):
            return FakeCursor({"completed": self.completed})
        self.write = (query, params)
        return FakeCursor(None)


def make_client(database):
    app.dependency_overrides[get_current_user_id] = lambda: USER_ID
    app.dependency_overrides[get_db] = lambda: database
    return TestClient(app)


def teardown_function():
    app.dependency_overrides.clear()


def test_get_me_returns_authenticated_user_profile_and_assessment_status():
    database = FakeDatabase()
    database.completed = True

    response = make_client(database).get("/profiles/me")

    assert response.status_code == 200
    assert response.json()["user_id"] == USER_ID
    assert response.json()["assessment_completed"] is True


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
    assert database.write[1] == (USER_ID, ["daily", "academic"], 45, "en", None)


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
