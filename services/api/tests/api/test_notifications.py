from __future__ import annotations

from datetime import UTC, datetime, timedelta
from uuid import uuid4

import httpx
from fastapi import FastAPI

from tests.api.test_admin_dashboard import _admin, _register
from tests.api.test_question_bank import _create_question, _question_payload
from tests.api.test_quiz_system import _create_quiz, _quiz_payload


def _campaign(
    *, audience: str = "all", group_id: str | None = None, hours: int = 0
) -> dict[str, str | None]:
    return {
        "type": "admin_announcement",
        "audience": audience,
        "group_id": group_id,
        "title_en": "Exam notice",
        "title_ar": "تنبيه الاختبار",
        "body_en": "Review chapter one.",
        "body_ar": "راجع الفصل الأول.",
        "scheduled_at": (datetime.now(UTC) + timedelta(hours=hours)).isoformat(),
    }


async def test_student_inbox_lifecycle_and_ownership(
    client: httpx.AsyncClient, test_app: FastAPI
) -> None:
    _, admin = await _admin(client, test_app)
    _, student = await _register(client, "notifications-a@example.com")
    _, other = await _register(client, "notifications-b@example.com")
    base = "/api/v1/me/notifications"
    assert (await client.get(base)).status_code == 401
    assert (
        await client.post("/api/v1/admin/notifications", headers=student, json=_campaign())
    ).status_code == 403

    for _ in range(2):
        created = await client.post("/api/v1/admin/notifications", headers=admin, json=_campaign())
        assert created.status_code == 201, created.text
    _, late_student = await _register(client, "notifications-late@example.com")
    assert (await client.get(base, headers=late_student)).json()["total"] == 0

    first = await client.get(base, headers=student, params={"locale": "ar", "limit": 1})
    assert first.status_code == 200, first.text
    assert first.json()["total"] == 2
    assert first.json()["unread_count"] == 2
    assert first.json()["items"][0]["title"] == "تنبيه الاختبار"
    notification_id = first.json()["items"][0]["id"]
    second = await client.get(base, headers=student, params={"limit": 1, "offset": 1})
    assert second.json()["total"] == 2
    assert second.json()["items"][0]["id"] != notification_id

    assert (await client.patch(f"{base}/{notification_id}/read", headers=other)).status_code == 404
    assert (await client.delete(f"{base}/{notification_id}", headers=other)).status_code == 404
    assert (
        await client.patch(f"{base}/{notification_id}/read", headers=student)
    ).status_code == 204
    assert (
        await client.patch(f"{base}/{notification_id}/read", headers=student)
    ).status_code == 204
    assert (await client.get(f"{base}/unread-count", headers=student)).json() == {"unread_count": 1}
    assert (await client.post(f"{base}/read-all", headers=student)).json() == {"unread_count": 0}
    assert (await client.delete(f"{base}/{notification_id}", headers=student)).status_code == 204
    assert (await client.delete(f"{base}/{notification_id}", headers=student)).status_code == 404
    assert (await client.get(base, headers=student)).json()["total"] == 1
    assert (await client.get(base, headers=other)).json()["total"] == 2


async def test_groups_scheduling_cancellation_and_validation(
    client: httpx.AsyncClient, test_app: FastAPI
) -> None:
    _, admin = await _admin(client, test_app)
    student_id, student = await _register(client, "notifications-group-a@example.com")
    other_id, other = await _register(client, "notifications-group-b@example.com")
    group_url = "/api/v1/admin/notification-groups"
    assert (await client.get(group_url, headers=student)).status_code == 403
    invalid = await client.post(
        group_url, headers=admin, json={"name": "Wrong", "member_ids": [str(uuid4())]}
    )
    assert invalid.status_code == 422
    group = await client.post(
        group_url, headers=admin, json={"name": "Class A", "member_ids": [student_id]}
    )
    assert group.status_code == 201, group.text
    group_id = group.json()["id"]
    assert (await client.get(group_url, headers=admin)).json()["total"] == 1
    campaign = await client.post(
        "/api/v1/admin/notifications",
        headers=admin,
        json=_campaign(audience="group", group_id=group_id, hours=1),
    )
    assert campaign.status_code == 201, campaign.text
    assert (await client.get("/api/v1/me/notifications", headers=student)).json()["total"] == 0
    assert (await client.get("/api/v1/me/notifications", headers=other)).json()["total"] == 0
    cancelled = await client.post(
        f"/api/v1/admin/notifications/{campaign.json()['id']}/cancel", headers=admin
    )
    assert cancelled.status_code == 200
    assert cancelled.json()["cancelled_at"] is not None
    assert (
        await client.post(
            f"/api/v1/admin/notifications/{campaign.json()['id']}/cancel", headers=student
        )
    ).status_code == 403

    updated = await client.put(
        group_url + "/" + group_id,
        headers=admin,
        json={"name": "Class A", "member_ids": [other_id]},
    )
    assert updated.status_code == 200, updated.text
    assert updated.json()["member_ids"] == [other_id]
    immediate = await client.post(
        "/api/v1/admin/notifications",
        headers=admin,
        json=_campaign(audience="group", group_id=group_id),
    )
    assert immediate.status_code == 201, immediate.text
    assert (await client.get("/api/v1/me/notifications", headers=student)).json()["total"] == 0
    assert (await client.get("/api/v1/me/notifications", headers=other)).json()["total"] == 1
    assert (
        await client.post(
            f"/api/v1/admin/notifications/{immediate.json()['id']}/cancel", headers=admin
        )
    ).status_code == 409

    malformed = _campaign(audience="group")
    assert (
        await client.post("/api/v1/admin/notifications", headers=admin, json=malformed)
    ).status_code == 422
    stale = _campaign()
    stale["scheduled_at"] = (datetime.now(UTC) - timedelta(days=1)).isoformat()
    assert (
        await client.post("/api/v1/admin/notifications", headers=admin, json=stale)
    ).status_code == 422


async def test_study_and_published_content_notifications_are_real_and_idempotent(
    client: httpx.AsyncClient, test_app: FastAPI
) -> None:
    _, admin = await _admin(client, test_app)
    _, student = await _register(client, "notifications-content@example.com")
    task = await client.post(
        "/api/v1/me/study-tasks",
        headers=student,
        json={
            "title": "Read algebra",
            "estimated_minutes": 30,
            "due_date": datetime.now(UTC).date().isoformat(),
        },
    )
    assert task.status_code == 201, task.text
    subjects = await client.post(
        "/api/v1/admin/subjects",
        headers=admin,
        json={"status": "published", "translations": [{"locale": "en", "name": "Mathematics"}]},
    )
    assert subjects.status_code == 201, subjects.text
    lesson = await client.post(
        "/api/v1/admin/content",
        headers=admin,
        json={
            "kind": "lesson",
            "subject_id": subjects.json()["id"],
            "status": "published",
            "translations": [{"locale": "en", "title": "Fractions", "body": "Learn fractions."}],
        },
    )
    assert lesson.status_code == 201, lesson.text
    base = "/api/v1/me/notifications"
    first = await client.get(base, headers=student)
    assert first.status_code == 200, first.text
    assert first.json()["total"] == 2
    assert {item["type"] for item in first.json()["items"]} == {"study_reminder", "new_content"}
    second = await client.get(base, headers=student)
    assert second.json()["total"] == 2
    assert (await client.get(f"{base}/unread-count", headers=student)).json()["unread_count"] == 2


async def test_first_quiz_publication_queues_one_quiz_reminder(
    client: httpx.AsyncClient, test_app: FastAPI
) -> None:
    _, admin = await _admin(client, test_app)
    _, student = await _register(client, "notifications-quiz@example.com")
    subject = await client.post(
        "/api/v1/admin/subjects",
        headers=admin,
        json={"status": "published", "translations": [{"locale": "en", "name": "Math"}]},
    )
    assert subject.status_code == 201, subject.text
    question = await _create_question(client, admin, _question_payload(subject.json()["id"]))
    quiz = await _create_quiz(client, admin, _quiz_payload(subject.json()["id"], [question["id"]]))
    assert quiz["status"] == "published"
    first = await client.get("/api/v1/me/notifications", headers=student)
    assert first.status_code == 200, first.text
    assert [item["type"] for item in first.json()["items"]] == ["quiz_reminder"]
    again = await client.get("/api/v1/me/notifications", headers=student)
    assert again.json()["total"] == 1
