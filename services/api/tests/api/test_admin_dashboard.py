from __future__ import annotations

from datetime import UTC, datetime, timedelta
from uuid import UUID, uuid4

import httpx
from fastapi import FastAPI
from sqlalchemy import select

from app.modules.admin.models import AdminAuditEvent
from app.modules.planner.models import StudySession
from app.modules.users.models import ADMIN_ROLE_ID, UserRole
from tests.api.test_question_bank import _catalog, _create_question, _question_payload
from tests.api.test_quiz_system import _create_quiz, _quiz_payload


async def _register(client: httpx.AsyncClient, email: str) -> tuple[str, dict[str, str]]:
    response = await client.post(
        "/api/v1/auth/register",
        json={
            "email": email,
            "display_name": "Dashboard Tester",
            "password": "correct horse battery staple",
            "password_confirmation": "correct horse battery staple",
        },
    )
    assert response.status_code == 201, response.text
    data = response.json()
    return data["user"]["id"], {"Authorization": f"Bearer {data['tokens']['access_token']}"}


async def _admin(client: httpx.AsyncClient, app: FastAPI) -> tuple[str, dict[str, str]]:
    user_id, headers = await _register(client, "dashboard-admin@example.com")
    async with app.state.database.session_factory() as session:
        session.add(UserRole(user_id=UUID(user_id), role_id=ADMIN_ROLE_ID))
        await session.commit()
    return user_id, headers


async def test_admin_dashboard_uses_real_events_and_hides_private_content(
    client: httpx.AsyncClient, test_app: FastAPI
) -> None:
    _, student = await _register(client, "dashboard-student@example.com")
    _, admin = await _admin(client, test_app)
    url = "/api/v1/admin/dashboard"
    assert (await client.get(url)).status_code == 401
    assert (await client.get(url, headers=student)).status_code == 403

    empty = await client.get(url, headers=admin)
    assert empty.status_code == 200, empty.text
    assert empty.json()["inventory"]["subjects"] == 0
    assert empty.json()["inventory"]["total_students"] == 2
    assert empty.json()["inventory"]["active_students"] == 2
    assert empty.json()["inventory"]["completed_quizzes"] == 0
    assert empty.json()["inventory"]["study_duration_seconds"] == 0
    assert empty.json()["inventory"]["indexed_ai_sources"] == 0
    assert len(empty.json()["daily_activity"]) == 7
    assert all(day["study_duration_seconds"] == 0 for day in empty.json()["daily_activity"])
    assert empty.json()["recent_activity"] == []

    subject = await client.post(
        "/api/v1/admin/subjects",
        headers=admin,
        json={"status": "published", "translations": [{"locale": "en", "name": "Math"}]},
    )
    assert subject.status_code == 201, subject.text
    book = await client.post(
        "/api/v1/admin/content",
        headers=admin,
        json={
            "kind": "book",
            "subject_id": subject.json()["id"],
            "status": "draft",
            "translations": [{"locale": "en", "title": "Book One"}],
        },
    )
    assert book.status_code == 201, book.text
    lesson = await client.post(
        "/api/v1/admin/content",
        headers=admin,
        json={
            "kind": "lesson",
            "subject_id": subject.json()["id"],
            "status": "published",
            "translations": [{"locale": "en", "title": "Lesson One", "body": "Real lesson"}],
        },
    )
    assert lesson.status_code == 201, lesson.text
    assert (
        await client.get(f"/api/v1/content/{lesson.json()['id']}", headers=student)
    ).status_code == 200

    result = await client.get(url, headers=admin)
    assert result.status_code == 200, result.text
    data = result.json()
    assert data["inventory"]["subjects"] == 1
    assert data["inventory"]["books"] == 1
    assert data["inventory"]["summaries"] == 0
    assert sum(day["reading_updates"] for day in data["daily_activity"]) == 1
    assert data["recent_activity"][0]["route"] == "/admin/content"
    assert data["recent_activity"][0]["action"] == "POST"
    assert "email" not in str(data["recent_activity"])
    assert "password" not in str(data)
    async with test_app.state.database.session_factory() as session:
        assert len((await session.scalars(select(AdminAuditEvent))).all()) == 3


async def test_admin_dashboard_counts_completed_study_time(
    client: httpx.AsyncClient, test_app: FastAPI
) -> None:
    student_id, _ = await _register(client, "study-dashboard-student@example.com")
    _, admin = await _admin(client, test_app)
    ended_at = datetime.now(UTC) - timedelta(minutes=1)
    async with test_app.state.database.session_factory() as session:
        session.add_all(
            [
                StudySession(
                    id=uuid4(),
                    user_id=UUID(student_id),
                    started_at=ended_at - timedelta(minutes=45),
                    ended_at=ended_at,
                ),
                StudySession(
                    id=uuid4(),
                    user_id=UUID(student_id),
                    started_at=ended_at,
                    ended_at=None,
                ),
            ]
        )
        await session.commit()

    response = await client.get("/api/v1/admin/dashboard", headers=admin)
    assert response.status_code == 200, response.text
    dashboard = response.json()
    assert dashboard["inventory"]["study_duration_seconds"] == 45 * 60
    assert sum(day["study_duration_seconds"] for day in dashboard["daily_activity"]) == 45 * 60


async def test_admin_accounts_are_paginated_validated_and_protected(
    client: httpx.AsyncClient, test_app: FastAPI
) -> None:
    admin_id, admin = await _admin(client, test_app)
    _, student = await _register(client, "other-student@example.com")
    url = "/api/v1/admin/users"
    assert (await client.get(url, headers=student)).status_code == 403
    assert (await client.post(url, headers=student, json={})).status_code == 403
    invalid = await client.post(
        url,
        headers=admin,
        json={
            "email": "new-admin@example.com",
            "display_name": "New Admin",
            "password": "short",
            "password_confirmation": "short",
            "role": "admin",
        },
    )
    assert invalid.status_code == 422
    assert '"short"' not in invalid.text

    created = await client.post(
        url,
        headers=admin,
        json={
            "email": "new-admin@example.com",
            "display_name": "New Admin",
            "password": "secure password for admin",
            "password_confirmation": "secure password for admin",
            "role": "admin",
        },
    )
    assert created.status_code == 201, created.text
    account_id = created.json()["id"]
    assert created.json()["roles"] == ["admin"]
    assert "password_hash" not in created.text
    page = await client.get(url, headers=admin, params={"role": "admin", "q": "new-", "limit": 1})
    assert page.status_code == 200, page.text
    assert [item["id"] for item in page.json()["items"]] == [account_id]
    assert page.json()["next_cursor"] is None
    assert (await client.get(url, headers=admin, params={"cursor": "bad"})).status_code == 422

    self_disable = await client.patch(
        f"{url}/{admin_id}", headers=admin, json={"status": "disabled"}
    )
    assert self_disable.status_code == 403
    disabled = await client.patch(f"{url}/{account_id}", headers=admin, json={"status": "disabled"})
    assert disabled.status_code == 200, disabled.text
    assert disabled.json()["status"] == "disabled"
    assert (
        await client.post(
            "/api/v1/admin/auth/login",
            headers={"Origin": "http://127.0.0.1:8080"},
            json={"email": "new-admin@example.com", "password": "secure password for admin"},
        )
    ).status_code == 401
    deleted = await client.delete(f"{url}/{account_id}", headers=admin)
    assert deleted.status_code == 204, deleted.text
    assert (await client.get(f"{url}/{account_id}", headers=admin)).status_code == 404


async def test_last_admin_cannot_be_removed(client: httpx.AsyncClient, test_app: FastAPI) -> None:
    admin_id, admin = await _admin(client, test_app)
    assert (
        await client.delete(f"/api/v1/admin/users/{admin_id}", headers=admin)
    ).status_code == 403


async def test_admin_search_filters_catalog_questions_and_quizzes(
    client: httpx.AsyncClient, test_app: FastAPI
) -> None:
    _, admin = await _admin(client, test_app)
    subject, chapter, lesson = await _catalog(client, admin)
    question = await _create_question(
        client,
        admin,
        _question_payload(subject["id"], chapter_id=chapter["id"], lesson_id=lesson["id"]),
    )
    quiz = await _create_quiz(
        client,
        admin,
        _quiz_payload(subject["id"], [question["id"]], chapter_id=chapter["id"]),
    )
    checks = [
        ("/api/v1/admin/subjects", "Math", subject["id"]),
        ("/api/v1/admin/chapters", "Algebra", chapter["id"]),
        ("/api/v1/admin/content", "Linear", lesson["id"]),
        ("/api/v1/admin/questions", "two plus", question["id"]),
        ("/api/v1/admin/quizzes", "checkpoint", quiz["id"]),
    ]
    for path, query, expected_id in checks:
        result = await client.get(path, headers=admin, params={"q": query, "limit": 1})
        assert result.status_code == 200, result.text
        assert [item["id"] for item in result.json()["items"]] == [expected_id]
        missing = await client.get(path, headers=admin, params={"q": "nonexistent phrase"})
        assert missing.status_code == 200, missing.text
        assert missing.json()["items"] == []

    draft_only = await client.get(
        "/api/v1/admin/quizzes", headers=admin, params={"publication_status": "draft"}
    )
    assert draft_only.status_code == 200
    assert draft_only.json()["items"] == []
