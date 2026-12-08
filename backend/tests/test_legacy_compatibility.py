from datetime import datetime, timedelta, timezone

from fastapi.testclient import TestClient

from app.auth import get_current_user_id
from app.db import get_db
from app.main import app

USER_ID = "11111111-2222-3333-4444-555555555555"
OTHER_USER_ID = "aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee"
NOW = datetime(2026, 12, 8, 12, 0, tzinfo=timezone.utc)


class Cursor:
    def __init__(self, row=None, rows=None):
        self.row = row
        self.rows = rows or []

    def fetchone(self):
        return self.row

    def fetchall(self):
        return self.rows


class LegacySchemaDatabase:
    """A strict fake that exposes only the live legacy table shapes."""

    task = {
        "id": 5,
        "title": "A short note",
        "level": "A1",
        "instructions": "Write a short note.",
        "min_words": 5,
        "max_words": 40,
        "is_active": True,
        "created_at": NOW,
    }

    def __init__(self):
        self.queries = []
        self.review_state = {
            "user_id": USER_ID,
            "item_id": 7,
            "status": "new",
            "step": 0,
            "next_review_at": NOW - timedelta(minutes=1),
            "last_reviewed_at": None,
            "correct_count": 0,
            "wrong_count": 0,
            "added_by_user": False,
            "created_at": NOW,
        }
        self.reviews = [{
            "id": 1,
            "user_id": USER_ID,
            "item_id": 7,
            "result": "hard",
            "step_before": 0,
            "step_after": 0,
            "word": "arrive",
            "response_time_ms": 320,
            "reviewed_at": NOW,
        }]
        self.writes = []

    def execute(self, query, params=None):
        normalized = " ".join(query.lower().split())
        params = params or ()
        self.queries.append((normalized, params))

        if "allow_ai_writing_evaluation" in normalized:
            raise AssertionError("Profile query references an absent legacy column")
        if "vocabulary_words" in normalized:
            raise AssertionError("Legacy vocabulary must use vocabulary_items")
        if "uv.word_id" in normalized or "uv.due_at" in normalized:
            raise AssertionError("Legacy SRS query references absent user_vocabulary columns")
        if "from writing_submissions ws" in normalized and "ws.body as content" in normalized and (
            "ws.content" in normalized
            or "ws.status" in normalized
            or "ws.updated_at" in normalized
        ):
            raise AssertionError("Legacy submission query references absent columns")

        if normalized.startswith("select user_id, learning_goals"):
            return Cursor(row={
                "user_id": params[0],
                "learning_goals": ["general"],
                "daily_minutes": 15,
                "preferred_language": "tr",
                "self_assessed_level": None,
                "onboarding_completed": True,
                "created_at": NOW,
                "updated_at": NOW,
            })
        if normalized.startswith("select exists"):
            return Cursor(row={"completed": False})
        if normalized.startswith("select skill, current_level"):
            return Cursor(rows=[])
        if normalized.startswith("select id, title") and "from writing_tasks" in normalized:
            if "min_words as minimum_words" not in normalized:
                raise AssertionError("Task query must alias min_words")
            if "max_words as maximum_words" not in normalized:
                raise AssertionError("Task query must alias max_words")
            if "description" in normalized and "null::text as description" not in normalized:
                raise AssertionError("Unavailable task description must be nullable")
            return Cursor(rows=[{
                "id": 5,
                "title": "A short note",
                "description": None,
                "level": "A1",
                "topic": None,
                "instructions": "Write a short note.",
                "example_text": None,
                "minimum_words": 5,
                "maximum_words": 40,
                "estimated_minutes": None,
                "created_at": NOW,
                "is_free_write": False,
            }])
        if normalized.startswith("select * from ("):
            return Cursor(rows=[])
        if normalized.startswith("select 'new:'") and "writing_submissions_v2" in normalized:
            return Cursor(rows=[])
        if "from writing_submissions ws" in normalized:
            if "ws.body as content" not in normalized:
                raise AssertionError("Legacy submission body must be exposed as content")
            row = {
                "id": "legacy:12",
                "legacy_id": 12,
                "user_id": USER_ID,
                "task_id": 5,
                "content": "My original text",
                "word_count": 3,
                "status": None,
                "created_at": NOW,
                "updated_at": None,
                "task_title": "A short note",
                "task_description": None,
                "task_level": "A1",
                "task_topic": None,
                "task_instructions": "Write a short note.",
                "task_example_text": None,
                "task_minimum_words": 5,
                "task_maximum_words": 40,
                "task_estimated_minutes": None,
                "task_is_free_write": False,
                "feedback_overall_feedback": None,
                "legacy_feedback": {
                    "scale": 5,
                    "grammar_score": 4,
                    "overall_comment": "Legacy comment",
                },
                "legacy_errors": [{
                    "criterion": "grammar",
                    "topic": "Past simple",
                    "original": "I goed",
                    "correction": "I went",
                    "explanation": "Use the irregular past form.",
                    "alternative": None,
                    "grammar_explanation": None,
                }],
            }
            if "where ws.id = %s and ws.user_id = %s" in normalized:
                return Cursor(row=row if params == (12, USER_ID) else None)
            return Cursor(rows=[row])
        if normalized.startswith("with own_submissions"):
            return Cursor(row={
                "total_submissions": 2,
                "submissions_last_7_days": 1,
                "legacy_submissions": 1,
            })
        if normalized.startswith("select count(wf.submission_id)"):
            return Cursor(row={
                "evaluations_last_30_days": 0,
                "grammar_average": None,
                "vocabulary_average": None,
                "spelling_punctuation_average": None,
                "sentence_structure_average": None,
                "coherence_average": None,
                "task_completion_average": None,
                "corrections_last_30_days": 0,
            })
        if "from generate_series" in normalized:
            return Cursor(rows=[])
        if normalized.startswith("select skill, topic, mastery"):
            return Cursor(rows=[{
                "skill": "grammar",
                "topic": "Past simple",
                "mastery": 0.6,
                "observations": 3,
                "updated_at": NOW,
            }])
        if "from grammar_explanations" in normalized:
            if params[-2:] != ("Past simple", "A1"):
                return Cursor()
            return Cursor(row={
                "topic": "Past simple",
                "level": "A1",
                "title": "Past simple",
                "rule": "Use the past form for completed actions.",
                "examples": ["I walked home."],
                "common_mistake": "Using the present form for a completed action.",
            })
        if "from vocabulary_items" in normalized:
            if "vw.level as cefr_level" not in normalized:
                raise AssertionError("Vocabulary level must use vocabulary_items.level")
            status = "review_needed" if "uv.status = %s" in normalized else "new"
            return Cursor(rows=[{
                "id": 7,
                "word": "arrive",
                "meaning": "varmak",
                "part_of_speech": "verb",
                "example_sentence": "We arrive early.",
                "cefr_level": "A1",
                "phonetic": None,
                "example_translation": None,
                "saved_status": status,
                "next_review_at": NOW,
            }])
        if normalized.startswith("select vr.id, vr.item_id"):
            if "vr.user_id = %s" not in normalized or "vr.item_id" not in normalized:
                raise AssertionError("Review history must be scoped by owner and legacy item_id")
            return Cursor(rows=[{
                "id": item["id"],
                "item_id": item["item_id"],
                "word": item["word"],
                "result": item["result"],
                "step_before": item["step_before"],
                "step_after": item["step_after"],
                "response_time_ms": item["response_time_ms"],
                "reviewed_at": item["reviewed_at"],
            } for item in self.reviews if item["user_id"] == params[0]])
        if normalized.startswith("select step, status, next_review_at"):
            if params[0] != USER_ID or params[1] != 7:
                return Cursor()
            return Cursor(row={
                "step": self.review_state["step"],
                "status": self.review_state["status"],
                "next_review_at": self.review_state["next_review_at"],
                "correct_count": self.review_state["correct_count"],
                "wrong_count": self.review_state["wrong_count"],
            })
        if normalized.startswith("update user_vocabulary set"):
            if "next_review_at" not in normalized or "step = %s" not in normalized:
                raise AssertionError("Review must update legacy step and next_review_at")
            step, status, delay, correct_count, wrong_count, user_id, item_id = params
            amount, unit = delay.split()
            delta = timedelta(
                minutes=int(amount) if unit.startswith("minute") else 0,
                days=int(amount) if unit.startswith("day") else 0,
            )
            next_review_at = NOW + delta
            self.review_state.update(
                step=step,
                status=status,
                next_review_at=next_review_at,
                last_reviewed_at=NOW,
                correct_count=correct_count,
                wrong_count=wrong_count,
            )
            self.writes.append((normalized, params))
            return Cursor(row={"next_review_at": next_review_at})
        if normalized.startswith("insert into vocabulary_reviews"):
            if "item_id" not in normalized or "result" not in normalized:
                raise AssertionError("Review history must use legacy columns")
            if "next_review_at" in normalized:
                raise AssertionError("Historical review schema has no next_review_at")
            user_id, item_id, result, step_before, step_after, response_time_ms = params
            self.reviews.append({
                "id": len(self.reviews) + 1,
                "user_id": user_id,
                "item_id": item_id,
                "result": result,
                "step_before": step_before,
                "step_after": step_after,
                "response_time_ms": response_time_ms,
                "reviewed_at": NOW,
                "word": "arrive",
            })
            self.writes.append((normalized, params))
            return Cursor()
        if normalized.startswith("select count(*)::int as total"):
            return Cursor(row={
                "total": 0,
                "new": 0,
                "learning": 0,
                "strengthened": 0,
                "review_needed": 0,
                "due": 0,
            })
        if normalized.startswith("select count(*)::int as reviews_last_7_days"):
            return Cursor(row={
                "reviews_last_7_days": 0,
                "recall_rate_last_7_days": None,
            })
        raise AssertionError(f"Unexpected legacy-schema query: {normalized}")


def make_client(database, *, user_id=USER_ID):
    app.dependency_overrides[get_current_user_id] = lambda: user_id
    app.dependency_overrides[get_db] = lambda: database
    return TestClient(app)


def teardown_function():
    app.dependency_overrides.clear()


def test_profile_uses_only_existing_profile_columns(monkeypatch):
    monkeypatch.setenv("AI_WRITING_CONSENT_ENABLED", "false")
    database = LegacySchemaDatabase()

    response = make_client(database).get("/profiles/me")

    assert response.status_code == 200
    assert response.json()["allow_ai_writing_evaluation"] is None
    assert response.json()["ai_writing_consent_available"] is False
    assert all(
        "allow_ai_writing_evaluation" not in query
        for query, _ in database.queries
    )


def test_writing_task_list_maps_legacy_word_limits_and_optional_fields():
    response = make_client(LegacySchemaDatabase()).get("/writing/tasks?level=A1")

    assert response.status_code == 200
    assert response.json()[0]["minimum_words"] == 5
    assert response.json()[0]["maximum_words"] == 40
    assert response.json()[0]["description"] is None
    assert response.json()[0]["estimated_minutes"] is None


def test_legacy_submission_is_read_only_and_keeps_legacy_scores_separate():
    response = make_client(LegacySchemaDatabase()).get("/writing/submissions")

    assert response.status_code == 200
    submission = response.json()[0]
    assert submission["id"] == "legacy:12"
    assert submission["content"] == "My original text"
    assert submission["status"] is None
    assert submission["updated_at"] is None
    assert submission["feedback"] is None
    assert submission["legacy_feedback"]["scale"] == 5
    assert submission["legacy_errors"][0]["original"] == "I goed"
    assert submission["legacy_errors"][0]["correction"] == "I went"


def test_legacy_writing_submission_cannot_be_updated_or_re_evaluated():
    database = LegacySchemaDatabase()
    client = make_client(database)
    submission = client.get("/writing/submissions").json()[0]

    updated = client.put(
        f"/writing/submissions/{submission['id']}",
        json={"content": "Edited legacy text", "is_draft": True},
    )
    evaluated = client.post(
        f"/writing/submissions/{submission['id']}/evaluate",
    )

    assert updated.status_code == 409
    assert evaluated.status_code == 409
    assert database.writes == []


def test_vocabulary_pool_returns_only_values_present_in_legacy_items():
    response = make_client(LegacySchemaDatabase()).get("/vocabulary/words?level=A1")

    assert response.status_code == 200
    word = response.json()[0]
    assert word["meaning"] == "varmak"
    assert word["example_sentence"] == "We arrive early."
    assert word["phonetic"] is None
    assert word["example_translation"] is None


def test_vocabulary_filters_preserve_legacy_status_names():
    database = LegacySchemaDatabase()
    database.review_state["status"] = "review_needed"
    response = make_client(database).get(
        "/vocabulary/mine?status=review_needed"
    )

    assert response.status_code == 200
    assert response.json()[0]["saved_status"] == "review_needed"


def test_vocabulary_review_history_loads_real_legacy_rows():
    response = make_client(LegacySchemaDatabase()).get("/vocabulary/reviews")

    assert response.status_code == 200
    assert response.json()[0]["item_id"] == 7
    assert response.json()[0]["result"] == "hard"
    assert "next_review_at" not in response.json()[0]


def test_easy_review_updates_legacy_step_and_does_not_invent_history_due_date():
    database = LegacySchemaDatabase()
    response = make_client(database).post(
        "/vocabulary/words/7/review",
        json={"rating": "easy"},
    )

    assert response.status_code == 200
    assert response.json()["status"] == "strengthened"
    assert response.json()["next_review_at"] == (NOW + timedelta(days=1)).isoformat()
    assert {
        key: database.reviews[0][key]
        for key in ("user_id", "item_id", "result", "step_before", "step_after")
    } == {
        "user_id": USER_ID,
        "item_id": 7,
        "result": "hard",
        "step_before": 0,
        "step_after": 0,
    }
    assert len(database.reviews) == 2


def test_topic_mastery_and_exact_grammar_lookup_are_user_scoped():
    database = LegacySchemaDatabase()
    client = make_client(database)

    mastery = client.get("/progress/me")
    grammar = client.get(
        "/grammar/explanations",
        params={"topic": "Past simple", "level": "A1"},
    )

    assert mastery.status_code == 200
    assert mastery.json()["topic_masteries"][0]["observations"] == 3
    assert grammar.status_code == 200
    assert grammar.json()["topic"] == "Past simple"
    assert grammar.json()["examples"] == ["I walked home."]
    assert any(params == (USER_ID,) for _, params in database.queries)
