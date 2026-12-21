from __future__ import annotations

import asyncio
from datetime import UTC, datetime, timedelta
from uuid import uuid4

import httpx
from fastapi import FastAPI
from sqlalchemy import select

from app.modules.catalog.models import Chapter, Subject
from app.modules.planner.models import StudySession


async def _register(client: httpx.AsyncClient, email: str) -> dict[str, object]:
    response = await client.post(
        "/api/v1/auth/register",
        json={
            "email": email,
            "display_name": "Planner Student",
            "password": "correct horse battery staple",
            "password_confirmation": "correct horse battery staple",
            "preferred_ui_locale": "en",
            "preferred_content_locale": "en",
        },
    )
    assert response.status_code == 201, response.text
    return response.json()


def _headers(account: dict[str, object]) -> dict[str, str]:
    return {"Authorization": f"Bearer {account['tokens']['access_token']}"}


def _task(due: str, **changes: object) -> dict[str, object]:
    return {
        "title": "Review fractions",
        "notes": "Pages 10–12",
        "priority": "high",
        "estimated_minutes": 45,
        "due_date": due,
        **changes,
    }


async def test_task_crud_views_dashboard_and_measured_duration(
    client: httpx.AsyncClient, test_app: FastAPI
) -> None:
    account = await _register(client, "planner@example.com")
    headers = _headers(account)
    today = datetime.now(UTC).date().isoformat()
    task = await client.post("/api/v1/me/study-tasks", headers=headers, json=_task(today))
    assert task.status_code == 201, task.text
    task_id = task.json()["id"]
    assert task.json()["status"] == "pending"

    listing = await client.get(
        "/api/v1/me/study-tasks",
        headers=headers,
        params={"today": today, "from_date": today, "to_date": today, "limit": 1},
    )
    assert listing.status_code == 200
    assert listing.json()["total"] == 1
    assert listing.json()["items"][0]["id"] == task_id

    updated = await client.put(
        f"/api/v1/me/study-tasks/{task_id}",
        headers=headers,
        json=_task(today, title="Algebra", estimated_minutes=60),
    )
    assert updated.status_code == 200
    assert updated.json()["title"] == "Algebra"

    started = await client.post(
        "/api/v1/me/study-sessions", headers=headers, json={"task_id": task_id}
    )
    assert started.status_code == 201, started.text
    session_id = started.json()["id"]
    assert (
        await client.post("/api/v1/me/study-sessions", headers=headers, json={"task_id": task_id})
    ).status_code == 409
    assert (
        await client.patch(
            f"/api/v1/me/study-tasks/{task_id}/completion",
            headers=headers,
            json={"completed": True},
        )
    ).status_code == 409
    assert (
        await client.delete(f"/api/v1/me/study-tasks/{task_id}", headers=headers)
    ).status_code == 409

    async with test_app.state.database.session_factory() as session:
        record = (await session.scalars(select(StudySession))).one()
        record.started_at = datetime.now(UTC) - timedelta(minutes=12)
        await session.commit()
    stopped = await client.post(f"/api/v1/me/study-sessions/{session_id}/stop", headers=headers)
    assert stopped.status_code == 200
    assert stopped.json()["duration_seconds"] >= 700

    completed = await client.patch(
        f"/api/v1/me/study-tasks/{task_id}/completion",
        headers=headers,
        json={"completed": True},
    )
    assert completed.status_code == 200
    assert completed.json()["completed_at"] is not None
    repeated = await client.patch(
        f"/api/v1/me/study-tasks/{task_id}/completion", headers=headers, json={"completed": True}
    )
    assert repeated.json()["completed_at"] == completed.json()["completed_at"]
    dashboard = await client.get(
        "/api/v1/me/study-planner/dashboard",
        headers=headers,
        params={"today": today, "utc_offset_minutes": 0},
    )
    assert dashboard.status_code == 200
    assert dashboard.json()["today_count"] == 0
    assert dashboard.json()["completed_count"] == 1
    assert dashboard.json()["weekly_progress_percent"] == 100
    assert dashboard.json()["weekly_study_seconds"] >= 700

    deleted = await client.delete(f"/api/v1/me/study-tasks/{task_id}", headers=headers)
    assert deleted.status_code == 204
    assert (
        await client.get(f"/api/v1/me/study-tasks/{task_id}", headers=headers)
    ).status_code == 404
    async with test_app.state.database.session_factory() as session:
        retained = (await session.scalars(select(StudySession))).one()
        assert retained.task_id is None


async def test_planner_is_private_and_validates_catalog_links(
    client: httpx.AsyncClient, test_app: FastAPI
) -> None:
    first = await _register(client, "first-planner@example.com")
    second = await _register(client, "second-planner@example.com")
    today = datetime.now(UTC).date().isoformat()
    subject_id, chapter_id, other_subject_id = uuid4(), uuid4(), uuid4()
    async with test_app.state.database.session_factory() as session:
        session.add_all(
            [
                Subject(id=subject_id, status="published", sort_order=0),
                Subject(id=other_subject_id, status="published", sort_order=1),
            ]
        )
        await session.flush()
        session.add(Chapter(id=chapter_id, subject_id=subject_id, status="published", sort_order=0))
        await session.commit()
    bad = await client.post(
        "/api/v1/me/study-tasks",
        headers=_headers(first),
        json=_task(today, subject_id=str(other_subject_id), chapter_id=str(chapter_id)),
    )
    assert bad.status_code == 422
    created = await client.post(
        "/api/v1/me/study-tasks",
        headers=_headers(first),
        json=_task(today, subject_id=str(subject_id), chapter_id=str(chapter_id)),
    )
    assert created.status_code == 201, created.text
    task_id = created.json()["id"]
    assert (
        await client.get(f"/api/v1/me/study-tasks/{task_id}", headers=_headers(second))
    ).status_code == 404
    assert (
        await client.put(
            f"/api/v1/me/study-tasks/{task_id}",
            headers=_headers(second),
            json=_task(today, title="Stolen task"),
        )
    ).status_code == 404
    assert (
        await client.patch(
            f"/api/v1/me/study-tasks/{task_id}/completion",
            headers=_headers(second),
            json={"completed": True},
        )
    ).status_code == 404
    assert (
        await client.delete(f"/api/v1/me/study-tasks/{task_id}", headers=_headers(second))
    ).status_code == 404
    assert (
        await client.post(
            "/api/v1/me/study-sessions", headers=_headers(second), json={"task_id": task_id}
        )
    ).status_code == 404
    first_session = await client.post(
        "/api/v1/me/study-sessions", headers=_headers(first), json={"task_id": task_id}
    )
    assert first_session.status_code == 201
    assert (
        await client.post(
            f"/api/v1/me/study-sessions/{first_session.json()['id']}/stop",
            headers=_headers(second),
        )
    ).status_code == 404
    assert (
        await client.get("/api/v1/me/study-planner/dashboard", params={"today": today})
    ).status_code == 401
    second_list = await client.get(
        "/api/v1/me/study-tasks",
        headers=_headers(second),
        params={"today": today, "from_date": today, "to_date": today},
    )
    assert second_list.json()["total"] == 0


async def test_overdue_weekly_range_and_pagination(client: httpx.AsyncClient) -> None:
    account = await _register(client, "schedule@example.com")
    headers = _headers(account)
    today = datetime.now(UTC).date()
    for day in (today - timedelta(days=1), today, today + timedelta(days=1)):
        response = await client.post(
            "/api/v1/me/study-tasks", headers=headers, json=_task(day.isoformat())
        )
        assert response.status_code == 201
    params = {
        "today": today.isoformat(),
        "from_date": today.isoformat(),
        "to_date": today.isoformat(),
    }
    daily = await client.get("/api/v1/me/study-tasks", headers=headers, params=params)
    assert daily.json()["total"] == 1
    overdue = await client.get(
        "/api/v1/me/study-tasks", headers=headers, params={**params, "bucket": "overdue"}
    )
    assert overdue.json()["total"] == 1
    page = await client.get(
        "/api/v1/me/study-tasks",
        headers=headers,
        params={
            **params,
            "from_date": (today - timedelta(days=1)).isoformat(),
            "to_date": (today + timedelta(days=1)).isoformat(),
            "limit": 2,
            "offset": 1,
        },
    )
    assert len(page.json()["items"]) == 2
    assert page.json()["total"] == 3
    invalid = await client.get(
        "/api/v1/me/study-tasks",
        headers=headers,
        params={**params, "to_date": (today + timedelta(days=33)).isoformat()},
    )
    assert invalid.status_code == 422


async def test_parallel_study_starts_keep_one_active_session(client: httpx.AsyncClient) -> None:
    account = await _register(client, "parallel-planner@example.com")
    headers = _headers(account)
    created = await client.post(
        "/api/v1/me/study-tasks",
        headers=headers,
        json=_task(datetime.now(UTC).date().isoformat()),
    )
    task_id = created.json()["id"]
    first, second = await asyncio.gather(
        client.post("/api/v1/me/study-sessions", headers=headers, json={"task_id": task_id}),
        client.post("/api/v1/me/study-sessions", headers=headers, json={"task_id": task_id}),
    )
    assert sorted((first.status_code, second.status_code)) == [201, 409]
