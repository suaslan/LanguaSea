import json

import pytest
from fastapi.testclient import TestClient

from app.auth import get_current_user_id
from app.db import get_db
from app.main import app
from app.writing import get_writing_evaluation_service
from app.writing_evaluation import (
    EvaluationProviderError,
    EvaluationUnavailableError,
    WritingEvaluationService,
)

USER_ID = "11111111-2222-3333-4444-555555555555"
OTHER_USER_ID = "aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee"

TASKS = [
    {
        "id": 10,
        "title": "Introduce Yourself",
        "description": None,
        "level": "A1",
        "topic": None,
        "instructions": "Include your name and one hobby.",
        "example_text": None,
        "minimum_words": 8,
        "maximum_words": 40,
        "estimated_minutes": None,
        "is_free_write": False,
        "created_at": "2026-12-07T10:00:00+00:00",
    },
    {
        "id": 11,
        "title": "My Last Holiday",
        "description": None,
        "level": "A2",
        "topic": None,
        "instructions": "Say where you went and what you did.",
        "example_text": None,
        "minimum_words": 20,
        "maximum_words": 80,
        "estimated_minutes": None,
        "is_free_write": False,
        "created_at": "2026-12-07T10:00:00+00:00",
    },
]

FEEDBACK = {
    "overall_feedback": "Your ideas are easy to follow.",
    "grammar_score": 80,
    "vocabulary_score": 75,
    "spelling_punctuation_score": 78,
    "sentence_structure_score": 82,
    "coherence_score": 85,
    "task_completion_score": 90,
    "corrections": [
        {
            "original_text": "I goed to school.",
            "corrected_text": "I went to school.",
            "explanation": "The past tense of go is went.",
            "natural_alternative": "I attended school.",
            "rule_title": "Irregular past tense",
            "rule_explanation": "Use went for a completed action in the past.",
        }
    ],
    "improved_version": "I went to school.",
    "strengths": ["Clear sentence structure"],
    "improvement_areas": ["Past tense usage"],
}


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
        self.ai_consent = True
        self.tasks = [dict(task) for task in TASKS]
        for task_id, level in enumerate(("A1", "A2", "B1", "B2", "C1", "C2"), 20):
            self.tasks.append({
                **TASKS[0],
                "id": task_id,
                "title": f"Free Writing {level}",
                "level": level,
                "instructions": "Choose any subject and write in your own words.",
                "is_free_write": True,
                "maximum_words": 400,
            })
        self.submissions = {}
        self.feedback = {}
        self.next_submission_id = 1
        self.queries = []

    def execute(self, query, params=None):
        normalized = " ".join(query.lower().split())
        params = params or ()
        self.queries.append(normalized)

        if normalized.startswith(
            "select allow_ai_writing_evaluation from user_profiles"
        ):
            return FakeCursor(
                row={
                    "allow_ai_writing_evaluation": self.ai_consent,
                }
            )

        if normalized.startswith("select preferred_language from user_profiles"):
            return FakeCursor(row={"preferred_language": "tr"})

        if "from writing_tasks" in normalized:
            if "is_free_write = true" in normalized:
                free_task = next(
                    (item for item in self.tasks
                     if item["is_free_write"] and item["level"] == params[0]),
                    None,
                )
                return FakeCursor(row=free_task)
            if "where id = %s" in normalized:
                task = next((item for item in self.tasks if item["id"] == params[0]), None)
                return FakeCursor(row=task)
            if "level = %s" in normalized:
                return FakeCursor(rows=[
                    task for task in self.tasks
                    if task["level"] == params[0] and not task["is_free_write"]
                ])
            return FakeCursor(rows=[item for item in self.tasks if not item["is_free_write"]])

        if normalized.startswith("insert into writing_submissions_v2"):
            user_id, task_id, content, word_count, status = params
            submission_id = self.next_submission_id
            self.next_submission_id += 1
            self.submissions[submission_id] = {
                "id": submission_id,
                "user_id": user_id,
                "task_id": task_id,
                "content": content,
                "word_count": word_count,
                "status": status,
                "created_at": "2026-12-07T10:00:00+00:00",
                "updated_at": "2026-12-07T10:00:00+00:00",
            }
            return FakeCursor(row={"id": submission_id})

        if normalized.startswith("update writing_submissions_v2"):
            if "set content =" in normalized:
                content, word_count, status, submission_id, user_id = params
                submission = self.submissions.get(submission_id)
                if submission is not None and submission["user_id"] == user_id:
                    submission.update(content=content, word_count=word_count, status=status)
                    return FakeCursor(row={"id": submission_id})
                return FakeCursor()
            if "set status = 'evaluated'" in normalized:
                submission_id, user_id = params
                status = "evaluated"
            else:
                status, submission_id, user_id = params
            submission = self.submissions.get(submission_id)
            if submission is not None and submission["user_id"] == user_id:
                submission["status"] = status
                return FakeCursor(row={"id": submission_id})
            return FakeCursor()

        if normalized.startswith("insert into writing_feedback"):
            (submission_id, overall, grammar, vocabulary, spelling_punctuation,
             sentence_structure, coherence, completion, corrections, improved,
             strengths, areas) = params
            self.feedback[submission_id] = {
                "overall_feedback": overall,
                "grammar_score": grammar,
                "vocabulary_score": vocabulary,
                "spelling_punctuation_score": spelling_punctuation,
                "sentence_structure_score": sentence_structure,
                "coherence_score": coherence,
                "task_completion_score": completion,
                "corrections": json.loads(corrections),
                "improved_version": improved,
                "strengths": json.loads(strengths),
                "improvement_areas": json.loads(areas),
            }
            return FakeCursor()

        if normalized.startswith("select 'new:'") and "from writing_submissions_v2 ws" in normalized:
            if "where ws.id = %s and ws.user_id = %s" in normalized:
                submission = self.submissions.get(params[0])
                row = (
                    self._joined(submission)
                    if submission is not None and submission["user_id"] == params[1]
                    else None
                )
                return FakeCursor(row=row)
            rows = [
                self._joined(submission)
                for submission in self.submissions.values()
                if submission["user_id"] == params[0]
            ]
            return FakeCursor(rows=rows)

        if normalized.startswith("select 'legacy:'") and "from writing_submissions ws" in normalized:
            return FakeCursor(rows=[])

        if normalized.startswith("select topic from grammar_explanations"):
            return FakeCursor(rows=[])

        if normalized.startswith("select topic, level, title, rule, examples"):
            return FakeCursor(rows=[])

        raise AssertionError(f"Unexpected query: {query}")

    def _joined(self, submission):
        task = next(task for task in self.tasks if task["id"] == submission["task_id"])
        row = {
            "id": f"new:{submission['id']}",
            "storage_id": submission["id"],
            "user_id": submission["user_id"],
            "task_id": submission["task_id"],
            "content": submission["content"],
            "word_count": submission["word_count"],
            "status": submission["status"],
            "created_at": submission["created_at"],
            "updated_at": submission["updated_at"],
        }
        row.update({
            f"task_{key}": value
            for key, value in task.items()
            if key not in ("id", "created_at")
        })
        for key in (
            "overall_feedback", "grammar_score", "vocabulary_score",
            "spelling_punctuation_score", "sentence_structure_score",
            "coherence_score", "task_completion_score", "corrections",
            "improved_version", "strengths", "improvement_areas",
        ):
            row[f"feedback_{key}"] = None
        feedback = self.feedback.get(submission["id"])
        if feedback:
            row.update({f"feedback_{key}": value for key, value in feedback.items()})
        row["legacy_feedback"] = None
        row["legacy_errors"] = []
        return row


class FakeEvaluationService:
    def __init__(self, result=None, error=None):
        self.result = result or FEEDBACK
        self.error = error
        self.calls = []

    def evaluate(self, task, content, preferred_language):
        self.calls.append((task, content, preferred_language))
        if self.error:
            raise self.error
        return self.result


def make_client(database, evaluation_service=None):
    app.dependency_overrides[get_current_user_id] = lambda: USER_ID
    app.dependency_overrides[get_db] = lambda: database
    if evaluation_service is not None:
        app.dependency_overrides[get_writing_evaluation_service] = lambda: evaluation_service
    return TestClient(app)


def teardown_function():
    app.dependency_overrides.clear()


@pytest.fixture(autouse=True)
def enable_consent_feature_for_writing_tests(monkeypatch):
    monkeypatch.setenv("AI_WRITING_CONSENT_ENABLED", "true")


def test_tasks_can_be_filtered_by_cefr_level():
    response = make_client(FakeDatabase()).get("/writing/tasks?level=A1")

    assert response.status_code == 200
    assert [task["level"] for task in response.json()] == ["A1"]


def test_free_writing_task_is_returned_separately_from_prompt_tasks():
    client = make_client(FakeDatabase())

    free_task = client.get("/writing/tasks/free?level=A1")
    prompt_tasks = client.get("/writing/tasks?level=A1")

    assert free_task.status_code == 200
    assert free_task.json()["is_free_write"] is True
    assert free_task.json()["level"] == "A1"
    assert all(not task["is_free_write"] for task in prompt_tasks.json())
    assert free_task.json()["maximum_words"] == 400


def test_tasks_require_authentication_and_reject_unknown_levels():
    app.dependency_overrides[get_db] = lambda: FakeDatabase()
    client = TestClient(app)

    assert client.get("/writing/tasks").status_code == 401
    app.dependency_overrides[get_current_user_id] = lambda: USER_ID
    assert client.get("/writing/tasks?level=D1").status_code == 422


def test_task_detail_returns_task_or_not_found():
    client = make_client(FakeDatabase())

    assert client.get("/writing/tasks/10").json()["title"] == "Introduce Yourself"
    assert client.get("/writing/tasks/999").status_code == 404


def test_submission_validates_content_and_calculates_word_count():
    client = make_client(FakeDatabase())

    client_supplied_count = client.post(
        "/writing/submissions",
        json={
            "task_id": 10,
            "content": "I am Alex and I like reading books every day.",
            "word_count": 1,
        },
    )
    assert client_supplied_count.status_code == 422

    too_short = client.post(
        "/writing/submissions",
        json={"task_id": 10, "content": "Only three words"},
    )
    assert too_short.status_code == 422

    empty = client.post(
        "/writing/submissions",
        json={"task_id": 10, "content": ""},
    )
    assert empty.status_code == 422

    too_long = client.post(
        "/writing/submissions",
        json={"task_id": 10, "content": " ".join(["word"] * 41)},
    )
    assert too_long.status_code == 422

    response = client.post(
        "/writing/submissions",
        json={"task_id": 10, "content": "I am Alex and I like reading books every day."},
    )
    assert response.status_code == 201
    assert response.json()["word_count"] == 10
    assert response.json()["status"] == "submitted"


def test_drafts_can_be_saved_below_minimum_and_updated():
    client = make_client(FakeDatabase())
    created = client.post(
        "/writing/submissions",
        json={"task_id": 10, "content": "Three short words", "is_draft": True},
    )
    assert created.status_code == 201
    assert created.json()["status"] == "draft"

    updated = client.put(
        f"/writing/submissions/{created.json()['id']}",
        json={"content": "A longer draft for this writing activity.", "is_draft": True},
    )
    assert updated.status_code == 200
    assert updated.json()["status"] == "draft"
    assert updated.json()["word_count"] == 7


def test_users_cannot_read_or_update_another_users_submission():
    database = FakeDatabase()
    submission = make_client(database).post(
        "/writing/submissions",
        json={"task_id": 10, "content": "I am Alex and I like reading books every day."},
    ).json()
    storage_id = int(submission["id"].partition(":")[2])
    database.submissions[storage_id]["user_id"] = OTHER_USER_ID
    client = make_client(database)

    assert client.get(f"/writing/submissions/{submission['id']}").status_code == 404
    assert client.get("/writing/submissions").json() == []
    assert client.put(
        f"/writing/submissions/{submission['id']}",
        json={"content": "I am not the owner", "is_draft": True},
    ).status_code == 404


def test_users_cannot_evaluate_another_users_submission_or_unknown_ids():
    database = FakeDatabase()
    service = FakeEvaluationService()
    created = make_client(database).post(
        "/writing/submissions",
        json={"task_id": 10, "content": "I am Alex and I like reading books every day."},
    ).json()
    storage_id = int(created["id"].partition(":")[2])
    database.submissions[storage_id]["user_id"] = OTHER_USER_ID
    client = make_client(database, service)

    assert client.post(f"/writing/submissions/{created['id']}/evaluate").status_code == 404
    assert client.post("/writing/submissions/999/evaluate").status_code == 404
    assert service.calls == []


def test_repeated_evaluation_returns_saved_feedback_without_calling_ai_again():
    database = FakeDatabase()
    service = FakeEvaluationService()
    client = make_client(database, service)
    created = client.post(
        "/writing/submissions",
        json={"task_id": 10, "content": "I am Alex and I like reading books every day."},
    ).json()

    first = client.post(f"/writing/submissions/{created['id']}/evaluate")
    second = client.post(f"/writing/submissions/{created['id']}/evaluate")

    assert first.status_code == second.status_code == 200
    assert second.json()["feedback"] == first.json()["feedback"]
    assert len(service.calls) == 1
    assert len(database.feedback) == 1


def test_evaluation_is_unavailable_until_consent_schema_is_enabled(monkeypatch):
    monkeypatch.setenv("AI_WRITING_CONSENT_ENABLED", "false")
    database = FakeDatabase()
    service = FakeEvaluationService()
    client = make_client(database, service)
    created = client.post(
        "/writing/submissions",
        json={"task_id": 10, "content": "I am Alex and I like reading books every day."},
    ).json()

    response = client.post(f"/writing/submissions/{created['id']}/evaluate")

    assert response.status_code == 503
    assert service.calls == []
    assert database.feedback == {}


@pytest.mark.parametrize("consent", [None, False])
def test_evaluation_requires_persisted_explicit_consent(consent):
    database = FakeDatabase()
    database.ai_consent = consent
    service = FakeEvaluationService()
    client = make_client(database, service)
    created = client.post(
        "/writing/submissions",
        json={"task_id": 10, "content": "I am Alex and I like reading books every day."},
    ).json()

    response = client.post(f"/writing/submissions/{created['id']}/evaluate")

    assert response.status_code == 403
    assert service.calls == []
    assert database.feedback == {}


def test_evaluation_runs_after_persisted_consent_is_granted():
    database = FakeDatabase()
    database.ai_consent = True
    service = FakeEvaluationService()
    client = make_client(database, service)
    created = client.post(
        "/writing/submissions",
        json={"task_id": 10, "content": "I am Alex and I like reading books every day."},
    ).json()

    response = client.post(f"/writing/submissions/{created['id']}/evaluate")

    assert response.status_code == 200
    assert len(service.calls) == 1
    assert any(
        query.startswith("select allow_ai_writing_evaluation from user_profiles")
        for query in database.queries
    )


def test_evaluation_selects_the_submission_for_update():
    database = FakeDatabase()
    client = make_client(database, FakeEvaluationService())
    created = client.post(
        "/writing/submissions",
        json={"task_id": 10, "content": "I am Alex and I like reading books every day."},
    ).json()

    assert client.post(f"/writing/submissions/{created['id']}/evaluate").status_code == 200
    assert any("for update" in query for query in database.queries)


def test_invalid_and_expired_bearer_tokens_are_rejected(monkeypatch):
    import app.auth as auth
    import jwt

    app.dependency_overrides[get_db] = lambda: FakeDatabase()
    client = TestClient(app)
    assert client.get(
        "/writing/tasks", headers={"Authorization": "Bearer invalid-token"}
    ).status_code == 401

    def expired(_token):
        raise jwt.ExpiredSignatureError("expired")

    monkeypatch.setattr(auth, "verify_token", expired)
    assert client.get(
        "/writing/tasks", headers={"Authorization": "Bearer expired-token"}
    ).status_code == 401


def test_database_error_response_does_not_expose_internal_details():
    class BrokenDatabase:
        def execute(self, query, params=None):
            raise RuntimeError("private database password detail")

    app.dependency_overrides[get_current_user_id] = lambda: USER_ID
    app.dependency_overrides[get_db] = lambda: BrokenDatabase()
    response = TestClient(app, raise_server_exceptions=False).get("/writing/tasks")

    assert response.status_code == 500
    assert "private database password detail" not in response.text


def test_evaluation_persists_validated_feedback_without_changing_cefr_levels():
    database = FakeDatabase()
    service = FakeEvaluationService()
    client = make_client(database, service)
    created = client.post(
        "/writing/submissions",
        json={"task_id": 10, "content": "I am Alex and I like reading books every day."},
    ).json()

    response = client.post(f"/writing/submissions/{created['id']}/evaluate")

    assert response.status_code == 200
    assert response.json()["status"] == "evaluated"
    assert response.json()["feedback"]["grammar_score"] == 80
    assert response.json()["feedback"]["corrections"][0]["corrected_text"] == "I went to school."
    storage_id = int(created["id"].partition(":")[2])
    assert database.feedback[storage_id]["task_completion_score"] == 90
    assert not any("user_skill_levels" in query for query in database.queries)
    assert service.calls[0][1] == created["content"]
    assert service.calls[0][2] == "tr"


def test_failed_ai_evaluation_returns_service_error_without_fake_feedback():
    database = FakeDatabase()
    client = make_client(
        database,
        FakeEvaluationService(
            error=EvaluationUnavailableError("Writing evaluation is unavailable")
        ),
    )
    created = client.post(
        "/writing/submissions",
        json={"task_id": 10, "content": "I am Alex and I like reading books every day."},
    ).json()

    response = client.post(f"/writing/submissions/{created['id']}/evaluate")

    assert response.status_code == 503
    assert response.json()["detail"]
    assert database.feedback == {}
    storage_id = int(created["id"].partition(":")[2])
    assert database.submissions[storage_id]["status"] == "submitted"


def test_feedback_model_rejects_out_of_range_scores_and_missing_fields():
    invalid = dict(FEEDBACK, grammar_score=101)
    with pytest.raises(EvaluationProviderError):
        WritingEvaluationService.validate_feedback(invalid)
    with pytest.raises(EvaluationProviderError):
        WritingEvaluationService.validate_feedback(dict(FEEDBACK, grammar_score="80"))
    with pytest.raises(EvaluationProviderError):
        WritingEvaluationService.validate_feedback({"unexpected": "value"})


def test_feedback_corrections_include_natural_alternative_and_related_rule():
    payload = dict(FEEDBACK)
    payload["corrections"] = [{
        **FEEDBACK["corrections"][0],
        "natural_alternative": "I attended school.",
        "rule_title": "Irregular past tense",
        "rule_explanation": "Use the past form went after a completed action.",
    }]

    feedback = WritingEvaluationService.validate_feedback(payload)

    assert feedback.corrections[0].natural_alternative == "I attended school."
    assert feedback.corrections[0].rule_title == "Irregular past tense"
    assert "past form" in feedback.corrections[0].rule_explanation


def test_evaluation_fails_closed_when_not_configured_or_provider_times_out(monkeypatch):
    task = {"title": "Task", "level": "A1", "instructions": "Write.",
            "minimum_words": 1, "maximum_words": 10}
    with pytest.raises(EvaluationUnavailableError):
        WritingEvaluationService(api_key="", model="test-model").evaluate(task, "words")

    def timeout(*args, **kwargs):
        import httpx
        raise httpx.TimeoutException("sensitive timeout detail")

    monkeypatch.setattr("app.writing_evaluation.httpx.post", timeout)
    with pytest.raises(EvaluationProviderError, match="failed") as error:
        WritingEvaluationService(api_key="secret-key", model="test-model").evaluate(
            task, "words"
        )
    assert "sensitive" not in str(error.value)


def test_evaluation_provider_http_failure_does_not_leak_response_details(monkeypatch):
    import httpx

    request = httpx.Request("POST", "https://api.openai.com/v1/responses")
    response = httpx.Response(
        401, request=request, text="secret provider response details"
    )

    def fail(*args, **kwargs):
        raise httpx.HTTPStatusError("provider failure", request=request, response=response)

    monkeypatch.setattr("app.writing_evaluation.httpx.post", fail)
    service = WritingEvaluationService(api_key="secret-key", model="test-model")
    with pytest.raises(EvaluationProviderError, match="failed") as error:
        service.evaluate(
            {"title": "Task", "level": "A1", "instructions": "Write.",
             "minimum_words": 1, "maximum_words": 10},
            "words",
        )
    assert "secret" not in str(error.value)


@pytest.mark.parametrize("output_text", ["", "not-json", json.dumps(dict(FEEDBACK, grammar_score="80"))])
def test_evaluation_rejects_empty_malformed_and_wrong_type_provider_output(
    monkeypatch, output_text
):
    class Response:
        def raise_for_status(self):
            return None

        def json(self):
            return {"status": "completed", "output": [{
                "type": "message",
                "content": [{"type": "output_text", "text": output_text}],
            }]}

    monkeypatch.setattr(
        "app.writing_evaluation.httpx.post", lambda *args, **kwargs: Response()
    )
    service = WritingEvaluationService(api_key="test-key", model="test-model")
    with pytest.raises(EvaluationProviderError):
        service.evaluate(
            {"title": "Task", "level": "A1", "instructions": "Write.",
             "minimum_words": 1, "maximum_words": 10},
            "words",
        )


def test_migration_is_rerunnable_and_seeds_three_tasks_per_level():
    from pathlib import Path

    sql = Path(__file__).parents[1].joinpath(
        "sql/migrations/20261207_add_writing_module.sql"
    ).read_text(encoding="utf-8").lower()
    assert "create table if not exists writing_tasks" in sql
    assert "create table if not exists writing_submissions" in sql
    assert "create table if not exists writing_feedback" in sql
    assert "create unique index if not exists writing_tasks_level_title_uidx" in sql
    assert "on conflict (level, title) do nothing" in sql
    import re

    task_levels = re.findall(
        r"^\s+\('[^']+',\s+'[^']*',\s+'(a1|a2|b1|b2|c1|c2)'",
        sql,
        flags=re.MULTILINE,
    )
    task_levels = [level.upper() for level in task_levels]
    assert {level: task_levels.count(level) for level in ("A1", "A2", "B1", "B2", "C1", "C2")} == {
        "A1": 3, "A2": 3, "B1": 3, "B2": 3, "C1": 3, "C2": 3,
    }


def test_evaluation_service_requests_json_schema_and_parses_responses_api(monkeypatch):
    captured = {}

    class Response:
        def raise_for_status(self):
            return None

        def json(self):
            return {
                "status": "completed",
                "output": [{
                    "type": "message",
                    "content": [{"type": "output_text", "text": json.dumps(FEEDBACK)}],
                }],
            }

    def fake_post(url, **kwargs):
        captured["url"] = url
        captured.update(kwargs)
        return Response()

    monkeypatch.setattr("app.writing_evaluation.httpx.post", fake_post)
    service = WritingEvaluationService(api_key="test-key", model="test-model")

    feedback = service.evaluate(
        {"title": "Introduce Yourself", "level": "A1", "instructions": "Write about you.",
         "minimum_words": 8, "maximum_words": 40},
        "My name is Alex.",
        preferred_language="tr",
    )

    assert feedback.grammar_score == 80
    assert captured["url"] == "https://api.openai.com/v1/responses"
    assert captured["json"]["text"]["format"]["type"] == "json_schema"
    assert captured["json"]["model"] == "test-model"
    assert "sentence structure" in captured["json"]["instructions"]
    assert "fluency" in captured["json"]["instructions"]
    assert "Turkish" in captured["json"]["instructions"]


def test_evaluation_service_fails_closed_for_invalid_provider_json(monkeypatch):
    class Response:
        def raise_for_status(self):
            return None

        def json(self):
            return {"status": "completed", "output": []}

    monkeypatch.setattr("app.writing_evaluation.httpx.post", lambda *args, **kwargs: Response())
    service = WritingEvaluationService(api_key="test-key", model="test-model")

    with pytest.raises(EvaluationProviderError):
        service.evaluate(
            {"title": "Task", "level": "A1", "instructions": "Write.",
             "minimum_words": 1, "maximum_words": 10},
            "My words",
        )

    invalid = dict(FEEDBACK)
    invalid.pop("improved_version")
    with pytest.raises(EvaluationProviderError):
        WritingEvaluationService.validate_feedback(invalid)
