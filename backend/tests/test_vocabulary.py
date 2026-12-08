from datetime import datetime, timedelta, timezone

import pytest
from fastapi.testclient import TestClient

from app.auth import get_current_user_id
from app.db import get_db
from app.main import app

USER_ID = "11111111-2222-3333-4444-555555555555"
OTHER_USER_ID = "aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee"
NOW = datetime(2026, 12, 8, 9, 0, tzinfo=timezone.utc)

WORDS = [
    {
        "id": 1,
        "word": "arrive",
        "cefr_level": "A1",
        "meaning": "varmak",
        "part_of_speech": "verb",
        "phonetic": "/əˈraɪv/",
        "example_sentence": "We arrive at school at eight.",
        "example_translation": None,
    },
    {
        "id": 2,
        "word": "borrow",
        "cefr_level": "A1",
        "meaning": "ödünç almak",
        "part_of_speech": "verb",
        "phonetic": None,
        "example_sentence": "Can I borrow your pencil?",
        "example_translation": None,
    },
]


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
        self.words = [dict(word) for word in WORDS]
        self.user_words = {}
        self.reviews = []
        self.review_history = []
        self.queries = []

    def execute(self, query, params=None):
        normalized = " ".join(query.lower().split())
        self.queries.append(normalized)
        params = params or ()
        if normalized.startswith("select id from vocabulary_items"):
            word = next((item for item in self.words if item["id"] == params[0]), None)
            return FakeCursor(row={"id": params[0]} if word else None)
        if normalized.startswith(
            "insert into user_vocabulary (user_id, item_id) values"
        ):
            user_id, item_id = params
            self.user_words.setdefault((user_id, item_id), _new_word_state())
            return FakeCursor()
        if normalized.startswith("delete from user_vocabulary"):
            self.user_words.pop((params[0], params[1]), None)
            return FakeCursor()
        if "from vocabulary_items vw" in normalized:
            user_id = params[0]
            filtered_words = list(self.words)
            if "vw.level = %s" in normalized:
                filtered_words = [
                    word for word in filtered_words if word["cefr_level"] == params[1]
                ]
            rows = []
            for word in filtered_words:
                state = self.user_words.get((user_id, word["id"]))
                if "where uv.user_id = %s" in normalized and state is None:
                    continue
                if "uv.status = %s" in normalized:
                    requested_status = params[-1]
                    if state is None or state["status"] != requested_status:
                        continue
                if "uv.next_review_at <= now()" in normalized:
                    if state is None or state["next_review_at"] > NOW:
                        continue
                rows.append({
                    **word,
                    "saved_status": state["status"] if state else None,
                    "due_at": state["next_review_at"] if state else None,
                    "added_at": state["created_at"] if state else None,
                })
            rows.sort(key=lambda row: (row["cefr_level"], row["word"]))
            if "limit 10" in normalized:
                rows = rows[:10]
            return FakeCursor(rows=rows)
        if normalized.startswith("select step, status, next_review_at"):
            state = self.user_words.get((params[0], params[1]))
            if state is None or state["next_review_at"] > NOW:
                return FakeCursor()
            return FakeCursor(row={
                "step": state["step"],
                "status": state["status"],
                "next_review_at": state["next_review_at"],
                "correct_count": state["correct_count"],
                "wrong_count": state["wrong_count"],
            })
        if normalized.startswith("update user_vocabulary set"):
            step, status, delay, correct_count, wrong_count, user_id, item_id = params
            amount, unit = delay.split()
            delta = timedelta(
                minutes=int(amount) if unit.startswith("minute") else 0,
                days=int(amount) if unit.startswith("day") else 0,
            )
            next_review_at = NOW + delta
            self.user_words[(user_id, item_id)].update(
                step=step,
                status=status,
                next_review_at=next_review_at,
                correct_count=correct_count,
                wrong_count=wrong_count,
            )
            return FakeCursor(row={"next_review_at": next_review_at})
        if normalized.startswith("insert into vocabulary_reviews"):
            user_id, item_id, result, step_before, step_after, response_time_ms = params
            self.reviews.append(params)
            self.review_history.append({
                "id": len(self.review_history) + 1,
                "user_id": user_id,
                "item_id": item_id,
                "word": next(word["word"] for word in self.words if word["id"] == item_id),
                "result": result,
                "step_before": step_before,
                "step_after": step_after,
                "response_time_ms": response_time_ms,
                "reviewed_at": NOW,
            })
            return FakeCursor()
        if normalized.startswith("select vr.id, vr.item_id"):
            user_id = params[0]
            item_id = params[1] if "vr.item_id = %s" in normalized else None
            limit = params[-1]
            rows = [
                {key: value for key, value in review.items() if key != "user_id"}
                for review in self.review_history
                if review["user_id"] == user_id
                and (item_id is None or review["item_id"] == item_id)
            ]
            return FakeCursor(rows=list(reversed(rows))[:limit])
        if normalized.startswith("select count(*)::int as total"):
            states = [
                state for (owner, _), state in self.user_words.items()
                if owner == params[0]
            ]
            return FakeCursor(row={
                "total": len(states),
                "new": sum(state["status"] == "new" for state in states),
                "learning": sum(state["status"] == "learning" for state in states),
                "strengthened": sum(
                    state["status"] == "strengthened" for state in states
                ),
                "review_needed": sum(
                    state["status"] == "review_needed" for state in states
                ),
                "due": sum(state["next_review_at"] <= NOW for state in states),
            })
        raise AssertionError(f"Unexpected query: {query}")


def _new_word_state(*, step=0, status="new", due_at=NOW):
    return {
        "step": step,
        "status": status,
        "next_review_at": due_at,
        "last_reviewed_at": None,
        "correct_count": 0,
        "wrong_count": 0,
        "created_at": NOW,
    }


def make_client(database, *, user_id=USER_ID):
    app.dependency_overrides[get_current_user_id] = lambda: user_id
    app.dependency_overrides[get_db] = lambda: database
    return TestClient(app)


def teardown_function():
    app.dependency_overrides.clear()


def test_pool_maps_only_legacy_vocabulary_item_fields():
    database = FakeDatabase()
    database.user_words[(USER_ID, 1)] = _new_word_state(status="new")

    response = make_client(database).get("/vocabulary/words?level=A1")

    assert response.status_code == 200
    assert [word["word"] for word in response.json()] == ["arrive", "borrow"]
    assert response.json()[0]["meaning"] == "varmak"
    assert response.json()[0]["saved_status"] == "new"
    assert response.json()[1]["saved_status"] is None
    assert response.json()[1]["phonetic"] is None
    assert response.json()[1]["example_translation"] is None


def test_personal_list_preserves_each_legacy_status():
    database = FakeDatabase()
    for status in ("new", "learning", "strengthened", "review_needed"):
        database.user_words[(USER_ID, len(database.user_words) + 1)] = (
            _new_word_state(status=status)
        )

    for status in ("new", "learning", "strengthened", "review_needed"):
        response = make_client(database).get(f"/vocabulary/mine?status={status}")
        assert response.status_code == 200
        assert all(word["saved_status"] == status for word in response.json())


def test_study_session_only_returns_the_authenticated_users_due_words():
    database = FakeDatabase()
    database.user_words[(USER_ID, 1)] = _new_word_state()
    database.user_words[(OTHER_USER_ID, 2)] = _new_word_state()

    session = make_client(database).get("/vocabulary/study-session")

    assert session.status_code == 200
    assert [word["id"] for word in session.json()["cards"]] == [1]
    assert (USER_ID, 2) not in database.user_words


def test_easy_review_advances_legacy_step_and_records_legacy_review_shape():
    database = FakeDatabase()
    database.user_words[(USER_ID, 1)] = _new_word_state()

    response = make_client(database).post(
        "/vocabulary/words/1/review",
        json={"rating": "easy", "response_time_ms": 850},
    )

    assert response.status_code == 200
    assert response.json()["status"] == "strengthened"
    assert response.json()["step"] == 1
    assert database.user_words[(USER_ID, 1)]["next_review_at"] == NOW + timedelta(days=1)
    assert database.reviews == [(USER_ID, 1, "easy", 0, 1, 850)]


def test_hard_keeps_step_and_uses_selected_one_day_interval():
    database = FakeDatabase()
    database.user_words[(USER_ID, 1)] = _new_word_state(step=3, status="learning")

    response = make_client(database).post(
        "/vocabulary/words/1/review",
        json={"rating": "hard"},
    )

    assert response.status_code == 200
    assert response.json()["status"] == "learning"
    assert response.json()["step"] == 3
    assert response.json()["next_review_at"] == (NOW + timedelta(days=1)).isoformat()
    assert database.reviews[0][3:5] == (3, 3)


def test_forgot_resets_step_and_sets_review_needed():
    database = FakeDatabase()
    database.user_words[(USER_ID, 1)] = _new_word_state(step=2, status="strengthened")

    response = make_client(database).post(
        "/vocabulary/words/1/review",
        json={"rating": "forgot"},
    )

    assert response.status_code == 200
    assert response.json()["status"] == "review_needed"
    assert response.json()["step"] == 0
    assert response.json()["next_review_at"] == (
        NOW + timedelta(minutes=10)
    ).isoformat()
    assert database.user_words[(USER_ID, 1)]["wrong_count"] == 1


@pytest.mark.parametrize(
    ("step", "days"),
    [(0, 1), (1, 3), (2, 7), (3, 14), (4, 30), (8, 30)],
)
def test_easy_uses_the_selected_fixed_step_schedule(step, days):
    database = FakeDatabase()
    database.user_words[(USER_ID, 1)] = _new_word_state(step=step)

    response = make_client(database).post(
        "/vocabulary/words/1/review",
        json={"rating": "easy"},
    )

    assert response.status_code == 200
    assert response.json()["step"] == step + 1
    assert response.json()["next_review_at"] == (NOW + timedelta(days=days)).isoformat()


def test_review_cannot_access_another_users_word_and_rejects_unknown_rating():
    database = FakeDatabase()
    database.user_words[(OTHER_USER_ID, 1)] = _new_word_state()
    client = make_client(database)

    assert client.post("/vocabulary/words/1/review", json={"rating": "easy"}).status_code == 404
    assert client.post("/vocabulary/words/1/review", json={"rating": "maybe"}).status_code == 422


def test_review_history_reads_only_the_authenticated_users_legacy_records():
    database = FakeDatabase()
    database.review_history = [
        {
            "id": 1,
            "user_id": USER_ID,
            "item_id": 1,
            "word": "arrive",
            "result": "easy",
            "step_before": 0,
            "step_after": 1,
            "response_time_ms": 850,
            "reviewed_at": NOW,
        },
        {
            "id": 2,
            "user_id": OTHER_USER_ID,
            "item_id": 1,
            "word": "arrive",
            "result": "forgot",
            "step_before": 1,
            "step_after": 0,
            "response_time_ms": None,
            "reviewed_at": NOW,
        },
    ]

    response = make_client(database).get("/vocabulary/reviews?item_id=1")

    assert response.status_code == 200
    assert [item["id"] for item in response.json()] == [1]
    assert response.json()[0]["result"] == "easy"
    assert "next_review_at" not in response.json()[0]
    query = database.queries[-1]
    assert "vr.item_id" in query
    assert "vr.user_id = %s" in query
    assert "word_id" not in query


def test_stats_report_legacy_statuses_without_mastered_aliases():
    database = FakeDatabase()
    database.user_words[(USER_ID, 1)] = _new_word_state(status="new")

    response = make_client(database).get("/vocabulary/stats")

    assert response.status_code == 200
    assert response.json()["new"] == 1
    assert response.json()["strengthened"] == 0
    assert "mastered" not in response.json()
