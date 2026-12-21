from __future__ import annotations

import asyncio
import logging
import tempfile
from datetime import UTC, datetime, timedelta
from pathlib import Path
from typing import cast
from uuid import UUID

from sqlalchemy.ext.asyncio import AsyncSession

from app.core.config import Settings
from app.core.errors import ConflictError, NotFoundError, ServiceUnavailableError
from app.modules.catalog.repository import CatalogRepository
from app.modules.catalog.schemas import OcrStatus
from app.modules.files.models import OcrJob
from app.modules.files.repository import FileRepository
from app.modules.files.schemas import (
    FileOcrSearchMatch,
    FileOcrSearchResult,
    FileOcrStatusView,
    OcrCapabilityView,
)
from app.providers.ocr import OcrProvider, OcrProviderError, OcrUnavailableError
from app.providers.storage import StorageProvider

logger = logging.getLogger(__name__)


class FileOcrService:
    def __init__(
        self,
        *,
        files: FileRepository,
        catalog: CatalogRepository,
        storage: StorageProvider,
        ocr_provider: OcrProvider,
        session: AsyncSession,
        settings: Settings,
    ) -> None:
        self._files = files
        self._catalog = catalog
        self._storage = storage
        self._ocr = ocr_provider
        self._session = session
        self._settings = settings

    async def capability(self) -> OcrCapabilityView:
        availability = await self._ocr.availability()
        return OcrCapabilityView(
            available=availability.available,
            provider_name=availability.provider_name,
            version=availability.version,
            languages=availability.languages,
            reason=availability.reason,
        )

    async def get_status(self, *, file_id: UUID) -> FileOcrStatusView:
        stored = await self._files.get_file(file_id)
        if stored is None or stored.state != "ready":
            raise NotFoundError("The document was not found.")
        page_count = await self._files.count_ocr_pages(stored.id)
        return FileOcrStatusView(
            file_id=stored.id,
            text_available=stored.text_available,
            ocr_status=cast(OcrStatus, stored.ocr_status),
            ocr_page_count=page_count,
            error_detail=stored.ocr_error_detail,
        )

    async def enqueue_ocr(
        self,
        *,
        file_id: UUID,
        requested_by_user_id: UUID,
        force: bool = False,
    ) -> FileOcrStatusView:
        availability = await self._ocr.availability()
        if not availability.available:
            raise ServiceUnavailableError(
                availability.reason or "Local OCR is not available on this server."
            )
        stored = await self._files.get_file(file_id)
        if (
            stored is None
            or stored.state != "ready"
            or not await self._storage.exists(stored.storage_key)
        ):
            raise NotFoundError("The document was not found.")
        if stored.text_available and not force:
            return await self.get_status(file_id=file_id)
        if stored.ocr_status == "completed" and not force:
            return await self.get_status(file_id=file_id)
        active = await self._files.active_ocr_job(stored.id)
        if active is None:
            await self._files.enqueue_ocr_job(
                stored_file_id=stored.id,
                requested_by_user_id=requested_by_user_id,
                max_attempts=self._settings.rag_worker_max_attempts,
            )
            stored.ocr_status = "queued"
            stored.ocr_error_detail = None
            await self._session.commit()
        return await self.get_status(file_id=file_id)

    async def search_ocr(
        self,
        *,
        file_id: UUID,
        roles: tuple[str, ...],
        query: str,
        limit: int = 25,
    ) -> FileOcrSearchResult:
        stored = await self._files.get_file(file_id)
        if (
            stored is None
            or stored.state != "ready"
            or not await self._storage.exists(stored.storage_key)
        ):
            raise NotFoundError("The document was not found.")
        if "admin" not in roles:
            content_ids = await self._files.content_ids_for_file(file_id)
            accessible = False
            for content_id in content_ids:
                if await self._catalog.get_content(content_id, published_only=True) is not None:
                    accessible = True
                    break
            if not accessible:
                raise NotFoundError("The document was not found.")
        if stored.ocr_status != "completed":
            raise ConflictError(
                code="ocr_not_completed",
                detail="OCR text search is not available for this document.",
            )
        cleaned_query = query.strip()
        rows = await self._files.search_ocr_pages(
            stored_file_id=stored.id,
            query=cleaned_query,
            limit=limit,
        )
        return FileOcrSearchResult(
            file_id=stored.id,
            query=cleaned_query,
            matches=[
                FileOcrSearchMatch(
                    page_number=row.page_number,
                    snippet=_build_snippet(row.text, cleaned_query),
                )
                for row in rows
            ],
        )

    async def run_next_job(self, *, worker_id: str) -> bool:
        job = await self._files.claim_next_ocr_job(
            worker_id=worker_id,
            lease_seconds=self._settings.rag_worker_lease_seconds,
        )
        if job is None:
            await self._session.commit()
            return False
        job_id = job.id
        stored_file_id = job.stored_file_id
        await self._session.commit()
        try:
            stored = await self._files.get_file(stored_file_id)
            if (
                stored is None
                or stored.state != "ready"
                or not await self._storage.exists(stored.storage_key)
            ):
                await self._mark_failed(
                    job_id=job_id,
                    stored_file_id=stored_file_id,
                    code="ocr_file_missing",
                    detail="The stored PDF is no longer available.",
                    retryable=False,
                )
                return True
            max_pages = min(stored.page_count, self._settings.ocr_max_pages)
            with tempfile.NamedTemporaryFile(suffix=".pdf", delete=False) as temp_file:
                temp_path = Path(temp_file.name)
            try:
                async for chunk in self._storage.iter_range(
                    stored.storage_key,
                    start=0,
                    end_inclusive=stored.size_bytes - 1,
                ):
                    await asyncio.to_thread(_append_bytes, temp_path, chunk)
                pages = await self._ocr.extract_pdf_pages(
                    temp_path,
                    max_pages=max_pages,
                    languages=self._settings.ocr_languages,
                )
            finally:
                await asyncio.to_thread(_unlink_if_exists, temp_path)
            if not pages:
                await self._mark_failed(
                    job_id=job_id,
                    stored_file_id=stored_file_id,
                    code="ocr_no_text_detected",
                    detail="No readable text was detected in the scanned PDF.",
                    retryable=False,
                )
                return True
            await self._files.replace_ocr_pages(
                stored_file_id=stored_file_id,
                pages=[(page.page_number, page.text) for page in pages],
                ocr_version=self._ocr.version,
            )
            persisted_job = await self._session.get(OcrJob, job_id)
            persisted_file = await self._files.get_file(stored_file_id)
            now = datetime.now(UTC)
            if persisted_job is not None:
                persisted_job.status = "completed"
                persisted_job.leased_until = None
                persisted_job.lease_owner = None
                persisted_job.last_error_code = None
                persisted_job.last_error_detail = None
                persisted_job.updated_at = now
            if persisted_file is not None:
                persisted_file.ocr_status = "completed"
                persisted_file.ocr_error_detail = None
            await self._session.commit()
        except OcrUnavailableError as error:
            await self._session.rollback()
            await self._mark_failed(
                job_id=job_id,
                stored_file_id=stored_file_id,
                code="ocr_provider_unavailable",
                detail=str(error)[:500],
                retryable=True,
            )
        except OcrProviderError as error:
            await self._session.rollback()
            await self._mark_failed(
                job_id=job_id,
                stored_file_id=stored_file_id,
                code="ocr_extraction_failed",
                detail=str(error)[:500],
                retryable=False,
            )
        except Exception:
            await self._session.rollback()
            logger.exception("Unexpected OCR worker failure", extra={"job_id": str(job_id)})
            await self._mark_failed(
                job_id=job_id,
                stored_file_id=stored_file_id,
                code="ocr_internal_error",
                detail="The OCR worker could not complete this document.",
                retryable=False,
            )
        return True

    async def _mark_failed(
        self,
        *,
        job_id: UUID,
        stored_file_id: UUID,
        code: str,
        detail: str,
        retryable: bool,
    ) -> None:
        now = datetime.now(UTC)
        job = await self._session.get(OcrJob, job_id)
        stored = await self._files.get_file(stored_file_id)
        if job is not None:
            job.last_error_code = code
            job.last_error_detail = detail[:500]
            job.leased_until = None
            job.lease_owner = None
            job.updated_at = now
            if retryable and job.attempts < job.max_attempts:
                job.status = "queued"
                job.available_at = now + timedelta(
                    seconds=self._settings.rag_worker_retry_delay_seconds
                )
                if stored is not None:
                    stored.ocr_status = "queued"
                    stored.ocr_error_detail = detail[:500]
            else:
                job.status = "failed"
                if stored is not None:
                    stored.ocr_status = "failed"
                    stored.ocr_error_detail = detail[:500]
        await self._session.commit()


def _append_bytes(path: Path, data: bytes) -> None:
    with path.open("ab") as handle:
        handle.write(data)


def _unlink_if_exists(path: Path) -> None:
    path.unlink(missing_ok=True)


def _build_snippet(text: str, query: str, *, radius: int = 90) -> str:
    lower_text = text.casefold()
    lower_query = query.casefold()
    index = lower_text.find(lower_query)
    if index < 0:
        return text[:220]
    start = max(0, index - radius)
    end = min(len(text), index + len(query) + radius)
    prefix = "…" if start > 0 else ""
    suffix = "…" if end < len(text) else ""
    return f"{prefix}{text[start:end].strip()}{suffix}"
