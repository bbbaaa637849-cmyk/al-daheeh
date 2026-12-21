from __future__ import annotations

from uuid import UUID

import httpx
from fastapi import FastAPI

from app.modules.ai.chunking import DeterministicTextChunker
from app.modules.ai.context import BoundedContextBuilder
from app.modules.ai.rag_repository import PostgresVectorRepository, RAGRepository
from app.modules.ai.rag_service import RAGService
from app.modules.users.models import ADMIN_ROLE_ID, UserRole
from tests.fakes.ai import DeterministicFakeAIProvider
from tests.fakes.embedding import DeterministicFakeEmbeddingProvider


class _FailingDocumentExtractor:
    version = "failure-fixture-v1"

    async def extract_pdf(self, chunks, *, expected_size_bytes: int, max_size_bytes: int):
        del chunks, expected_size_bytes, max_size_bytes
        raise AssertionError("PDF extraction is not expected in this fixture.")

    def extract_text(self, text: str):
        del text
        from app.providers.document import DocumentExtractionError

        raise DocumentExtractionError("The fixture could not extract this document.")


async def _register(client: httpx.AsyncClient, email: str) -> tuple[dict[str, str], UUID]:
    response = await client.post(
        "/api/v1/auth/register",
        json={
            "email": email,
            "display_name": "RAG Student",
            "password": "correct horse battery staple",
            "password_confirmation": "correct horse battery staple",
            "preferred_ui_locale": "en",
            "preferred_content_locale": "en",
        },
    )
    assert response.status_code == 201, response.text
    payload = response.json()
    return (
        {"Authorization": f"Bearer {payload['tokens']['access_token']}"},
        UUID(payload["user"]["id"]),
    )


async def _admin(client: httpx.AsyncClient, app: FastAPI) -> tuple[dict[str, str], UUID]:
    headers, user_id = await _register(client, "rag.admin@example.com")
    async with app.state.database.session_factory() as session:
        session.add(UserRole(user_id=user_id, role_id=ADMIN_ROLE_ID))
        await session.commit()
    return headers, user_id


async def _subject(client: httpx.AsyncClient, headers: dict[str, str]) -> dict[str, object]:
    response = await client.post(
        "/api/v1/admin/subjects",
        headers=headers,
        json={
            "status": "published",
            "translations": [{"locale": "en", "name": "Mathematics"}],
        },
    )
    assert response.status_code == 201, response.text
    return response.json()


async def _lesson(
    client: httpx.AsyncClient,
    headers: dict[str, str],
    *,
    subject_id: str,
    title: str = "Differentiation",
    body: str = (
        "The chain rule finds the derivative of a composite function. "
        "Differentiate the outer function and multiply by the derivative of the inner function."
    ),
    status: str = "published",
) -> dict[str, object]:
    response = await client.post(
        "/api/v1/admin/content",
        headers=headers,
        json={
            "kind": "lesson",
            "subject_id": subject_id,
            "status": status,
            "translations": [{"locale": "en", "title": title, "body": body}],
        },
    )
    assert response.status_code == 201, response.text
    return response.json()


async def _run_one_job(app: FastAPI) -> bool:
    settings = app.state.settings
    async with app.state.database.session_factory() as session:
        service = RAGService(
            repository=RAGRepository(session),
            vector_repository=PostgresVectorRepository(session),
            embedding_provider=app.state.embedding_provider,
            storage=app.state.storage,
            extractor=app.state.document_extractor,
            chunker=DeterministicTextChunker(
                size_characters=settings.rag_chunk_size_characters,
                overlap_characters=settings.rag_chunk_overlap_characters,
            ),
            context_builder=BoundedContextBuilder(
                max_characters=settings.rag_max_context_characters
            ),
            session=session,
            settings=settings,
        )
        return await service.run_next_job(worker_id="pytest-worker")


async def test_admin_can_ingest_retrieve_cite_reprocess_and_remove(
    client: httpx.AsyncClient,
    test_app: FastAPI,
) -> None:
    embedding = DeterministicFakeEmbeddingProvider()
    ai = DeterministicFakeAIProvider()
    test_app.state.embedding_provider = embedding
    test_app.state.ai_provider = ai
    admin_headers, _ = await _admin(client, test_app)
    student_headers, _ = await _register(client, "rag.student@example.com")
    subject = await _subject(client, admin_headers)
    lesson = await _lesson(
        client,
        admin_headers,
        subject_id=str(subject["id"]),
    )
    rag_path = f"/api/v1/admin/rag/content/{lesson['id']}"

    denied = await client.post(
        f"{rag_path}/ingestions", headers=student_headers, json={"force": False}
    )
    queued = await client.post(
        f"{rag_path}/ingestions", headers=admin_headers, json={"force": False}
    )
    assert denied.status_code == 403
    assert queued.status_code == 202, queued.text
    assert [item["status"] for item in queued.json()["items"]] == ["queued"]
    assert await _run_one_job(test_app) is True

    status = await client.get(rag_path, headers=admin_headers)
    assert status.status_code == 200
    assert status.json()["items"][0]["status"] == "completed"
    assert status.json()["items"][0]["chunk_count"] == 1
    assert status.json()["items"][0]["embedding_model_version"] == "fixture-digest-v1"

    conversation = await client.post(
        "/api/v1/ai/conversations",
        headers=student_headers,
        json={"purpose": "explain_concept"},
    )
    generated = await client.post(
        f"/api/v1/ai/conversations/{conversation.json()['id']}/messages",
        headers=student_headers,
        json={
            "content": "Explain the chain rule.",
            "rag_scope": {"content_ids": [lesson["id"]]},
        },
    )
    assert generated.status_code == 201, generated.text
    citations = generated.json()["assistant_message"]["citations"]
    assert len(citations) == 1
    assert citations[0]["content_id"] == lesson["id"]
    assert citations[0]["source_title"] == "Differentiation"
    assert citations[0]["chunk_id"] is not None
    assert ai.requests[0].context[0].label.startswith("[S1] Differentiation")
    assert "chain rule" in ai.requests[0].context[0].content.lower()
    assert "never invent a source label" in ai.requests[0].system_instruction

    detail = await client.get(
        f"/api/v1/ai/conversations/{conversation.json()['id']}",
        headers=student_headers,
    )
    assert detail.json()["messages"][1]["citations"] == citations

    forced = await client.post(
        f"{rag_path}/ingestions", headers=admin_headers, json={"force": True}
    )
    assert forced.status_code == 202
    assert forced.json()["items"][0]["status"] == "queued"
    assert await _run_one_job(test_app) is True
    after_reprocess = await client.get(rag_path, headers=admin_headers)
    assert [item["status"] for item in after_reprocess.json()["items"][:2]] == [
        "completed",
        "superseded",
    ]

    test_app.state.embedding_provider = DeterministicFakeEmbeddingProvider(
        model_version="fixture-digest-v2"
    )
    model_changed = await client.post(
        f"{rag_path}/ingestions", headers=admin_headers, json={"force": False}
    )
    assert model_changed.status_code == 202
    assert model_changed.json()["items"][0]["status"] == "queued"
    assert await _run_one_job(test_app) is True
    changed_status = await client.get(rag_path, headers=admin_headers)
    assert changed_status.json()["items"][0]["embedding_model_version"] == ("fixture-digest-v2")

    removed = await client.delete(rag_path, headers=admin_headers)
    empty = await client.get(rag_path, headers=admin_headers)
    retained_detail = await client.get(
        f"/api/v1/ai/conversations/{conversation.json()['id']}",
        headers=student_headers,
    )
    assert removed.status_code == 204
    assert empty.json()["items"] == []
    retained_citation = retained_detail.json()["messages"][1]["citations"][0]
    assert retained_citation["chunk_id"] is None
    assert retained_citation["source_title"] == "Differentiation"


async def test_subject_scope_and_publication_permissions_are_enforced_before_embedding(
    client: httpx.AsyncClient,
    test_app: FastAPI,
) -> None:
    embedding = DeterministicFakeEmbeddingProvider()
    test_app.state.embedding_provider = embedding
    test_app.state.ai_provider = DeterministicFakeAIProvider()
    admin_headers, _ = await _admin(client, test_app)
    student_headers, _ = await _register(client, "rag.scope@example.com")
    subject = await _subject(client, admin_headers)
    published = await _lesson(
        client,
        admin_headers,
        subject_id=str(subject["id"]),
    )
    draft = await _lesson(
        client,
        admin_headers,
        subject_id=str(subject["id"]),
        title="Private teacher notes",
        body="The chain rule teacher answer key.",
        status="draft",
    )
    await client.post(
        f"/api/v1/admin/rag/content/{published['id']}/ingestions",
        headers=admin_headers,
        json={"force": False},
    )
    await _run_one_job(test_app)
    conversation = await client.post(
        "/api/v1/ai/conversations", headers=student_headers, json={"purpose": "general"}
    )
    message_path = f"/api/v1/ai/conversations/{conversation.json()['id']}/messages"

    by_subject = await client.post(
        message_path,
        headers=student_headers,
        json={
            "content": "Explain the chain rule.",
            "rag_scope": {"subject_id": subject["id"]},
        },
    )
    calls_before_denied = len(embedding.inputs)
    denied = await client.post(
        message_path,
        headers=student_headers,
        json={
            "content": "Read the private notes.",
            "rag_scope": {"content_ids": [draft["id"]]},
        },
    )

    assert by_subject.status_code == 201, by_subject.text
    assert by_subject.json()["assistant_message"]["citations"][0]["content_id"] == published["id"]
    assert denied.status_code == 404
    assert len(embedding.inputs) == calls_before_denied


async def test_empty_retrieval_returns_honest_error_and_persists_no_exchange(
    client: httpx.AsyncClient,
    test_app: FastAPI,
) -> None:
    embedding = DeterministicFakeEmbeddingProvider()
    ai = DeterministicFakeAIProvider()
    test_app.state.embedding_provider = embedding
    test_app.state.ai_provider = ai
    admin_headers, _ = await _admin(client, test_app)
    student_headers, _ = await _register(client, "rag.empty@example.com")
    subject = await _subject(client, admin_headers)
    lesson = await _lesson(
        client,
        admin_headers,
        subject_id=str(subject["id"]),
    )
    await client.post(
        f"/api/v1/admin/rag/content/{lesson['id']}/ingestions",
        headers=admin_headers,
        json={"force": False},
    )
    await _run_one_job(test_app)
    conversation = await client.post(
        "/api/v1/ai/conversations", headers=student_headers, json={"purpose": "general"}
    )
    path = f"/api/v1/ai/conversations/{conversation.json()['id']}"

    generated = await client.post(
        f"{path}/messages",
        headers=student_headers,
        json={
            "content": "Explain gravity and forces.",
            "rag_scope": {"content_ids": [lesson["id"]]},
        },
    )
    detail = await client.get(path, headers=student_headers)

    assert generated.status_code == 422
    assert generated.json()["code"] == "rag_context_insufficient"
    assert ai.requests == []
    assert detail.json()["messages"] == []


async def test_rag_scope_validation_and_embedding_capability(
    client: httpx.AsyncClient,
    test_app: FastAPI,
) -> None:
    headers, _ = await _register(client, "rag.validation@example.com")
    conversation = await client.post(
        "/api/v1/ai/conversations", headers=headers, json={"purpose": "general"}
    )
    path = f"/api/v1/ai/conversations/{conversation.json()['id']}/messages"
    identifier = "00000000-0000-0000-0000-000000000001"
    both = await client.post(
        path,
        headers=headers,
        json={
            "content": "Question",
            "rag_scope": {"subject_id": identifier, "content_ids": [identifier]},
        },
    )
    neither = await client.post(
        path,
        headers=headers,
        json={"content": "Question", "rag_scope": {}},
    )
    pasted_and_retrieved = await client.post(
        path,
        headers=headers,
        json={
            "content": "Question",
            "context": [{"label": "note", "content": "text"}],
            "rag_scope": {"content_ids": [identifier]},
        },
    )
    capabilities = await client.get("/api/v1/ai/capabilities", headers=headers)

    assert {both.status_code, neither.status_code, pasted_and_retrieved.status_code} == {422}
    assert capabilities.json()["rag_available"] is False
    assert capabilities.json()["embedding_provider_name"] == "disabled"
    assert capabilities.json()["rag_reason_code"] == "provider_not_configured"


async def test_worker_failure_is_visible_and_embedding_failure_does_not_call_ai(
    client: httpx.AsyncClient,
    test_app: FastAPI,
) -> None:
    test_app.state.embedding_provider = DeterministicFakeEmbeddingProvider()
    test_app.state.ai_provider = DeterministicFakeAIProvider()
    test_app.state.document_extractor = _FailingDocumentExtractor()
    admin_headers, _ = await _admin(client, test_app)
    student_headers, _ = await _register(client, "rag.failure@example.com")
    subject = await _subject(client, admin_headers)
    lesson = await _lesson(
        client,
        admin_headers,
        subject_id=str(subject["id"]),
    )
    rag_path = f"/api/v1/admin/rag/content/{lesson['id']}"
    queued = await client.post(
        f"{rag_path}/ingestions", headers=admin_headers, json={"force": False}
    )
    assert queued.status_code == 202
    await _run_one_job(test_app)
    status = await client.get(rag_path, headers=admin_headers)
    assert status.json()["items"][0]["status"] == "failed"
    assert status.json()["items"][0]["error_code"] == "document_extraction_failed"
    assert "could not extract" in status.json()["items"][0]["error_detail"]

    ai = DeterministicFakeAIProvider()
    test_app.state.ai_provider = ai
    test_app.state.embedding_provider = DeterministicFakeEmbeddingProvider(available=False)
    conversation = await client.post(
        "/api/v1/ai/conversations", headers=student_headers, json={"purpose": "general"}
    )
    response = await client.post(
        f"/api/v1/ai/conversations/{conversation.json()['id']}/messages",
        headers=student_headers,
        json={
            "content": "Explain the chain rule.",
            "rag_scope": {"content_ids": [lesson["id"]]},
        },
    )
    assert response.status_code == 503
    assert response.json()["code"] == "embedding_provider_unavailable"
    assert ai.requests == []
