from __future__ import annotations

from io import BytesIO
from pathlib import Path
from uuid import UUID

import httpx
from fastapi import FastAPI
from pypdf import PdfWriter

from app.core.config import Settings
from app.main import create_app
from app.modules.ai.chunking import DeterministicTextChunker
from app.modules.ai.context import BoundedContextBuilder
from app.modules.ai.rag_repository import PostgresVectorRepository, RAGRepository
from app.modules.ai.rag_service import RAGService
from app.modules.catalog.repository import CatalogRepository
from app.modules.files.ocr_service import FileOcrService
from app.modules.files.repository import FileRepository
from app.modules.users.models import ADMIN_ROLE_ID, UserRole
from app.providers.document import LocalDocumentExtractor
from app.providers.ocr import OcrExtractedPage, OcrProviderAvailability
from tests.fakes.embedding import DeterministicFakeEmbeddingProvider


class _FakeOcrProvider:
    provider_name = "test-ocr"
    version = "test-ocr-v1"

    def __init__(self, pages: tuple[OcrExtractedPage, ...]) -> None:
        self._pages = pages

    async def availability(self) -> OcrProviderAvailability:
        return OcrProviderAvailability(
            available=True,
            provider_name=self.provider_name,
            version=self.version,
            languages="ara+eng",
        )

    async def extract_pdf_pages(
        self,
        pdf_path: Path,
        *,
        max_pages: int,
        languages: str,
    ) -> tuple[OcrExtractedPage, ...]:
        assert pdf_path.suffix == ".pdf"
        assert max_pages >= 1
        assert languages
        return self._pages


def _scanned_pdf_bytes(page_count: int = 2) -> bytes:
    output = BytesIO()
    writer = PdfWriter()
    for _ in range(page_count):
        writer.add_blank_page(width=300, height=400)
    writer.write(output)
    return output.getvalue()


def _bearer(token: str) -> dict[str, str]:
    return {"Authorization": f"Bearer {token}"}


async def _register(client: httpx.AsyncClient, email: str) -> dict[str, object]:
    response = await client.post(
        "/api/v1/auth/register",
        json={
            "email": email,
            "display_name": "OCR Tester",
            "password": "correct horse battery staple",
            "password_confirmation": "correct horse battery staple",
            "preferred_ui_locale": "ar",
            "preferred_content_locale": "ar",
        },
    )
    assert response.status_code == 201, response.text
    return response.json()


async def _make_admin(client: httpx.AsyncClient, app: FastAPI, email: str) -> dict[str, str]:
    account = await _register(client, email)
    async with app.state.database.session_factory() as session:
        session.add(UserRole(user_id=UUID(account["user"]["id"]), role_id=ADMIN_ROLE_ID))
        await session.commit()
    return _bearer(account["tokens"]["access_token"])


async def _upload_scanned_book(
    client: httpx.AsyncClient,
    admin_headers: dict[str, str],
    *,
    published: bool = True,
    page_count: int = 2,
) -> tuple[dict[str, object], dict[str, object]]:
    subject = await client.post(
        "/api/v1/admin/subjects",
        headers=admin_headers,
        json={"status": "published", "translations": [{"locale": "ar", "name": "الفيزياء"}]},
    )
    assert subject.status_code == 201, subject.text
    book = await client.post(
        "/api/v1/admin/content",
        headers=admin_headers,
        json={
            "kind": "book",
            "subject_id": subject.json()["id"],
            "status": "draft",
            "translations": [{"locale": "ar", "title": "ملخص الميكانيكا"}],
        },
    )
    assert book.status_code == 201, book.text
    uploaded = await client.post(
        f"/api/v1/admin/content/{book.json()['id']}/files",
        headers=admin_headers,
        files={"file": ("scan.pdf", _scanned_pdf_bytes(page_count), "application/pdf")},
        data={"locale": "ar", "purpose": "primary_pdf", "sort_order": "0"},
    )
    assert uploaded.status_code == 201, uploaded.text
    if published:
        pub = await client.patch(
            f"/api/v1/admin/content/{book.json()['id']}",
            headers=admin_headers,
            json={"status": "published"},
        )
        assert pub.status_code == 200, pub.text
    return book.json(), uploaded.json()


async def test_disabled_ocr_returns_honest_503_and_blocks_fake_search(
    client: httpx.AsyncClient, test_app: FastAPI
) -> None:
    admin_headers = await _make_admin(client, test_app, "ocr-disabled-admin@example.com")
    student = await _register(client, "ocr-disabled-student@example.com")
    student_headers = _bearer(student["tokens"]["access_token"])
    _book, uploaded = await _upload_scanned_book(client, admin_headers)

    assert uploaded["text_available"] is False
    assert uploaded["ocr_status"] == "not_requested"

    capability = await client.get("/api/v1/admin/files/ocr/capability", headers=admin_headers)
    assert capability.status_code == 200
    assert capability.json()["available"] is False

    trigger = await client.post(
        f"/api/v1/admin/files/{uploaded['file_id']}/ocr", headers=admin_headers
    )
    assert trigger.status_code == 503

    search = await client.get(
        f"/api/v1/files/{uploaded['file_id']}/ocr-search",
        headers=student_headers,
        params={"q": "قانون"},
    )
    assert search.status_code == 409
    assert search.json()["code"] == "ocr_not_completed"


async def test_ocr_worker_extracts_arabic_english_search_and_feeds_rag(
    configured_settings: Settings, client: httpx.AsyncClient
) -> None:
    del client
    fake_ocr = _FakeOcrProvider(
        pages=(
            OcrExtractedPage(page_number=1, text="قانون نيوتن الأول للحركة والقصور الذاتي"),
            OcrExtractedPage(page_number=2, text="Newton second law F = m a force acceleration"),
        )
    )
    fake_embedding = DeterministicFakeEmbeddingProvider()
    app = create_app(
        configured_settings,
        ocr_provider=fake_ocr,
        embedding_provider=fake_embedding,
    )
    transport = httpx.ASGITransport(app=app, raise_app_exceptions=False)
    async with app.router.lifespan_context(app):
        async with httpx.AsyncClient(transport=transport, base_url="http://test") as client:
            admin_headers = await _make_admin(client, app, "ocr-worker-admin@example.com")
            student = await _register(client, "ocr-worker-student@example.com")
            student_headers = _bearer(student["tokens"]["access_token"])

            book, uploaded = await _upload_scanned_book(
                client, admin_headers, published=True, page_count=2
            )
            _draft_book, draft_file = await _upload_scanned_book(
                client, admin_headers, published=False, page_count=3
            )

            # Non-admin cannot trigger OCR.
            forbidden = await client.post(
                f"/api/v1/admin/files/{uploaded['file_id']}/ocr", headers=student_headers
            )
            assert forbidden.status_code == 403

            # Admin triggers OCR on published scanned PDF.
            queued = await client.post(
                f"/api/v1/admin/files/{uploaded['file_id']}/ocr", headers=admin_headers
            )
            assert queued.status_code == 202, queued.text
            assert queued.json()["ocr_status"] == "queued"

            # Worker processes OCR job.
            async with app.state.database.session_factory() as session:
                ocr_service = FileOcrService(
                    files=FileRepository(session),
                    catalog=CatalogRepository(session),
                    storage=app.state.storage,
                    ocr_provider=fake_ocr,
                    session=session,
                    settings=configured_settings,
                )
                processed = await ocr_service.run_next_job(worker_id="test-worker")
                assert processed is True

            status_resp = await client.get(
                f"/api/v1/admin/files/{uploaded['file_id']}/ocr", headers=admin_headers
            )
            assert status_resp.status_code == 200
            assert status_resp.json()["ocr_status"] == "completed"
            assert status_resp.json()["ocr_page_count"] == 2

            # Student searches Arabic & English OCR text on published book.
            ar_search = await client.get(
                f"/api/v1/files/{uploaded['file_id']}/ocr-search",
                headers=student_headers,
                params={"q": "نيوتن"},
            )
            assert ar_search.status_code == 200, ar_search.text
            assert [m["page_number"] for m in ar_search.json()["matches"]] == [1]

            en_search = await client.get(
                f"/api/v1/files/{uploaded['file_id']}/ocr-search",
                headers=student_headers,
                params={"q": "acceleration"},
            )
            assert en_search.status_code == 200
            assert [m["page_number"] for m in en_search.json()["matches"]] == [2]

            # Student cannot search unpublished draft PDF.
            hidden_search = await client.get(
                f"/api/v1/files/{draft_file['file_id']}/ocr-search",
                headers=student_headers,
                params={"q": "Newton"},
            )
            assert hidden_search.status_code == 404

            # RAG now discovers and indexes the OCR-completed scanned PDF!
            rag_enqueue = await client.post(
                f"/api/v1/admin/rag/content/{book['id']}/ingestions",
                headers=admin_headers,
                json={"force": True},
            )
            assert rag_enqueue.status_code == 202, rag_enqueue.text
            async with app.state.database.session_factory() as session:
                rag_service = RAGService(
                    repository=RAGRepository(session),
                    vector_repository=PostgresVectorRepository(session),
                    embedding_provider=fake_embedding,
                    storage=app.state.storage,
                    extractor=LocalDocumentExtractor(),
                    chunker=DeterministicTextChunker(size_characters=600, overlap_characters=50),
                    context_builder=BoundedContextBuilder(max_characters=3000),
                    session=session,
                    settings=configured_settings,
                )
                assert await rag_service.run_next_job(worker_id="test-worker") is True

            rag_status = await client.get(
                f"/api/v1/admin/rag/content/{book['id']}",
                headers=admin_headers,
            )
            assert rag_status.status_code == 200
            completed_items = [
                item for item in rag_status.json()["items"] if item["status"] == "completed"
            ]
            assert len(completed_items) == 1
            assert completed_items[0]["chunk_count"] >= 1
