from __future__ import annotations

import json
from datetime import UTC, datetime, timedelta
from uuid import UUID, uuid4

import httpx
from fastapi import FastAPI
from sqlalchemy import select

from app.modules.assessments.models import QuizAttempt
from tests.api.test_question_bank import (
    _admin,
    _catalog,
    _create_question,
    _question_payload,
    _register,
    bearer,
)


def _quiz_payload(
    subject_id: str,
    question_ids: list[str],
    *,
    chapter_id: str | None = None,
    status: str = "published",
    number_of_questions: int | None = None,
    randomize_questions: bool = False,
    randomize_options: bool = False,
    passing_score_percentage: int = 60,
) -> dict[str, object]:
    return {
        "subject_id": subject_id,
        "chapter_id": chapter_id,
        "translations": [
            {
                "locale": "en",
                "title": "Algebra checkpoint",
                "description": "Check your understanding.",
            },
            {
                "locale": "ar",
                "title": "اختبار الجبر",
                "description": "اختبر فهمك.",
            },
        ],
        "time_limit_minutes": 5,
        "number_of_questions": number_of_questions or len(question_ids),
        "randomize_questions": randomize_questions,
        "randomize_options": randomize_options,
        "passing_score_percentage": passing_score_percentage,
        "question_ids": question_ids,
        "status": status,
    }


async def _create_quiz(
    client: httpx.AsyncClient,
    headers: dict[str, str],
    payload: dict[str, object],
) -> dict[str, object]:
    response = await client.post("/api/v1/admin/quizzes", headers=headers, json=payload)
    assert response.status_code == 201, response.text
    return response.json()


async def test_quiz_routes_enforce_authentication_and_admin_role(
    client: httpx.AsyncClient,
) -> None:
    unauthenticated = await client.get("/api/v1/quizzes")
    student = await _register(client, email="quiz-student@example.com")
    forbidden = await client.post(
        "/api/v1/admin/quizzes",
        headers=bearer(student["tokens"]["access_token"]),
        json=_quiz_payload(str(uuid4()), [str(uuid4())]),
    )

    assert unauthenticated.status_code == 401
    assert forbidden.status_code == 403


async def test_student_quiz_status_search_and_result_are_user_owned(
    client: httpx.AsyncClient, test_app: FastAPI
) -> None:
    admin_headers, _ = await _admin(client, test_app)
    subject, chapter, _ = await _catalog(client, admin_headers)
    question = await _create_question(
        client,
        admin_headers,
        _question_payload(str(subject["id"]), chapter_id=str(chapter["id"])),
    )
    quiz = await _create_quiz(
        client,
        admin_headers,
        _quiz_payload(str(subject["id"]), [str(question["id"])]),
    )
    student = await _register(client, email="quiz-filter-student@example.com")
    other = await _register(client, email="quiz-filter-other@example.com")
    student_headers = bearer(student["tokens"]["access_token"])
    other_headers = bearer(other["tokens"]["access_token"])

    available = await client.get(
        "/api/v1/quizzes",
        headers=student_headers,
        params={"status": "available", "q": "Algebra", "subject_id": subject["id"]},
    )
    assert available.status_code == 200
    assert [item["id"] for item in available.json()["items"]] == [quiz["id"]]
    assert available.json()["items"][0]["latest_submitted_attempt_id"] is None

    started = await client.post(
        f"/api/v1/quizzes/{quiz['id']}/attempts",
        headers=student_headers,
    )
    assert started.status_code == 201, started.text
    attempt_id = started.json()["id"]
    submitted = await client.post(
        f"/api/v1/quiz-attempts/{attempt_id}/submit",
        headers=student_headers,
    )
    assert submitted.status_code == 200, submitted.text

    completed = await client.get(
        "/api/v1/quizzes",
        headers=student_headers,
        params={"status": "completed"},
    )
    assert completed.status_code == 200
    item = completed.json()["items"][0]
    assert item["latest_submitted_attempt_id"] == attempt_id
    assert item["latest_submitted_percentage"] == submitted.json()["result"]["percentage"]
    assert (
        await client.get(
            "/api/v1/quizzes",
            headers=student_headers,
            params={"status": "available"},
        )
    ).json()["items"] == []
    assert (
        await client.get(
            "/api/v1/quizzes",
            headers=student_headers,
            params={"status": "upcoming"},
        )
    ).json()["items"] == []
    other_completed = await client.get(
        "/api/v1/quizzes",
        headers=other_headers,
        params={"status": "completed"},
    )
    assert other_completed.json()["items"] == []
    assert (
        await client.get(
            f"/api/v1/quiz-attempts/{attempt_id}",
            headers=other_headers,
        )
    ).status_code == 404


async def test_scheduled_quiz_is_visible_upcoming_and_cannot_start_early(
    client: httpx.AsyncClient, test_app: FastAPI
) -> None:
    admin_headers, _ = await _admin(client, test_app)
    subject, chapter, _ = await _catalog(client, admin_headers)
    question = await _create_question(
        client,
        admin_headers,
        _question_payload(str(subject["id"]), chapter_id=str(chapter["id"])),
    )
    payload = _quiz_payload(str(subject["id"]), [str(question["id"])])
    future = datetime.now(UTC) + timedelta(days=1)
    payload["starts_at"] = future.isoformat()
    quiz = await _create_quiz(client, admin_headers, payload)
    assert quiz["starts_at"] is not None
    student = await _register(client, email="scheduled-quiz-student@example.com")
    headers = bearer(student["tokens"]["access_token"])

    upcoming = await client.get(
        "/api/v1/quizzes",
        headers=headers,
        params={"status": "upcoming"},
    )
    available = await client.get(
        "/api/v1/quizzes",
        headers=headers,
        params={"status": "available"},
    )
    blocked = await client.post(
        f"/api/v1/quizzes/{quiz['id']}/attempts",
        headers=headers,
    )
    assert [item["id"] for item in upcoming.json()["items"]] == [quiz["id"]]
    assert available.json()["items"] == []
    assert blocked.status_code == 409
    assert blocked.json()["code"] == "quiz_not_started"

    payload["starts_at"] = (datetime.now(UTC) - timedelta(minutes=1)).isoformat()
    updated = await client.put(
        f"/api/v1/admin/quizzes/{quiz['id']}",
        headers=admin_headers,
        json=payload,
    )
    assert updated.status_code == 200, updated.text
    available_now = await client.get(
        "/api/v1/quizzes",
        headers=headers,
        params={"status": "available"},
    )
    assert [item["id"] for item in available_now.json()["items"]] == [quiz["id"]]
    started = await client.post(
        f"/api/v1/quizzes/{quiz['id']}/attempts",
        headers=headers,
    )
    assert started.status_code == 201, started.text


async def test_quiz_browse_and_active_attempt_never_expose_answer_keys(
    client: httpx.AsyncClient, test_app: FastAPI
) -> None:
    admin_headers, _ = await _admin(client, test_app)
    subject, chapter, _ = await _catalog(client, admin_headers)
    question = await _create_question(
        client,
        admin_headers,
        _question_payload(
            str(subject["id"]),
            chapter_id=str(chapter["id"]),
        ),
    )
    quiz = await _create_quiz(
        client,
        admin_headers,
        _quiz_payload(
            str(subject["id"]),
            [str(question["id"])],
            chapter_id=str(chapter["id"]),
            randomize_options=True,
        ),
    )

    page = await client.get(
        "/api/v1/quizzes",
        headers=admin_headers,
        params={"locale": "ar", "subject_id": subject["id"]},
    )
    detail = await client.get(
        f"/api/v1/quizzes/{quiz['id']}",
        headers=admin_headers,
        params={"locale": "ar"},
    )
    started = await client.post(
        f"/api/v1/quizzes/{quiz['id']}/attempts",
        headers=admin_headers,
        params={"locale": "ar"},
    )

    assert page.status_code == 200
    assert page.json()["items"][0]["title"] == "اختبار الجبر"
    assert detail.status_code == 200
    assert started.status_code == 201, started.text
    active = started.json()
    assert active["status"] == "active"
    assert len(active["questions"]) == 1
    serialized = json.dumps(active)
    assert "correct_answer" not in serialized
    assert "explanation" not in serialized
    assert "is_correct" not in serialized


async def test_quiz_pagination_skips_unavailable_quizzes_without_hiding_later_items(
    client: httpx.AsyncClient, test_app: FastAPI
) -> None:
    admin_headers, _ = await _admin(client, test_app)
    subject, _, _ = await _catalog(client, admin_headers)
    entries: list[tuple[str, str]] = []
    for _ in range(3):
        question = await _create_question(
            client,
            admin_headers,
            _question_payload(str(subject["id"])),
        )
        quiz = await _create_quiz(
            client,
            admin_headers,
            _quiz_payload(str(subject["id"]), [str(question["id"])]),
        )
        entries.append((str(quiz["id"]), str(question["id"])))

    entries.sort()
    for _, question_id in entries[:2]:
        archived = await client.delete(
            f"/api/v1/admin/questions/{question_id}", headers=admin_headers
        )
        assert archived.status_code == 204, archived.text

    page = await client.get("/api/v1/quizzes", headers=admin_headers, params={"limit": 1})
    assert page.status_code == 200, page.text
    assert [item["id"] for item in page.json()["items"]] == [entries[2][0]]
    assert page.json()["next_cursor"] is None


async def test_backend_scores_submission_and_returns_review_and_weak_topics(
    client: httpx.AsyncClient, test_app: FastAPI
) -> None:
    admin_headers, _ = await _admin(client, test_app)
    subject, _, _ = await _catalog(client, admin_headers)
    questions = [
        await _create_question(
            client,
            admin_headers,
            _question_payload(str(subject["id"]), marks=2, correct_answer="b"),
        ),
        await _create_question(
            client,
            admin_headers,
            _question_payload(
                str(subject["id"]),
                question_type="true_false",
                correct_answer=True,
                marks=3,
            ),
        ),
        await _create_question(
            client,
            admin_headers,
            _question_payload(
                str(subject["id"]),
                question_type="numerical",
                correct_answer=4,
                marks=5,
            ),
        ),
    ]
    quiz = await _create_quiz(
        client,
        admin_headers,
        _quiz_payload(
            str(subject["id"]),
            [str(item["id"]) for item in questions],
            passing_score_percentage=20,
        ),
    )
    started = await client.post(f"/api/v1/quizzes/{quiz['id']}/attempts", headers=admin_headers)
    active = started.json()
    by_question = {item["question_id"]: item for item in active["questions"]}

    correct = await client.put(
        f"/api/v1/quiz-attempts/{active['id']}/answers/"
        f"{by_question[questions[0]['id']]['attempt_question_id']}",
        headers=admin_headers,
        json={"answer": "b"},
    )
    wrong = await client.put(
        f"/api/v1/quiz-attempts/{active['id']}/answers/"
        f"{by_question[questions[1]['id']]['attempt_question_id']}",
        headers=admin_headers,
        json={"answer": False},
    )
    submitted = await client.post(
        f"/api/v1/quiz-attempts/{active['id']}/submit",
        headers=admin_headers,
        json={"score": 100, "percentage": 100},
    )

    assert correct.status_code == 200
    assert wrong.status_code == 200
    assert submitted.status_code == 200, submitted.text
    body = submitted.json()
    assert body["status"] == "submitted"
    assert body["result"] == {
        "score": 2,
        "max_score": 10,
        "percentage": 20.0,
        "passing_score_percentage": 20,
        "passed": True,
        "time_spent_seconds": body["result"]["time_spent_seconds"],
        "correct_answers": 1,
        "wrong_answers": 1,
        "unanswered_questions": 1,
        "weak_topics": body["result"]["weak_topics"],
    }
    assert body["result"]["weak_topics"] == [
        {
            "topic_type": "subject",
            "subject_id": subject["id"],
            "chapter_id": None,
            "lesson_id": None,
            "label": "Mathematics",
            "wrong_answers": 1,
            "unanswered_questions": 1,
            "lost_marks": 8,
        }
    ]
    assert len(body["review"]) == 3
    assert all("correct_answer" in item and "explanation" in item for item in body["review"])

    duplicate = await client.post(
        f"/api/v1/quiz-attempts/{active['id']}/submit", headers=admin_headers
    )
    assert duplicate.status_code == 409
    assert duplicate.json()["code"] == "quiz_attempt_already_submitted"


async def test_attempt_ownership_and_expired_timing_are_enforced_on_server(
    client: httpx.AsyncClient, test_app: FastAPI
) -> None:
    admin_headers, _ = await _admin(client, test_app)
    subject, _, _ = await _catalog(client, admin_headers)
    question = await _create_question(
        client,
        admin_headers,
        _question_payload(str(subject["id"]), marks=4),
    )
    quiz = await _create_quiz(
        client,
        admin_headers,
        _quiz_payload(str(subject["id"]), [str(question["id"])]),
    )
    active = (
        await client.post(f"/api/v1/quizzes/{quiz['id']}/attempts", headers=admin_headers)
    ).json()
    second = await _register(client, email="other-quiz-student@example.com")
    other_headers = bearer(second["tokens"]["access_token"])
    denied = await client.get(f"/api/v1/quiz-attempts/{active['id']}", headers=other_headers)
    assert denied.status_code == 404

    now = datetime.now(UTC)
    async with test_app.state.database.session_factory() as session:
        attempt = (
            await session.scalars(select(QuizAttempt).where(QuizAttempt.id == UUID(active["id"])))
        ).one()
        attempt.started_at = now - timedelta(seconds=60)
        attempt.deadline_at = now - timedelta(seconds=1)
        await session.commit()

    expired = await client.get(f"/api/v1/quiz-attempts/{active['id']}", headers=admin_headers)
    assert expired.status_code == 200, expired.text
    result = expired.json()
    assert result["status"] == "submitted"
    assert result["result"]["time_spent_seconds"] == 59
    assert result["result"]["unanswered_questions"] == 1


async def test_timed_quiz_is_locked_to_the_session_that_started_it(
    client: httpx.AsyncClient, test_app: FastAPI
) -> None:
    admin_headers, _ = await _admin(client, test_app)
    subject, _, _ = await _catalog(client, admin_headers)
    question = await _create_question(
        client,
        admin_headers,
        _question_payload(str(subject["id"])),
    )
    quiz = await _create_quiz(
        client,
        admin_headers,
        _quiz_payload(str(subject["id"]), [str(question["id"])]),
    )
    student = await _register(client, email="locked-quiz@example.com")
    first_headers = bearer(student["tokens"]["access_token"])
    second_login = await client.post(
        "/api/v1/auth/login",
        json={
            "email": "locked-quiz@example.com",
            "password": "correct horse battery staple",
            "installation_id": "second-quiz-device",
            "device_name": "Second phone",
            "platform": "android",
            "os_version": "16",
        },
    )
    assert second_login.status_code == 200, second_login.text
    second_headers = bearer(second_login.json()["tokens"]["access_token"])

    started = await client.post(f"/api/v1/quizzes/{quiz['id']}/attempts", headers=first_headers)
    blocked = await client.post(f"/api/v1/quizzes/{quiz['id']}/attempts", headers=second_headers)

    assert started.status_code == 201, started.text
    assert blocked.status_code == 409
    assert blocked.json()["code"] == "quiz_active_on_another_session"


async def test_admin_updates_are_versioned_and_publication_controls_new_starts(
    client: httpx.AsyncClient, test_app: FastAPI
) -> None:
    admin_headers, _ = await _admin(client, test_app)
    subject, _, _ = await _catalog(client, admin_headers)
    questions = [
        await _create_question(
            client,
            admin_headers,
            _question_payload(str(subject["id"]), difficulty=difficulty),
        )
        for difficulty in ("easy", "medium", "hard")
    ]
    payload = _quiz_payload(
        str(subject["id"]),
        [str(item["id"]) for item in questions],
        status="draft",
        number_of_questions=2,
        randomize_questions=True,
    )
    quiz = await _create_quiz(client, admin_headers, payload)
    hidden = await client.get(f"/api/v1/quizzes/{quiz['id']}", headers=admin_headers)
    assert hidden.status_code == 404

    published = await client.put(
        f"/api/v1/admin/quizzes/{quiz['id']}/publication",
        headers=admin_headers,
        json={"published": True},
    )
    assert published.status_code == 200, published.text
    assert published.json()["version"] == 2
    started = await client.post(f"/api/v1/quizzes/{quiz['id']}/attempts", headers=admin_headers)
    assert len(started.json()["questions"]) == 2

    unpublished = await client.put(
        f"/api/v1/admin/quizzes/{quiz['id']}/publication",
        headers=admin_headers,
        json={"published": False},
    )
    assert unpublished.status_code == 200
    second_student = await _register(client, email="new-attempt@example.com")
    blocked = await client.post(
        f"/api/v1/quizzes/{quiz['id']}/attempts",
        headers=bearer(second_student["tokens"]["access_token"]),
    )
    assert blocked.status_code == 404
