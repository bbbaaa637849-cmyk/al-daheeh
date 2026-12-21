from __future__ import annotations

from datetime import UTC, datetime, timedelta
from io import BytesIO
from uuid import UUID, uuid4

import httpx
from fastapi import FastAPI
from pypdf import PdfWriter
from sqlalchemy import select

from app.modules.ai.models import AIConversation, AIMessageRecord
from app.modules.planner.models import StudySession
from app.modules.users.models import ADMIN_ROLE_ID, UserRole
from tests.api.test_question_bank import _catalog, _create_question, _question_payload
from tests.api.test_quiz_system import _create_quiz, _quiz_payload


async def _register(client: httpx.AsyncClient, email: str) -> tuple[str, dict[str, str]]:
    response = await client.post(
        "/api/v1/auth/register",
        json={
            "email": email,
            "display_name": "Progress Student",
            "password": "correct horse battery staple",
            "password_confirmation": "correct horse battery staple",
            "preferred_ui_locale": "en",
            "preferred_content_locale": "en",
        },
    )
    assert response.status_code == 201, response.text
    data = response.json()
    return data["user"]["id"], {"Authorization": f"Bearer {data['tokens']['access_token']}"}


async def test_progress_is_private_and_uses_stored_events(
    client: httpx.AsyncClient, test_app: FastAPI
) -> None:
    admin_id, admin_headers = await _register(client, "progress-admin@example.com")
    async with test_app.state.database.session_factory() as session:
        session.add(UserRole(user_id=UUID(admin_id), role_id=ADMIN_ROLE_ID))
        await session.commit()
    owner_id, owner = await _register(client, "progress-owner@example.com")
    other_id, other = await _register(client, "progress-other@example.com")
    assert owner_id != other_id

    route = "/api/v1/me/progress/dashboard"
    assert (await client.get(route)).status_code == 401
    empty = await client.get(route, headers=owner)
    assert empty.status_code == 200, empty.text
    overview = empty.json()["overview"]
    assert overview["books_opened"] == 0
    assert overview["reading_average_percent"] is None
    assert overview["quiz_average_percent"] is None
    assert overview["questions_solved"] == 0
    assert overview["study_duration_seconds"] == 0
    assert len(empty.json()["weekly_study"]) == 7
    assert empty.json()["weak_topics"] == []
    assert (await client.get(route, headers=owner, params={"locale": "xx"})).status_code == 422

    subject = await client.post(
        "/api/v1/admin/subjects",
        headers=admin_headers,
        json={"status": "published", "translations": [{"locale": "en", "name": "Mathematics"}]},
    )
    assert subject.status_code == 201, subject.text
    subject_id = subject.json()["id"]
    second_subject = await client.post(
        "/api/v1/admin/subjects",
        headers=admin_headers,
        json={"status": "published", "translations": [{"locale": "en", "name": "Physics"}]},
    )
    assert second_subject.status_code == 201, second_subject.text
    lesson = await client.post(
        "/api/v1/admin/content",
        headers=admin_headers,
        json={
            "kind": "lesson",
            "subject_id": subject_id,
            "status": "published",
            "translations": [
                {"locale": "en", "title": "Fractions", "body": "A fraction is part of a whole."}
            ],
        },
    )
    assert lesson.status_code == 201, lesson.text
    lesson_id = lesson.json()["id"]
    completion_route = f"/api/v1/me/lessons/{lesson_id}/completion"
    assert (await client.get(completion_route, headers=owner)).json()["completed"] is False
    assert (await client.put(completion_route, headers=owner)).status_code == 200
    assert (await client.put(completion_route, headers=owner)).status_code == 200
    assert (await client.get(completion_route, headers=other)).json()["completed"] is False

    book = await client.post(
        "/api/v1/admin/content",
        headers=admin_headers,
        json={
            "kind": "book",
            "subject_id": subject_id,
            "status": "draft",
            "translations": [{"locale": "en", "title": "Book"}],
        },
    )
    assert book.status_code == 201, book.text
    book_id = book.json()["id"]
    writer = PdfWriter()
    writer.add_blank_page(width=300, height=400)
    stream = BytesIO()
    writer.write(stream)
    uploaded = await client.post(
        f"/api/v1/admin/content/{book_id}/files",
        headers=admin_headers,
        files={"file": ("book.pdf", stream.getvalue(), "application/pdf")},
        data={"locale": "en", "purpose": "primary_pdf", "sort_order": "0"},
    )
    assert uploaded.status_code == 201, uploaded.text
    published = await client.patch(
        f"/api/v1/admin/content/{book_id}",
        headers=admin_headers,
        json={"status": "published"},
    )
    assert published.status_code == 200, published.text
    reading = await client.put(
        f"/api/v1/me/reading/{uploaded.json()['association_id']}/progress",
        headers=owner,
        json={"current_page": 1},
    )
    assert reading.status_code == 200, reading.text
    for _ in range(2):
        assert (await client.get(f"/api/v1/content/{book_id}", headers=owner)).status_code == 200

    task = await client.post(
        "/api/v1/me/study-tasks",
        headers=owner,
        json={
            "title": "Review",
            "subject_id": subject_id,
            "priority": "normal",
            "estimated_minutes": 20,
            "due_date": datetime.now(UTC).date().isoformat(),
        },
    )
    assert task.status_code == 201, task.text
    started = await client.post(
        "/api/v1/me/study-sessions", headers=owner, json={"task_id": task.json()["id"]}
    )
    assert started.status_code == 201, started.text
    async with test_app.state.database.session_factory() as session:
        record = (await session.scalars(select(StudySession))).one()
        record.started_at = datetime.now(UTC) - timedelta(seconds=90)
        await session.commit()
    stopped = await client.post(
        f"/api/v1/me/study-sessions/{started.json()['id']}/stop", headers=owner
    )
    assert stopped.status_code == 200, stopped.text
    async with test_app.state.database.session_factory() as session:
        conversation = AIConversation(
            id=uuid4(),
            user_id=UUID(owner_id),
            title="Test conversation",
            purpose="general",
            system_instruction="Answer educational questions.",
        )
        session.add(conversation)
        session.add_all(
            [
                AIMessageRecord(
                    id=uuid4(),
                    conversation_id=conversation.id,
                    sequence=1,
                    role="user",
                    content="Explain fractions",
                ),
                AIMessageRecord(
                    id=uuid4(),
                    conversation_id=conversation.id,
                    sequence=2,
                    role="assistant",
                    content="A fraction is a part.",
                    provider_name="local-test",
                    model_name="test-model",
                ),
            ]
        )
        await session.commit()

    data_response = await client.get(route, headers=owner)
    assert data_response.status_code == 200, data_response.text
    data = data_response.json()
    assert data["overview"]["books_opened"] == 1
    assert data["overview"]["reading_documents"] == 1
    assert data["overview"]["reading_average_percent"] == 100.0
    assert data["overview"]["completed_lessons"] == 1
    assert data["overview"]["ai_usage_count"] == 1
    assert data["overview"]["study_sessions"] == 1
    assert data["overview"]["study_duration_seconds"] >= 90
    assert data["subjects"][0]["subject_name"] == "Mathematics"
    assert data["subjects"][0]["completed_lessons"] == 1
    assert data["subjects"][0]["available_lessons"] == 1
    assert data["subjects"][0]["books_opened"] == 1
    assert data["subjects"][0]["reading_documents"] == 1
    assert data["subjects"][0]["reading_average_percent"] == 100.0
    assert sum(day["study_duration_seconds"] for day in data["weekly_study"]) >= 90
    first_page = (
        await client.get(route, headers=owner, params={"subject_limit": 1, "subject_offset": 0})
    ).json()
    second_page = (
        await client.get(route, headers=owner, params={"subject_limit": 1, "subject_offset": 1})
    ).json()
    assert first_page["subjects_total"] == 2
    assert first_page["subjects_next_offset"] == 1
    assert [item["subject_name"] for item in first_page["subjects"]] == ["Mathematics"]
    assert second_page["subjects_next_offset"] is None
    assert [item["subject_name"] for item in second_page["subjects"]] == ["Physics"]
    assert (
        await client.get(route, headers=owner, params={"subject_limit": 101})
    ).status_code == 422
    other_data = (await client.get(route, headers=other)).json()
    assert other_data["overview"]["books_opened"] == 0
    assert other_data["overview"]["reading_documents"] == 0
    assert other_data["overview"]["ai_usage_count"] == 0
    assert other_data["overview"]["completed_lessons"] == 0
    assert other_data["overview"]["study_sessions"] == 0
    assert (await client.delete(completion_route, headers=other)).json()["completed"] is False
    assert (await client.get(completion_route, headers=owner)).json()["completed"] is True
    assert (await client.delete(completion_route, headers=owner)).json()["completed"] is False
    assert (
        await client.put(f"/api/v1/me/lessons/{book_id}/completion", headers=owner)
    ).status_code == 404


async def test_questions_quiz_scores_and_weak_topics_are_derived_from_submissions(
    client: httpx.AsyncClient, test_app: FastAPI
) -> None:
    admin_id, admin = await _register(client, "progress-quiz-admin@example.com")
    async with test_app.state.database.session_factory() as session:
        session.add(UserRole(user_id=UUID(admin_id), role_id=ADMIN_ROLE_ID))
        await session.commit()
    _, other = await _register(client, "progress-quiz-other@example.com")
    subject, chapter, _ = await _catalog(client, admin)
    question1 = await _create_question(
        client,
        admin,
        _question_payload(str(subject["id"]), chapter_id=str(chapter["id"])),
    )
    question2 = await _create_question(
        client,
        admin,
        _question_payload(str(subject["id"]), chapter_id=str(chapter["id"])),
    )
    for _ in range(2):
        answer = await client.post(
            f"/api/v1/questions/{question1['id']}/submissions",
            headers=admin,
            json={"revision_id": question1["current_revision_id"], "answer": "a"},
        )
        assert answer.status_code == 201, answer.text
        assert answer.json()["is_correct"] is False

    quiz = await _create_quiz(
        client,
        admin,
        _quiz_payload(
            str(subject["id"]),
            [str(question1["id"]), str(question2["id"])],
            chapter_id=str(chapter["id"]),
        ),
    )
    started = await client.post(f"/api/v1/quizzes/{quiz['id']}/attempts", headers=admin)
    assert started.status_code == 201, started.text
    attempt = started.json()
    by_question = {item["question_id"]: item for item in attempt["questions"]}
    for question, answer in ((question1, "a"), (question2, "b")):
        saved = await client.put(
            f"/api/v1/quiz-attempts/{attempt['id']}/answers/"
            f"{by_question[question['id']]['attempt_question_id']}",
            headers=admin,
            json={"answer": answer},
        )
        assert saved.status_code == 200, saved.text
    submitted = await client.post(
        f"/api/v1/quiz-attempts/{attempt['id']}/submit",
        headers=admin,
    )
    assert submitted.status_code == 200, submitted.text

    result = await client.get(
        "/api/v1/me/progress/dashboard", headers=admin, params={"locale": "ar"}
    )
    assert result.status_code == 200, result.text
    data = result.json()
    assert data["overview"]["quiz_attempts"] == 1
    assert data["overview"]["quiz_average_percent"] == 50.0
    assert data["overview"]["questions_solved"] == 4
    assert data["overview"]["correct_answers"] == 1
    assert data["overview"]["wrong_answers"] == 3
    assert data["recent_quizzes"][0]["percentage"] == 50.0
    assert data["recent_quizzes"][0]["title"] == "اختبار الجبر"
    assert data["weak_topics"][0]["chapter_id"] == chapter["id"]
    assert data["weak_topics"][0]["accuracy_percent"] == 25.0
    assert data["subjects"][0]["questions_solved"] == 4
    outsider = (await client.get("/api/v1/me/progress/dashboard", headers=other)).json()
    assert outsider["overview"]["quiz_attempts"] == 0
    assert outsider["overview"]["questions_solved"] == 0
    assert outsider["weak_topics"] == []
