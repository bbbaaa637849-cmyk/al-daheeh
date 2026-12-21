from __future__ import annotations

from io import BytesIO
from uuid import UUID, uuid4

import httpx
from fastapi import FastAPI
from pypdf import PdfWriter

from app.modules.files.models import StoredFile
from app.modules.users.models import ADMIN_ROLE_ID, UserRole


def _bearer(token: str) -> dict[str, str]:
    return {"Authorization": f"Bearer {token}"}


async def _register(client: httpx.AsyncClient, email: str) -> dict[str, object]:
    response = await client.post(
        "/api/v1/auth/register",
        json={
            "email": email,
            "display_name": "Phase Four Reader",
            "password": "correct horse battery staple",
            "password_confirmation": "correct horse battery staple",
            "preferred_ui_locale": "en",
            "preferred_content_locale": "en",
        },
    )
    assert response.status_code == 201, response.text
    return response.json()


async def _admin(
    client: httpx.AsyncClient, app: FastAPI, email: str = "phase4-admin@example.com"
) -> dict[str, str]:
    authenticated = await _register(client, email)
    user_id = UUID(authenticated["user"]["id"])
    async with app.state.database.session_factory() as session:
        session.add(UserRole(user_id=user_id, role_id=ADMIN_ROLE_ID))
        await session.commit()
    return _bearer(authenticated["tokens"]["access_token"])


def _pdf_bytes(page_count: int = 3) -> bytes:
    output = BytesIO()
    writer = PdfWriter()
    for _ in range(page_count):
        writer.add_blank_page(width=300, height=400)
    writer.write(output)
    return output.getvalue()


async def _create_book(
    client: httpx.AsyncClient,
    app: FastAPI,
    *,
    status: str = "published",
    admin_email: str = "phase4-admin@example.com",
) -> tuple[dict[str, object], dict[str, object]]:
    headers = await _admin(client, app, email=admin_email)
    subject_response = await client.post(
        "/api/v1/admin/subjects",
        headers=headers,
        json={
            "status": "published",
            "translations": [{"locale": "en", "name": "Reading"}],
        },
    )
    assert subject_response.status_code == 201, subject_response.text
    book_response = await client.post(
        "/api/v1/admin/content",
        headers=headers,
        json={
            "kind": "book",
            "subject_id": subject_response.json()["id"],
            "status": "draft",
            "translations": [{"locale": "en", "title": "Reader test book"}],
        },
    )
    assert book_response.status_code == 201, book_response.text
    book = book_response.json()
    file_response = await client.post(
        f"/api/v1/admin/content/{book['id']}/files",
        headers=headers,
        files={"file": ("reader.pdf", _pdf_bytes(), "application/pdf")},
        data={"locale": "en", "purpose": "primary_pdf", "sort_order": "0"},
    )
    assert file_response.status_code == 201, file_response.text
    if status == "published":
        publish_response = await client.patch(
            f"/api/v1/admin/content/{book['id']}",
            headers=headers,
            json={"status": "published"},
        )
        assert publish_response.status_code == 200, publish_response.text
    return book, file_response.json()


async def test_reading_progress_persists_and_is_isolated_per_user(
    client: httpx.AsyncClient, test_app: FastAPI
) -> None:
    _book, document = await _create_book(client, test_app)
    first = await _register(client, "reader-one@example.com")
    second = await _register(client, "reader-two@example.com")
    first_headers = _bearer(first["tokens"]["access_token"])
    second_headers = _bearer(second["tokens"]["access_token"])
    route = f"/api/v1/me/reading/{document['association_id']}/progress"

    initial = await client.get(route, headers=first_headers)
    saved = await client.put(route, headers=first_headers, json={"current_page": 2})
    moved_back = await client.put(route, headers=first_headers, json={"current_page": 1})
    restored = await client.get(route, headers=first_headers)
    isolated = await client.get(route, headers=second_headers)

    assert initial.json()["progress_percentage"] == 0
    assert saved.json()["progress_percentage"] == 66.67
    assert moved_back.json()["last_page"] == 1
    assert moved_back.json()["furthest_page"] == 2
    assert restored.json()["furthest_page"] == 2
    assert isolated.json()["furthest_page"] == 0


async def test_page_bookmarks_are_idempotent_persistent_and_removable(
    client: httpx.AsyncClient, test_app: FastAPI
) -> None:
    _book, document = await _create_book(client, test_app)
    student = await _register(client, "bookmark-reader@example.com")
    headers = _bearer(student["tokens"]["access_token"])
    route = f"/api/v1/me/reading/{document['association_id']}/bookmarks"

    first = await client.put(f"{route}/1", headers=headers)
    duplicate = await client.put(f"{route}/1", headers=headers)
    third = await client.put(f"{route}/3", headers=headers)
    listed = await client.get(route, headers=headers)
    removed = await client.delete(f"{route}/1", headers=headers)
    remaining = await client.get(route, headers=headers)

    assert first.status_code == 201
    assert duplicate.status_code == 201
    assert duplicate.json()["id"] == first.json()["id"]
    assert third.status_code == 201
    assert [item["page_number"] for item in listed.json()["items"]] == [1, 3]
    assert removed.status_code == 204
    assert [item["page_number"] for item in remaining.json()["items"]] == [3]


async def test_reading_routes_validate_auth_visibility_pages_and_missing_files(
    client: httpx.AsyncClient, test_app: FastAPI
) -> None:
    _book, published = await _create_book(client, test_app)
    student = await _register(client, "secure-reader@example.com")
    headers = _bearer(student["tokens"]["access_token"])
    progress = f"/api/v1/me/reading/{published['association_id']}/progress"

    unauthenticated = await client.get(progress)
    invalid_page = await client.put(progress, headers=headers, json={"current_page": 4})
    missing_state = await client.get(f"/api/v1/me/reading/{uuid4()}/progress", headers=headers)
    missing_file = await client.get(f"/api/v1/files/{uuid4()}/content", headers=headers)

    assert unauthenticated.status_code == 401
    assert invalid_page.status_code == 422
    assert invalid_page.json()["code"] == "invalid_page_number"
    assert missing_state.status_code == 404
    assert missing_file.status_code == 404


async def test_students_cannot_read_state_or_bytes_for_unpublished_documents(
    client: httpx.AsyncClient, test_app: FastAPI
) -> None:
    _book, document = await _create_book(client, test_app, status="draft")
    student = await _register(client, "draft-reader@example.com")
    headers = _bearer(student["tokens"]["access_token"])

    state = await client.get(
        f"/api/v1/me/reading/{document['association_id']}/progress", headers=headers
    )
    download = await client.get(f"/api/v1/files/{document['file_id']}/content", headers=headers)

    assert state.status_code == 404
    assert download.status_code == 404


async def test_missing_local_pdf_is_rejected_by_download_and_reading_state(
    client: httpx.AsyncClient, test_app: FastAPI
) -> None:
    _book, document = await _create_book(client, test_app)
    student = await _register(client, "missing-file-reader@example.com")
    headers = _bearer(student["tokens"]["access_token"])
    async with test_app.state.database.session_factory() as session:
        stored = await session.get(StoredFile, UUID(document["file_id"]))
        assert stored is not None
        await test_app.state.storage.delete(stored.storage_key)

    state = await client.get(
        f"/api/v1/me/reading/{document['association_id']}/progress", headers=headers
    )
    download = await client.get(f"/api/v1/files/{document['file_id']}/content", headers=headers)

    assert state.status_code == 404
    assert download.status_code == 404


async def test_offline_reading_sync_merges_progress_bookmarks_and_is_idempotent(
    client: httpx.AsyncClient, test_app: FastAPI
) -> None:
    _book, document = await _create_book(client, test_app)
    student = await _register(client, "offline-sync@example.com")
    other = await _register(client, "offline-sync-other@example.com")
    headers = _bearer(student["tokens"]["access_token"])
    other_headers = _bearer(other["tokens"]["access_token"])
    sync_route = f"/api/v1/me/reading/{document['association_id']}/sync"

    # Server already has progress on page 2.
    initial = await client.put(
        f"/api/v1/me/reading/{document['association_id']}/progress",
        headers=headers,
        json={"current_page": 2},
    )
    assert initial.status_code == 200

    # Stale client timestamp should keep server's last_page (2) while merging monotonic furthest (3)
    # and applying ordered bookmark operations.
    mutation_id = str(uuid4())
    first_sync = await client.post(
        sync_route,
        headers=headers,
        json={
            "client_mutation_id": mutation_id,
            "last_page": 1,
            "furthest_page": 3,
            "client_updated_at": "2020-01-01T00:00:00Z",
            "bookmark_operations": [
                {
                    "page_number": 1,
                    "action": "add",
                    "client_timestamp": "2026-12-01T10:00:00Z",
                },
                {
                    "page_number": 3,
                    "action": "add",
                    "client_timestamp": "2026-12-01T10:01:00Z",
                },
                {
                    "page_number": 1,
                    "action": "remove",
                    "client_timestamp": "2026-12-01T10:02:00Z",
                },
            ],
        },
    )
    assert first_sync.status_code == 200, first_sync.text
    payload = first_sync.json()
    assert payload["applied"] is True
    assert payload["progress"]["last_page"] == 2
    assert payload["progress"]["furthest_page"] == 3
    assert [item["page_number"] for item in payload["bookmarks"]] == [3]

    # Duplicate retry with the same client_mutation_id is idempotent and returns applied=False.
    retry = await client.post(
        sync_route,
        headers=headers,
        json={
            "client_mutation_id": mutation_id,
            "last_page": 1,
            "furthest_page": 3,
            "client_updated_at": "2099-01-01T00:00:00Z",
            "bookmark_operations": [
                {
                    "page_number": 3,
                    "action": "remove",
                    "client_timestamp": "2026-12-01T10:05:00Z",
                },
            ],
        },
    )
    assert retry.status_code == 200, retry.text
    assert retry.json()["applied"] is False
    assert [item["page_number"] for item in retry.json()["bookmarks"]] == [3]

    # Newer client timestamp updates last_page without regressing furthest_page.
    newer_sync = await client.post(
        sync_route,
        headers=headers,
        json={
            "client_mutation_id": str(uuid4()),
            "last_page": 1,
            "client_updated_at": "2099-01-01T00:00:00Z",
            "bookmark_operations": [],
        },
    )
    assert newer_sync.status_code == 200, newer_sync.text
    assert newer_sync.json()["applied"] is True
    assert newer_sync.json()["progress"]["last_page"] == 1
    assert newer_sync.json()["progress"]["furthest_page"] == 3

    # Isolation: another user still has zero progress and no bookmarks.
    other_state = await client.get(
        f"/api/v1/me/reading/{document['association_id']}/progress", headers=other_headers
    )
    assert other_state.json()["furthest_page"] == 0


async def test_offline_reading_sync_rejects_invalid_pages_and_unpublished_docs(
    client: httpx.AsyncClient, test_app: FastAPI
) -> None:
    _book, published = await _create_book(
        client, test_app, admin_email="phase4-admin-pub@example.com"
    )
    _draft_book, draft = await _create_book(
        client, test_app, status="draft", admin_email="phase4-admin-draft@example.com"
    )
    student = await _register(client, "offline-sync-guard@example.com")
    headers = _bearer(student["tokens"]["access_token"])

    invalid_page = await client.post(
        f"/api/v1/me/reading/{published['association_id']}/sync",
        headers=headers,
        json={
            "client_mutation_id": str(uuid4()),
            "furthest_page": 99,
            "bookmark_operations": [],
        },
    )
    unpublished = await client.post(
        f"/api/v1/me/reading/{draft['association_id']}/sync",
        headers=headers,
        json={
            "client_mutation_id": str(uuid4()),
            "last_page": 1,
            "bookmark_operations": [],
        },
    )

    assert invalid_page.status_code == 422
    assert invalid_page.json()["code"] == "invalid_page_number"
    assert unpublished.status_code == 404
