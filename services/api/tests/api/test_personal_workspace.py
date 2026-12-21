from __future__ import annotations

from io import BytesIO
from uuid import UUID, uuid4

import httpx
from fastapi import FastAPI
from pypdf import PdfWriter
from sqlalchemy import event

from app.modules.users.models import ADMIN_ROLE_ID, UserRole


async def _register(client: httpx.AsyncClient, email: str) -> dict[str, str]:
    response = await client.post(
        "/api/v1/auth/register",
        json={
            "email": email,
            "display_name": "Workspace Student",
            "password": "correct horse battery staple",
            "password_confirmation": "correct horse battery staple",
            "preferred_ui_locale": "en",
            "preferred_content_locale": "en",
        },
    )
    assert response.status_code == 201, response.text
    data = response.json()
    return {
        "id": data["user"]["id"],
        "Authorization": f"Bearer {data['tokens']['access_token']}",
    }


def _headers(user: dict[str, str]) -> dict[str, str]:
    return {"Authorization": user["Authorization"]}


async def _admin(client: httpx.AsyncClient, app: FastAPI) -> dict[str, str]:
    user = await _register(client, "workspace-admin@example.com")
    async with app.state.database.session_factory() as session:
        session.add(UserRole(user_id=UUID(user["id"]), role_id=ADMIN_ROLE_ID))
        await session.commit()
    return _headers(user)


async def _subject(client: httpx.AsyncClient, headers: dict[str, str]) -> str:
    response = await client.post(
        "/api/v1/admin/subjects",
        headers=headers,
        json={"status": "published", "translations": [{"locale": "en", "name": "Math"}]},
    )
    assert response.status_code == 201, response.text
    return response.json()["id"]


async def _book(
    client: httpx.AsyncClient, headers: dict[str, str], subject_id: str
) -> tuple[str, str]:
    response = await client.post(
        "/api/v1/admin/content",
        headers=headers,
        json={
            "kind": "book",
            "subject_id": subject_id,
            "status": "draft",
            "translations": [{"locale": "en", "title": "Algebra book"}],
        },
    )
    assert response.status_code == 201, response.text
    content_id = response.json()["id"]
    writer = PdfWriter()
    writer.add_blank_page(width=300, height=400)
    writer.add_blank_page(width=300, height=400)
    stream = BytesIO()
    writer.write(stream)
    file_response = await client.post(
        f"/api/v1/admin/content/{content_id}/files",
        headers=headers,
        files={"file": ("notes.pdf", stream.getvalue(), "application/pdf")},
        data={"locale": "en", "purpose": "primary_pdf", "sort_order": "0"},
    )
    assert file_response.status_code == 201, file_response.text
    published = await client.patch(
        f"/api/v1/admin/content/{content_id}",
        headers=headers,
        json={"status": "published"},
    )
    assert published.status_code == 200, published.text
    return content_id, file_response.json()["association_id"]


async def _question(
    client: httpx.AsyncClient,
    headers: dict[str, str],
    subject_id: str,
    text: str,
    *,
    status: str = "published",
) -> str:
    response = await client.post(
        "/api/v1/admin/questions",
        headers=headers,
        json={
            "subject_id": subject_id,
            "difficulty": "easy",
            "question_type": "true_false",
            "translations": [
                {"locale": "en", "question_text": text, "explanation": "Because it is."}
            ],
            "correct_answer": True,
            "marks": 1,
            "status": status,
        },
    )
    assert response.status_code == 201, response.text
    return response.json()["id"]


async def test_notes_search_pagination_update_delete_and_ownership(
    client: httpx.AsyncClient,
) -> None:
    owner = _headers(await _register(client, "workspace-owner@example.com"))
    other = _headers(await _register(client, "workspace-other@example.com"))
    route = "/api/v1/me/notes"
    assert (await client.get(route)).status_code == 401
    first = await client.post(route, headers=owner, json={"title": "First", "body": "algebra"})
    second = await client.post(route, headers=owner, json={"title": "Second", "body": "geometry"})
    assert first.status_code == second.status_code == 201
    note_id = first.json()["id"]
    page = await client.get(route, headers=owner, params={"limit": 1})
    assert page.status_code == 200
    assert len(page.json()["items"]) == 1
    assert page.json()["next_cursor"]
    next_page = await client.get(
        route, headers=owner, params={"limit": 1, "cursor": page.json()["next_cursor"]}
    )
    assert {row["id"] for row in page.json()["items"] + next_page.json()["items"]} == {
        first.json()["id"],
        second.json()["id"],
    }
    found = await client.get(route, headers=owner, params={"q": "ALGEBRA"})
    assert [row["id"] for row in found.json()["items"]] == [note_id]
    assert (await client.get(route, headers=other)).json()["items"] == []
    assert (await client.get(f"{route}/{note_id}", headers=other)).status_code == 404
    assert (
        await client.put(
            f"{route}/{note_id}",
            headers=other,
            json={"title": "Stolen", "body": "No"},
        )
    ).status_code == 404
    assert (await client.delete(f"{route}/{note_id}", headers=other)).status_code == 404
    updated = await client.put(
        f"{route}/{note_id}",
        headers=owner,
        json={"title": "Edited", "body": "New body"},
    )
    assert updated.status_code == 200
    assert updated.json()["title"] == "Edited"
    assert (await client.delete(f"{route}/{note_id}", headers=owner)).status_code == 204
    assert (await client.get(f"{route}/{note_id}", headers=owner)).status_code == 404


async def test_note_pdf_attachment_and_bookmarks_are_private(
    client: httpx.AsyncClient, test_app: FastAPI
) -> None:
    admin = await _admin(client, test_app)
    content_id, file_id = await _book(client, admin, await _subject(client, admin))
    owner = _headers(await _register(client, "workspace-reader@example.com"))
    other = _headers(await _register(client, "workspace-reader2@example.com"))
    route = "/api/v1/me/notes"
    attached = await client.post(
        route,
        headers=owner,
        json={
            "title": "Page note",
            "body": "Remember this proof",
            "content_id": content_id,
            "content_file_id": file_id,
            "page_number": 2,
        },
    )
    assert attached.status_code == 201, attached.text
    assert attached.json()["page_number"] == 2
    assert (
        await client.post(
            route,
            headers=owner,
            json={"title": "Bad", "body": "Outside", "content_file_id": file_id, "page_number": 3},
        )
    ).status_code == 422
    mismatch = await client.post(
        route,
        headers=owner,
        json={
            "title": "Bad",
            "body": "Mismatch",
            "content_id": str(uuid4()),
            "content_file_id": file_id,
            "page_number": 1,
        },
    )
    assert mismatch.status_code == 422
    assert mismatch.json()["code"] == "note_file_content_mismatch"
    bookmarks = f"/api/v1/me/reading/{file_id}/bookmarks"
    assert (await client.put(f"{bookmarks}/2", headers=owner)).status_code == 201
    assert (await client.put(f"{bookmarks}/1", headers=owner)).status_code == 201
    own = await client.get("/api/v1/me/bookmarks", headers=owner)
    assert own.status_code == 200
    assert {item["content_id"] for item in own.json()["items"]} == {content_id}
    assert {item["content_title"] for item in own.json()["items"]} == {"Algebra book"}
    page = await client.get("/api/v1/me/bookmarks", headers=owner, params={"limit": 1})
    assert len(page.json()["items"]) == 1
    assert page.json()["next_cursor"]
    next_page = await client.get(
        "/api/v1/me/bookmarks",
        headers=owner,
        params={"limit": 1, "cursor": page.json()["next_cursor"]},
    )
    assert {item["page_number"] for item in page.json()["items"] + next_page.json()["items"]} == {
        1,
        2,
    }
    assert (await client.get("/api/v1/me/bookmarks", headers=other)).json()["items"] == []
    assert (await client.get(route, headers=owner, params={"content_id": content_id})).json()[
        "items"
    ][0]["id"] == attached.json()["id"]


async def test_bookmark_page_query_count_does_not_grow_per_document(
    client: httpx.AsyncClient, test_app: FastAPI
) -> None:
    admin = await _admin(client, test_app)
    subject_id = await _subject(client, admin)
    first_content_id, first_file_id = await _book(client, admin, subject_id)
    second_content_id, second_file_id = await _book(client, admin, subject_id)
    owner = _headers(await _register(client, "bookmark-performance@example.com"))

    async def count_page_queries() -> int:
        count = 0

        def record_query(*_args: object) -> None:
            nonlocal count
            count += 1

        engine = test_app.state.database.engine.sync_engine
        event.listen(engine, "before_cursor_execute", record_query)
        try:
            response = await client.get("/api/v1/me/bookmarks", headers=owner)
            assert response.status_code == 200
        finally:
            event.remove(engine, "before_cursor_execute", record_query)
        return count

    assert (
        await client.put(f"/api/v1/me/reading/{first_file_id}/bookmarks/1", headers=owner)
    ).status_code == 201
    one_bookmark_queries = await count_page_queries()
    assert (
        await client.put(f"/api/v1/me/reading/{second_file_id}/bookmarks/1", headers=owner)
    ).status_code == 201
    two_bookmark_queries = await count_page_queries()
    assert two_bookmark_queries <= one_bookmark_queries + 1, (
        f"one={one_bookmark_queries}, two={two_bookmark_queries}"
    )
    unpublished = await client.patch(
        f"/api/v1/admin/content/{second_content_id}",
        headers=admin,
        json={"status": "draft"},
    )
    assert unpublished.status_code == 200
    visible = await client.get("/api/v1/me/bookmarks", headers=owner)
    assert [item["content_id"] for item in visible.json()["items"]] == [first_content_id]


async def test_saved_questions_are_private_searchable_and_hide_answer_keys(
    client: httpx.AsyncClient, test_app: FastAPI
) -> None:
    admin = await _admin(client, test_app)
    subject_id = await _subject(client, admin)
    first = await _question(client, admin, subject_id, "Is algebra useful?")
    second = await _question(client, admin, subject_id, "Is geometry useful?")
    owner = _headers(await _register(client, "saved-owner@example.com"))
    other = _headers(await _register(client, "saved-other@example.com"))
    route = "/api/v1/me/saved-questions"
    assert (await client.put(f"{route}/{first}")).status_code == 401
    assert (await client.put(f"{route}/{first}", headers=owner)).status_code == 204
    assert (await client.put(f"{route}/{first}", headers=owner)).status_code == 204
    assert (await client.put(f"{route}/{second}", headers=owner)).status_code == 204
    page = await client.get(route, headers=owner, params={"limit": 1})
    assert page.status_code == 200
    assert len(page.json()["items"]) == 1
    assert page.json()["next_cursor"]
    assert "correct_answer" not in page.text
    assert "explanation" not in page.text
    filtered = await client.get(route, headers=owner, params={"q": "geometry"})
    assert [row["id"] for row in filtered.json()["items"]] == [second]
    assert (await client.get(route, headers=other)).json()["items"] == []
    assert (await client.delete(f"{route}/{first}", headers=other)).status_code == 204
    assert len((await client.get(route, headers=owner)).json()["items"]) == 2
    assert (await client.delete(f"{route}/{first}", headers=owner)).status_code == 204
    assert len((await client.get(route, headers=owner)).json()["items"]) == 1
    assert (await client.put(f"{route}/{uuid4()}", headers=owner)).status_code == 404
    draft = await _question(client, admin, subject_id, "Not published", status="draft")
    assert (await client.put(f"{route}/{draft}", headers=owner)).status_code == 404


async def test_saved_books_summaries_and_recent_content_filter_search_and_paginate(
    client: httpx.AsyncClient, test_app: FastAPI
) -> None:
    admin = await _admin(client, test_app)
    subject_id = await _subject(client, admin)
    book_id, _ = await _book(client, admin, subject_id)
    summary_response = await client.post(
        "/api/v1/admin/content",
        headers=admin,
        json={
            "kind": "summary",
            "subject_id": subject_id,
            "status": "published",
            "translations": [
                {"locale": "en", "title": "Geometry summary", "body": "Angles and shapes."}
            ],
        },
    )
    assert summary_response.status_code == 201, summary_response.text
    summary_id = summary_response.json()["id"]
    owner = _headers(await _register(client, "saved-content-owner@example.com"))
    other = _headers(await _register(client, "saved-content-other@example.com"))
    for content_id in (book_id, summary_id):
        assert (
            await client.put(f"/api/v1/me/favorites/{content_id}", headers=owner)
        ).status_code == 204
        assert (await client.get(f"/api/v1/content/{content_id}", headers=owner)).status_code == 200
    favorites = await client.get("/api/v1/me/favorites", headers=owner, params={"limit": 1})
    assert favorites.status_code == 200
    assert len(favorites.json()["items"]) == 1
    assert favorites.json()["next_cursor"]
    books = await client.get("/api/v1/me/favorites", headers=owner, params={"kind": "book"})
    summaries = await client.get(
        "/api/v1/me/favorites",
        headers=owner,
        params={"kind": "summary", "q": "GEOMETRY"},
    )
    assert [row["id"] for row in books.json()["items"]] == [book_id]
    assert [row["id"] for row in summaries.json()["items"]] == [summary_id]
    recent = await client.get("/api/v1/me/recent-content", headers=owner, params={"limit": 1})
    assert len(recent.json()["items"]) == 1
    assert recent.json()["next_cursor"]
    next_recent = await client.get(
        "/api/v1/me/recent-content",
        headers=owner,
        params={"limit": 1, "cursor": recent.json()["next_cursor"]},
    )
    assert {row["id"] for row in recent.json()["items"] + next_recent.json()["items"]} == {
        book_id,
        summary_id,
    }
    assert (await client.get("/api/v1/me/favorites", headers=other)).json()["items"] == []
    assert (await client.get("/api/v1/me/recent-content", headers=other)).json()["items"] == []
