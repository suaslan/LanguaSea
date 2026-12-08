from fastapi.testclient import TestClient

from app.auth import get_current_user_id
from app.db import get_db
from app.main import app

USER_ID = "11111111-2222-3333-4444-555555555555"


class FakeCursor:
    def __init__(self, row=None, rows=None):
        self.row = row
        self.rows = rows or []

    def fetchone(self):
        return self.row

    def fetchall(self):
        return self.rows


class FakeDatabase:
    def __init__(self):
        self.queries = []

    def execute(self, query, params=None):
        self.queries.append((" ".join(query.lower().split()), params))
        normalized = query.lower()
        if normalized.startswith("with own_submissions"):
            return FakeCursor(row={
                "total_submissions": 3,
                "submissions_last_7_days": 2,
                "legacy_submissions": 2,
            })
        if normalized.startswith("select count(wf.submission_id)"):
            return FakeCursor(row={
                "evaluations_last_30_days": 1,
                "grammar_average": 80.0,
                "vocabulary_average": 75.0,
                "spelling_punctuation_average": None,
                "sentence_structure_average": None,
                "coherence_average": 85.0,
                "task_completion_average": 90.0,
                "corrections_last_30_days": 4,
            })
        if "from generate_series" in normalized:
            return FakeCursor(rows=[])
        if normalized.startswith("select * from ("):
            return FakeCursor(rows=[])
        if "from user_vocabulary" in normalized:
            return FakeCursor(row={
                "total": 2, "new": 0, "learning": 1,
                "strengthened": 1, "review_needed": 0, "due": 1,
            })
        if "from vocabulary_reviews" in normalized:
            return FakeCursor(row={
                "reviews_last_7_days": 4, "recall_rate_last_7_days": 75.0,
            })
        if "from user_topic_mastery" in normalized:
            return FakeCursor(rows=[{
                "skill": "grammar",
                "topic": "Past simple",
                "mastery": 0.6,
                "observations": 3,
                "updated_at": "2026-12-07T10:00:00+00:00",
            }])
        return FakeCursor()


def make_client(database):
    app.dependency_overrides[get_current_user_id] = lambda: USER_ID
    app.dependency_overrides[get_db] = lambda: database
    return TestClient(app)


def teardown_function():
    app.dependency_overrides.clear()


def test_progress_returns_persisted_writing_and_vocabulary_aggregates():
    database = FakeDatabase()
    response = make_client(database).get("/progress/me")

    assert response.status_code == 200
    payload = response.json()
    assert payload["writing"]["total_submissions"] == 3
    assert payload["writing"]["grammar_average"] == 80
    assert payload["writing"]["corrections_last_30_days"] == 4
    assert payload["vocabulary"]["strengthened"] == 1
    assert payload["vocabulary"]["recall_rate_last_7_days"] == 75
    assert payload["topic_masteries"][0]["topic"] == "Past simple"
    assert all(
        params == (USER_ID,) or params == (USER_ID, USER_ID)
        for _, params in database.queries
    )


def test_progress_endpoint_requires_authentication():
    app.dependency_overrides[get_db] = lambda: FakeDatabase()
    client = TestClient(app)

    assert client.get("/progress/me").status_code == 401
