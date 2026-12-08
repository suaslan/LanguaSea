from fastapi.testclient import TestClient

from app.auth import get_current_user_id
from app.db import get_db
from app.main import app

USER_ID = "11111111-2222-3333-4444-555555555555"


class FakeCursor:
    def __init__(self, *, row=None, rows=None):
        self.row = row
        self.rows = rows or []

    def fetchone(self):
        return self.row

    def fetchall(self):
        return self.rows


class FakeDatabase:
    def __init__(self, *, onboarding_completed=True, assessment_completed=False):
        self.onboarding_completed = onboarding_completed
        self.assessment_completed = assessment_completed
        self.session = {
            "id": 42,
            "status": "completed" if assessment_completed else "in_progress",
            "started_at": "2026-12-07T10:00:00+00:00",
            "finished_at": "2026-12-07T10:10:00+00:00" if assessment_completed else None,
        }
        self.session_created = False
        self.skill_assessments = []
        self.user_skill_levels = []
        self.questions = [
            {"skill": skill, "level": "A1", "is_correct": True}
            for skill in ("grammar", "vocabulary", "reading")
        ]

    def execute(self, query, params=None):
        if query.startswith("select onboarding_completed"):
            if not self.onboarding_completed:
                return FakeCursor(row=None)
            return FakeCursor(row={"onboarding_completed": True})

        if query.startswith("select exists"):
            return FakeCursor(row={"completed": self.assessment_completed})

        if query.startswith("insert into assessment_sessions"):
            self.session_created = True
            return FakeCursor(row={
                "id": self.session["id"],
                "status": "in_progress",
                "started_at": self.session["started_at"],
            })

        if query.startswith("select id, status, started_at, finished_at"):
            return FakeCursor(row=self.session)

        if query.startswith("select q.skill"):
            return FakeCursor(rows=self.questions)

        if query.startswith("select skill, estimated_level"):
            return FakeCursor(rows=[
                {
                    "skill": row[1],
                    "estimated_level": row[2],
                    "correct_count": row[3],
                    "total_count": row[4],
                }
                for row in self.skill_assessments
            ])

        if query.startswith("insert into skill_assessments"):
            self.skill_assessments.append(params)
            return FakeCursor()

        if query.startswith("insert into user_skill_levels"):
            self.user_skill_levels.append(params)
            return FakeCursor()
        if query.startswith("select skill, current_level"):
            return FakeCursor(rows=[
        {
            "skill": row[1],
            "current_level": row[2],
            "source": "assessment",
            "updated_at": "2026-12-07T10:00:00+00:00",
        }
        for row in self.user_skill_levels
    ])


        if query.startswith("update assessment_sessions"):
            self.session.update({
                "status": "completed",
                "finished_at": "2026-12-07T10:10:00+00:00",
            })
            self.assessment_completed = True
            return FakeCursor()

        if query.startswith("select user_id"):
            return FakeCursor(row={
                "user_id": USER_ID,
                "learning_goals": ["general"],
                "daily_minutes": 15,
                "preferred_language": "en",
                "self_assessed_level": None,
                "onboarding_completed": self.onboarding_completed,
                "created_at": "2026-12-07T10:00:00+00:00",
                "updated_at": "2026-12-07T10:00:00+00:00",
            })

        raise AssertionError(f"Unexpected query: {query}")


def make_client(database):
    app.dependency_overrides[get_current_user_id] = lambda: USER_ID
    app.dependency_overrides[get_db] = lambda: database
    return TestClient(app)


def teardown_function():
    app.dependency_overrides.clear()


def test_start_requires_onboarding_to_be_completed():
    database = FakeDatabase(onboarding_completed=False)

    response = make_client(database).post("/assessments")

    assert response.status_code == 409
    assert database.session_created is False


def test_completed_assessment_cannot_be_started_again():
    database = FakeDatabase(assessment_completed=True)

    response = make_client(database).post("/assessments")

    assert response.status_code == 409
    assert database.session_created is False


def test_onboarded_user_can_start_the_assessment_once():
    database = FakeDatabase()

    response = make_client(database).post("/assessments")

    assert response.status_code == 201
    assert response.json()["session_id"] == 42
    assert response.json()["status"] == "in_progress"
    assert database.session_created is True


def test_finishing_persists_results_and_profile_reports_completion():
    database = FakeDatabase()
    client = make_client(database)

    response = client.post("/assessments/42/finish")

    assert response.status_code == 200
    assert response.json()["status"] == "completed"
    assert database.session["status"] == "completed"
    assert len(database.skill_assessments) == 3
    assert len(database.user_skill_levels) == 3
    assert {row[1] for row in database.skill_assessments} == {
        "grammar",
        "vocabulary",
        "reading",
    }

    profile = client.get("/profiles/me")
    assert profile.status_code == 200
    assert profile.json()["onboarding_completed"] is True
    assert profile.json()["assessment_completed"] is True

    result = client.get("/assessments/42/result")
    assert result.status_code == 200
    assert len(result.json()["results"]) == 3
