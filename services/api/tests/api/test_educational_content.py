from __future__ import annotations

from io import BytesIO
from uuid import UUID

import httpx
from fastapi import FastAPI
from pypdf import PdfWriter

from app.modules.users.models import ADMIN_ROLE_ID, UserRole

REGISTRATION = {
    "email": "student@example.com",
    "display_name": "Test Student",
    "password": "correct horse battery staple",
    "password_confirmation": "correct horse battery staple",
    "preferred_ui_locale": "en",
    "preferred_content_locale": "ar",
}


async def register(client: httpx.AsyncClient) -> dict[str, object]:
    response = await client.post("/api/v1/auth/register", json=REGISTRATION)
    assert response.status_code == 201, response.text
    return response.json()


def bearer(access_token: str) -> dict[str, str]:
    return {"Authorization": f"Bearer {access_token}"}


async def _admin(client: httpx.AsyncClient, app: FastAPI) -> tuple[dict[str, str], UUID]:
    authenticated = await register(client)
    user_id = UUID(authenticated["user"]["id"])
    async with app.state.database.session_factory() as session:
        session.add(UserRole(user_id=user_id, role_id=ADMIN_ROLE_ID))
        await session.commit()
    return bearer(authenticated["tokens"]["access_token"]), user_id


async def _subject(
    client: httpx.AsyncClient,
    headers: dict[str, str],
    *,
    status: str = "published",
    sort_order: int = 1,
) -> dict[str, object]:
    response = await client.post(
        "/api/v1/admin/subjects",
        headers=headers,
        json={
            "status": status,
            "sort_order": sort_order,
            "translations": [
                {"locale": "en", "name": "Mathematics", "description": "Learn maths"},
                {"locale": "ar", "name": "الرياضيات", "description": "تعلم الرياضيات"},
            ],
        },
    )
    assert response.status_code == 201, response.text
    return response.json()


async def _category(client: httpx.AsyncClient, headers: dict[str, str]) -> dict[str, object]:
    response = await client.post(
        "/api/v1/admin/categories",
        headers=headers,
        json={
            "status": "published",
            "translations": [
                {"locale": "en", "name": "Secondary school"},
                {"locale": "ar", "name": "المرحلة الثانوية"},
            ],
        },
    )
    assert response.status_code == 201, response.text
    return response.json()


async def _chapter(
    client: httpx.AsyncClient, headers: dict[str, str], subject_id: str
) -> dict[str, object]:
    response = await client.post(
        "/api/v1/admin/chapters",
        headers=headers,
        json={
            "subject_id": subject_id,
            "status": "published",
            "translations": [
                {"locale": "en", "name": "Algebra"},
                {"locale": "ar", "name": "الجبر"},
            ],
        },
    )
    assert response.status_code == 201, response.text
    return response.json()


async def _content(
    client: httpx.AsyncClient,
    headers: dict[str, str],
    *,
    kind: str,
    subject_id: str,
    chapter_id: str | None = None,
    category_id: str | None = None,
    status: str = "published",
    title: str = "Linear equations",
) -> dict[str, object]:
    payload: dict[str, object] = {
        "kind": kind,
        "subject_id": subject_id,
        "chapter_id": chapter_id,
        "category_id": category_id,
        "status": status,
        "translations": [
            {
                "locale": "en",
                "title": title,
                "description": "A focused educational item",
                "body": None if kind == "book" else "Real educational text.",
            },
            {
                "locale": "ar",
                "title": "المعادلات الخطية",
                "description": "محتوى تعليمي حقيقي",
                "body": None if kind == "book" else "نص تعليمي حقيقي.",
            },
        ],
    }
    response = await client.post("/api/v1/admin/content", headers=headers, json=payload)
    assert response.status_code == 201, response.text
    return response.json()


def _pdf_bytes(*, width: float = 300) -> bytes:
    output = BytesIO()
    writer = PdfWriter()
    writer.add_blank_page(width=width, height=400)
    writer.write(output)
    return output.getvalue()


async def test_students_cannot_access_admin_content_routes(
    client: httpx.AsyncClient,
) -> None:
    student = await register(client)
    headers = bearer(student["tokens"]["access_token"])

    response = await client.post(
        "/api/v1/admin/subjects",
        headers=headers,
        json={"translations": [{"locale": "en", "name": "Forbidden subject"}]},
    )

    assert response.status_code == 403
    assert response.json()["code"] == "forbidden"


async def test_admin_web_auth_uses_http_only_cookie_and_checks_origin(
    client: httpx.AsyncClient, test_app: FastAPI
) -> None:
    await _admin(client, test_app)
    allowed_origin = {"Origin": "http://127.0.0.1:8080"}

    rejected = await client.post(
        "/api/v1/admin/auth/login",
        headers={"Origin": "http://untrusted.example"},
        json={"email": REGISTRATION["email"], "password": REGISTRATION["password"]},
    )
    login = await client.post(
        "/api/v1/admin/auth/login",
        headers=allowed_origin,
        json={"email": REGISTRATION["email"], "password": REGISTRATION["password"]},
    )

    assert rejected.status_code == 403
    assert login.status_code == 200, login.text
    assert "refresh_token" not in login.json()
    assert set(login.json()["user"]["roles"]) == {"student", "admin"}
    cookie = login.headers["set-cookie"]
    assert "HttpOnly" in cookie
    assert "SameSite=strict" in cookie

    refreshed = await client.post("/api/v1/admin/auth/refresh", headers=allowed_origin)
    assert refreshed.status_code == 200, refreshed.text
    logout = await client.post(
        "/api/v1/admin/auth/logout",
        headers={**allowed_origin, **bearer(refreshed.json()["access_token"])},
    )
    assert logout.status_code == 204


async def test_subject_crud_localization_publication_and_pagination(
    client: httpx.AsyncClient, test_app: FastAPI
) -> None:
    headers, _ = await _admin(client, test_app)
    first = await _subject(client, headers, sort_order=10)
    second = await _subject(client, headers, sort_order=20)

    english = await client.get("/api/v1/subjects?locale=en&limit=1", headers=headers)
    arabic = await client.get("/api/v1/subjects?locale=ar", headers=headers)
    assert english.status_code == 200
    assert english.json()["items"][0]["name"] == "Mathematics"
    assert english.json()["next_cursor"] is not None
    next_page = await client.get(
        "/api/v1/subjects",
        headers=headers,
        params={"locale": "en", "limit": 1, "cursor": english.json()["next_cursor"]},
    )
    assert next_page.status_code == 200
    assert next_page.json()["items"][0]["id"] == second["id"]
    assert arabic.json()["items"][0]["name"] == "الرياضيات"

    updated = await client.patch(
        f"/api/v1/admin/subjects/{first['id']}",
        headers=headers,
        json={
            "translations": [
                {"locale": "en", "name": "Advanced Mathematics"},
                {"locale": "ar", "name": "الرياضيات المتقدمة"},
            ]
        },
    )
    assert updated.status_code == 200
    assert updated.json()["translations"][0]["name"] == "الرياضيات المتقدمة"

    deleted = await client.delete(f"/api/v1/admin/subjects/{first['id']}", headers=headers)
    hidden = await client.get(f"/api/v1/subjects/{first['id']}", headers=headers)
    assert deleted.status_code == 204
    assert hidden.status_code == 404


async def test_hierarchy_search_filters_favorites_and_recent_are_real(
    client: httpx.AsyncClient, test_app: FastAPI
) -> None:
    admin_headers, _ = await _admin(client, test_app)
    subject = await _subject(client, admin_headers)
    category = await _category(client, admin_headers)
    chapter = await _chapter(client, admin_headers, str(subject["id"]))
    lesson = await _content(
        client,
        admin_headers,
        kind="lesson",
        subject_id=str(subject["id"]),
        chapter_id=str(chapter["id"]),
        category_id=str(category["id"]),
    )
    summary = await _content(
        client,
        admin_headers,
        kind="summary",
        subject_id=str(subject["id"]),
        category_id=str(category["id"]),
        title="Revision summary",
    )

    chapters = await client.get(
        f"/api/v1/subjects/{subject['id']}/chapters?locale=ar", headers=admin_headers
    )
    lessons = await client.get(
        f"/api/v1/chapters/{chapter['id']}/lessons?locale=en", headers=admin_headers
    )
    search = await client.get(
        f"/api/v1/content?q=Revision&category_id={category['id']}", headers=admin_headers
    )
    assert chapters.json()["items"][0]["name"] == "الجبر"
    assert lessons.json()["items"][0]["id"] == lesson["id"]
    assert [item["id"] for item in search.json()["items"]] == [summary["id"]]

    favorite = await client.put(f"/api/v1/me/favorites/{summary['id']}", headers=admin_headers)
    unsupported = await client.put(f"/api/v1/me/favorites/{lesson['id']}", headers=admin_headers)
    detail = await client.get(f"/api/v1/content/{summary['id']}", headers=admin_headers)
    favorites = await client.get("/api/v1/me/favorites", headers=admin_headers)
    recent = await client.get("/api/v1/me/recent-content", headers=admin_headers)
    assert favorite.status_code == 204
    assert unsupported.status_code == 422
    assert detail.json()["is_favorite"] is True
    assert [item["id"] for item in favorites.json()["items"]] == [summary["id"]]
    assert recent.json()["items"][0]["id"] == summary["id"]

    second_registration = dict(REGISTRATION, email="second@example.com")
    second = await client.post("/api/v1/auth/register", json=second_registration)
    second_headers = bearer(second.json()["tokens"]["access_token"])
    isolated = await client.get("/api/v1/me/favorites", headers=second_headers)
    assert isolated.json()["items"] == []


async def test_pdf_upload_validation_replace_range_and_safe_delete(
    client: httpx.AsyncClient, test_app: FastAPI
) -> None:
    headers, _ = await _admin(client, test_app)
    subject = await _subject(client, headers)
    book = await _content(
        client,
        headers,
        kind="book",
        subject_id=str(subject["id"]),
        status="draft",
        title="Algebra book",
    )

    invalid = await client.post(
        f"/api/v1/admin/content/{book['id']}/files",
        headers=headers,
        files={"file": ("fake.pdf", b"not a pdf", "application/pdf")},
        data={"locale": "en", "purpose": "primary_pdf", "sort_order": "0"},
    )
    wrong_mime = await client.post(
        f"/api/v1/admin/content/{book['id']}/files",
        headers=headers,
        files={"file": ("book.pdf", _pdf_bytes(), "text/plain")},
    )
    assert invalid.status_code == 422
    assert invalid.json()["code"] in {"malformed_pdf", "invalid_pdf_signature"}
    assert wrong_mime.status_code == 422
    assert wrong_mime.json()["code"] == "invalid_pdf_mime"

    uploaded = await client.post(
        f"/api/v1/admin/content/{book['id']}/files",
        headers=headers,
        files={"file": ("book.pdf", _pdf_bytes(), "application/pdf")},
        data={"locale": "en", "purpose": "primary_pdf", "sort_order": "0"},
    )
    assert uploaded.status_code == 201, uploaded.text
    file_info = uploaded.json()
    assert file_info["page_count"] == 1
    assert file_info["text_available"] is False

    conflicting = await client.post(
        f"/api/v1/admin/content/{book['id']}/files",
        headers=headers,
        files={"file": ("second.pdf", _pdf_bytes(width=301), "application/pdf")},
        data={"locale": "en", "purpose": "primary_pdf", "sort_order": "0"},
    )
    object_files = list((test_app.state.settings.resolved_storage_root / "objects").rglob("*"))
    assert conflicting.status_code == 409
    assert len([path for path in object_files if path.is_file()]) == 1

    published = await client.patch(
        f"/api/v1/admin/content/{book['id']}", headers=headers, json={"status": "published"}
    )
    ranged = await client.get(
        f"/api/v1/files/{file_info['file_id']}/content",
        headers={**headers, "Range": "bytes=0-7"},
    )
    assert published.status_code == 200
    assert ranged.status_code == 206
    assert ranged.content.startswith(b"%PDF-")
    assert ranged.headers["content-range"].startswith("bytes 0-7/")

    replaced = await client.put(
        f"/api/v1/admin/content/{book['id']}/files/{file_info['association_id']}",
        headers=headers,
        files={"file": ("replacement.pdf", _pdf_bytes(width=302), "application/pdf")},
    )
    assert replaced.status_code == 200

    protected = await client.delete(
        f"/api/v1/admin/content/{book['id']}/files/{file_info['association_id']}",
        headers=headers,
    )
    unpublished = await client.patch(
        f"/api/v1/admin/content/{book['id']}", headers=headers, json={"status": "draft"}
    )
    deleted = await client.delete(
        f"/api/v1/admin/content/{book['id']}/files/{file_info['association_id']}",
        headers=headers,
    )
    missing = await client.get(f"/api/v1/files/{file_info['file_id']}/content", headers=headers)
    assert protected.status_code == 422
    assert protected.json()["code"] == "published_content_file_required"
    assert unpublished.status_code == 200
    assert deleted.status_code == 204
    assert missing.status_code == 404
