from __future__ import annotations

import asyncio
import json
import sys
from collections.abc import AsyncIterable, AsyncIterator
from dataclasses import dataclass
from pathlib import Path
from typing import cast
from urllib.parse import quote
from uuid import UUID

from pypdf import PdfReader
from pypdf.errors import PdfReadError
from sqlalchemy.exc import IntegrityError
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.config import Settings
from app.core.errors import (
    ConflictError,
    InvalidRequestError,
    NotFoundError,
    RangeNotSatisfiableError,
)
from app.modules.catalog.repository import CatalogRepository
from app.modules.catalog.schemas import FilePurpose, FileSummary, LocaleCode, OcrStatus
from app.modules.files.models import ContentFile, StoredFile
from app.modules.files.repository import FileRepository
from app.providers.storage import StagedObject, StorageProvider


@dataclass(frozen=True, slots=True)
class FileDownload:
    stored: StoredFile
    start: int
    end_inclusive: int
    status_code: int
    headers: dict[str, str]


@dataclass(frozen=True, slots=True)
class ReadableDocument:
    association_id: UUID
    content_id: UUID
    file_id: UUID
    page_count: int


class FileService:
    def __init__(
        self,
        *,
        files: FileRepository,
        catalog: CatalogRepository,
        storage: StorageProvider,
        session: AsyncSession,
        settings: Settings,
    ) -> None:
        self._files = files
        self._catalog = catalog
        self._storage = storage
        self._session = session
        self._max_bytes = settings.max_pdf_upload_bytes
        self._max_pages = settings.max_pdf_pages
        self._parse_timeout_seconds = settings.pdf_parse_timeout_seconds
        self._inspect_isolated = settings.pdf_inspect_isolated

    async def upload_pdf(
        self,
        *,
        content_id: UUID,
        user_id: UUID,
        filename: str,
        content_type: str | None,
        locale: LocaleCode,
        purpose: FilePurpose,
        sort_order: int,
        chunks: AsyncIterable[bytes],
        start_page: int | None = None,
        end_page: int | None = None,
        label: str | None = None,
    ) -> FileSummary:
        content = await self._catalog.get_content(content_id)
        if content is None or content.status == "archived":
            raise NotFoundError("The target content was not found.")
        safe_filename = _validate_filename(filename)
        cleaned_label = _clean_label(label)
        if content_type != "application/pdf":
            raise InvalidRequestError(
                code="invalid_pdf_mime",
                detail="The uploaded document must use the application/pdf MIME type.",
            )
        staged = await self._storage.stage(chunks, max_bytes=self._max_bytes)
        promoted_key: str | None = None
        committed = False
        try:
            page_count, text_available = await self._validate_pdf(staged)
            existing = await self._files.get_file_by_sha256(staged.sha256)
            if existing is None:
                validated_start, validated_end = _validate_page_range(
                    start_page, end_page, page_count=page_count
                )
                storage_key = await self._storage.promote(staged)
                promoted_key = storage_key
                stored = await self._files.create_file(
                    storage_key=storage_key,
                    original_filename=safe_filename,
                    size_bytes=staged.size_bytes,
                    sha256=staged.sha256,
                    page_count=page_count,
                    text_available=text_available,
                    created_by_user_id=user_id,
                )
            else:
                await self._storage.discard(staged)
                stored = existing
                validated_start, validated_end = _validate_page_range(
                    start_page, end_page, page_count=stored.page_count
                )
            association = await self._files.link_file(
                content_id=content_id,
                file_id=stored.id,
                locale=locale,
                purpose=purpose,
                sort_order=sort_order,
                start_page=validated_start,
                end_page=validated_end,
                label=cleaned_label,
            )
            await self._session.commit()
            committed = True
            return _file_summary(association, stored)
        except IntegrityError as error:
            await self._session.rollback()
            await self._storage.discard(staged)
            await self._cleanup_failed_promote(promoted_key, staged.sha256)
            raise ConflictError(
                code="file_slot_already_exists",
                detail="A file already exists in this content, locale, purpose, and order slot.",
            ) from error
        except BaseException:
            if not committed:
                await self._session.rollback()
                await self._storage.discard(staged)
                await self._cleanup_failed_promote(promoted_key, staged.sha256)
            raise

    async def replace_pdf(
        self,
        *,
        content_id: UUID,
        association_id: UUID,
        user_id: UUID,
        filename: str,
        content_type: str | None,
        chunks: AsyncIterable[bytes],
        start_page: int | None = None,
        end_page: int | None = None,
        label: str | None = None,
    ) -> FileSummary:
        association = await self._required_association(content_id, association_id)
        safe_filename = _validate_filename(filename)
        cleaned_label = _clean_label(label) if label is not None else None
        if content_type != "application/pdf":
            raise InvalidRequestError(
                code="invalid_pdf_mime",
                detail="The uploaded document must use the application/pdf MIME type.",
            )
        staged = await self._storage.stage(chunks, max_bytes=self._max_bytes)
        promoted_key: str | None = None
        committed = False
        try:
            page_count, text_available = await self._validate_pdf(staged)
            stored = await self._files.get_file_by_sha256(staged.sha256)
            if stored is None:
                storage_key = await self._storage.promote(staged)
                promoted_key = storage_key
                stored = await self._files.create_file(
                    storage_key=storage_key,
                    original_filename=safe_filename,
                    size_bytes=staged.size_bytes,
                    sha256=staged.sha256,
                    page_count=page_count,
                    text_available=text_available,
                    created_by_user_id=user_id,
                )
            else:
                await self._storage.discard(staged)
            if start_page is not None or end_page is not None:
                validated_start, validated_end = _validate_page_range(
                    start_page, end_page, page_count=stored.page_count
                )
                association.start_page = validated_start
                association.end_page = validated_end
            else:
                if association.start_page is not None and association.start_page > stored.page_count:
                    association.start_page = None
                if association.end_page is not None and association.end_page > stored.page_count:
                    association.end_page = None
                if (
                    association.start_page is not None
                    and association.end_page is not None
                    and association.end_page < association.start_page
                ):
                    association.start_page = None
                    association.end_page = None
            if label is not None:
                association.label = cleaned_label
            old_file_id = await self._files.replace_association_file(association, stored.id)
            await self._session.commit()
            committed = True
            if old_file_id != stored.id:
                await self._cleanup_unreferenced(old_file_id)
            return _file_summary(association, stored)
        except BaseException:
            if not committed:
                await self._session.rollback()
                await self._storage.discard(staged)
                await self._cleanup_failed_promote(promoted_key, staged.sha256)
            raise

    async def link_existing_pdf(
        self,
        *,
        content_id: UUID,
        file_id: UUID,
        locale: LocaleCode,
        purpose: FilePurpose,
        sort_order: int,
        start_page: int | None = None,
        end_page: int | None = None,
        label: str | None = None,
    ) -> FileSummary:
        content = await self._catalog.get_content(content_id)
        if content is None or content.status == "archived":
            raise NotFoundError("The target content was not found.")
        stored = await self._files.get_file(file_id)
        if (
            stored is None
            or stored.state != "ready"
            or not await self._storage.exists(stored.storage_key)
        ):
            raise NotFoundError("The source PDF file was not found.")
        cleaned_label = _clean_label(label)
        validated_start, validated_end = _validate_page_range(
            start_page, end_page, page_count=stored.page_count
        )
        try:
            association = await self._files.link_file(
                content_id=content_id,
                file_id=stored.id,
                locale=locale,
                purpose=purpose,
                sort_order=sort_order,
                start_page=validated_start,
                end_page=validated_end,
                label=cleaned_label,
            )
            await self._session.commit()
            return _file_summary(association, stored)
        except IntegrityError as error:
            await self._session.rollback()
            raise ConflictError(
                code="file_slot_already_exists",
                detail="A file already exists in this content, locale, purpose, and order slot.",
            ) from error

    async def update_association(
        self,
        *,
        content_id: UUID,
        association_id: UUID,
        locale: LocaleCode | None = None,
        purpose: FilePurpose | None = None,
        sort_order: int | None = None,
        start_page: int | None = None,
        end_page: int | None = None,
        clear_page_range: bool = False,
        label: str | None = None,
        clear_label: bool = False,
    ) -> FileSummary:
        association = await self._required_association(content_id, association_id)
        stored = await self._files.get_file(association.file_id)
        if stored is None or stored.state != "ready":
            raise NotFoundError("The document was not found.")
        if clear_page_range:
            next_start, next_end = None, None
        else:
            next_start = start_page if start_page is not None else association.start_page
            next_end = end_page if end_page is not None else association.end_page
        validated_start, validated_end = _validate_page_range(
            next_start, next_end, page_count=stored.page_count
        )
        if locale is not None:
            association.locale = locale
        if purpose is not None:
            association.purpose = purpose
        if sort_order is not None:
            association.sort_order = sort_order
        association.start_page = validated_start
        association.end_page = validated_end
        if clear_label:
            association.label = None
        elif label is not None:
            association.label = _clean_label(label)
        try:
            await self._session.flush()
            await self._session.commit()
            return _file_summary(association, stored)
        except IntegrityError as error:
            await self._session.rollback()
            raise ConflictError(
                code="file_slot_already_exists",
                detail="A file already exists in this content, locale, purpose, and order slot.",
            ) from error

    async def delete_association(self, *, content_id: UUID, association_id: UUID) -> None:
        association = await self._required_association(content_id, association_id)
        content = await self._catalog.get_content(content_id)
        if content is None:
            raise NotFoundError("The target content was not found.")
        if content.status == "published":
            linked = (await self._files.files_for_content([content_id])).get(content_id, [])
            remaining_files = [item for item, _stored in linked if item.id != association.id]
            if not remaining_files:
                translations = (await self._catalog.content_translations([content_id])).get(
                    content_id, []
                )
                if content.kind == "book" or not any(item.body for item in translations):
                    raise InvalidRequestError(
                        code="published_content_file_required",
                        detail=("Unpublish this content before removing its only usable document."),
                    )
        file_id = await self._files.delete_association(association)
        await self._session.commit()
        await self._cleanup_unreferenced(file_id)

    async def prepare_download(
        self, *, file_id: UUID, roles: tuple[str, ...], range_header: str | None
    ) -> FileDownload:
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
        start, end, status_code = _parse_range(range_header, stored.size_bytes)
        disposition = f"inline; filename*=UTF-8''{quote(stored.original_filename)}"
        headers = {
            "Accept-Ranges": "bytes",
            "Content-Length": str(end - start + 1),
            "Content-Disposition": disposition,
            "ETag": f'"{stored.sha256}"',
        }
        if status_code == 206:
            headers["Content-Range"] = f"bytes {start}-{end}/{stored.size_bytes}"
        return FileDownload(
            stored=stored,
            start=start,
            end_inclusive=end,
            status_code=status_code,
            headers=headers,
        )

    def stream(self, download: FileDownload) -> AsyncIterator[bytes]:
        return self._storage.iter_range(
            download.stored.storage_key,
            start=download.start,
            end_inclusive=download.end_inclusive,
        )

    async def require_readable_document(
        self, *, association_id: UUID, roles: tuple[str, ...]
    ) -> ReadableDocument:
        association = await self._files.get_association(association_id)
        if association is None:
            raise NotFoundError("The document was not found.")
        stored = await self._files.get_file(association.file_id)
        if (
            stored is None
            or stored.state != "ready"
            or not await self._storage.exists(stored.storage_key)
        ):
            raise NotFoundError("The document was not found.")
        if "admin" not in roles:
            content = await self._catalog.get_content(association.content_id, published_only=True)
            if content is None:
                raise NotFoundError("The document was not found.")
        return ReadableDocument(
            association_id=association.id,
            content_id=association.content_id,
            file_id=stored.id,
            page_count=stored.page_count,
        )

    async def readable_documents(
        self, *, association_ids: list[UUID], roles: tuple[str, ...]
    ) -> dict[UUID, ReadableDocument]:
        rows = await self._files.associations_with_files(association_ids)
        if not rows:
            return {}
        published_ids = (
            await self._catalog.published_content_ids(
                list({association.content_id for association, _stored in rows})
            )
            if "admin" not in roles
            else None
        )
        available: dict[str, bool] = {}
        documents: dict[UUID, ReadableDocument] = {}
        for association, stored in rows:
            if published_ids is not None and association.content_id not in published_ids:
                continue
            if stored.storage_key not in available:
                available[stored.storage_key] = await self._storage.exists(stored.storage_key)
            if available[stored.storage_key]:
                documents[association.id] = ReadableDocument(
                    association_id=association.id,
                    content_id=association.content_id,
                    file_id=stored.id,
                    page_count=stored.page_count,
                )
        return documents

    async def _validate_pdf(self, staged: StagedObject) -> tuple[int, bool]:
        if staged.size_bytes == 0 or not staged.signature.startswith(b"%PDF-"):
            raise InvalidRequestError(
                code="invalid_pdf_signature",
                detail="The uploaded bytes do not have a valid PDF signature.",
            )
        if not self._inspect_isolated:
            return await asyncio.to_thread(_inspect_pdf, staged, self._max_pages)
        return await _inspect_pdf_isolated(
            staged.path,
            max_pages=self._max_pages,
            timeout_seconds=self._parse_timeout_seconds,
        )

    async def _required_association(self, content_id: UUID, association_id: UUID) -> ContentFile:
        association = await self._files.get_association(association_id)
        if association is None or association.content_id != content_id:
            raise NotFoundError("The content file association was not found.")
        return association

    async def _cleanup_unreferenced(self, file_id: UUID) -> None:
        async with self._session.begin():
            if await self._files.reference_count(file_id) != 0:
                return
            stored = await self._files.get_file(file_id)
            if stored is None:
                return
            storage_key = stored.storage_key
            await self._files.remove_file_row(stored)
        await self._storage.delete(storage_key)

    async def _cleanup_failed_promote(self, storage_key: str | None, sha256: str) -> None:
        if storage_key is None:
            return
        if await self._files.get_file_by_sha256(sha256) is None:
            await self._storage.delete(storage_key)


def _validate_filename(filename: str) -> str:
    safe = Path(filename).name.strip()
    if not safe or len(safe) > 255 or not safe.lower().endswith(".pdf"):
        raise InvalidRequestError(
            code="invalid_pdf_filename",
            detail="The uploaded file must have a valid .pdf filename.",
        )
    return safe


def _clean_label(value: str | None) -> str | None:
    if value is None:
        return None
    cleaned = " ".join(value.split())
    if not cleaned:
        return None
    if len(cleaned) > 160:
        raise InvalidRequestError(
            code="invalid_file_label",
            detail="Attachment label must contain no more than 160 characters.",
        )
    return cleaned


def _validate_page_range(
    start_page: int | None,
    end_page: int | None,
    *,
    page_count: int,
) -> tuple[int | None, int | None]:
    if start_page is not None and (start_page < 1 or start_page > page_count):
        raise InvalidRequestError(
            code="invalid_page_range",
            detail=f"start_page must be between 1 and {page_count}.",
        )
    if end_page is not None and (end_page < 1 or end_page > page_count):
        raise InvalidRequestError(
            code="invalid_page_range",
            detail=f"end_page must be between 1 and {page_count}.",
        )
    if start_page is not None and end_page is not None and end_page < start_page:
        raise InvalidRequestError(
            code="invalid_page_range",
            detail="end_page must be greater than or equal to start_page.",
        )
    return start_page, end_page


def _file_summary(association: ContentFile, stored: StoredFile) -> FileSummary:
    return FileSummary(
        association_id=association.id,
        file_id=stored.id,
        locale=cast(LocaleCode, association.locale),
        purpose=cast(FilePurpose, association.purpose),
        sort_order=association.sort_order,
        start_page=association.start_page,
        end_page=association.end_page,
        label=association.label,
        original_filename=stored.original_filename,
        mime_type=stored.mime_type,
        size_bytes=stored.size_bytes,
        sha256=stored.sha256,
        page_count=stored.page_count,
        text_available=stored.text_available,
        ocr_status=cast(OcrStatus, stored.ocr_status),
    )


async def _inspect_pdf_isolated(
    path: Path,
    *,
    max_pages: int,
    timeout_seconds: float,
) -> tuple[int, bool]:
    process = await asyncio.create_subprocess_exec(
        sys.executable,
        "-m",
        "app.modules.files.pdf_inspector",
        str(path),
        str(max_pages),
        stdout=asyncio.subprocess.PIPE,
        stderr=asyncio.subprocess.PIPE,
    )
    try:
        stdout, _stderr = await asyncio.wait_for(process.communicate(), timeout=timeout_seconds)
    except TimeoutError as error:
        process.kill()
        await process.wait()
        raise InvalidRequestError(
            code="pdf_inspection_timeout",
            detail="The uploaded PDF could not be validated within the safety time limit.",
        ) from error
    if process.returncode != 0:
        raise InvalidRequestError(
            code="malformed_pdf",
            detail="The uploaded PDF is malformed or unreadable.",
        )
    try:
        payload = json.loads(stdout.decode("utf-8", errors="replace"))
    except json.JSONDecodeError as error:
        raise InvalidRequestError(
            code="malformed_pdf",
            detail="The uploaded PDF is malformed or unreadable.",
        ) from error
    if not isinstance(payload, dict) or not payload.get("ok"):
        code = (
            str(payload.get("code") or "malformed_pdf")
            if isinstance(payload, dict)
            else "malformed_pdf"
        )
        detail = (
            str(payload.get("detail") or "The uploaded PDF is malformed or unreadable.")
            if isinstance(payload, dict)
            else "The uploaded PDF is malformed or unreadable."
        )
        raise InvalidRequestError(code=code, detail=detail)
    return int(payload["page_count"]), bool(payload["text_available"])


def _inspect_pdf(staged: StagedObject, max_pages: int) -> tuple[int, bool]:
    if staged.size_bytes == 0 or not staged.signature.startswith(b"%PDF-"):
        raise InvalidRequestError(
            code="invalid_pdf_signature",
            detail="The uploaded bytes do not have a valid PDF signature.",
        )
    try:
        reader = PdfReader(staged.path, strict=True)
        if reader.is_encrypted:
            raise InvalidRequestError(
                code="encrypted_pdf_not_supported",
                detail="Encrypted PDF files are not supported.",
            )
        page_count = len(reader.pages)
        if page_count < 1:
            raise InvalidRequestError(
                code="empty_pdf", detail="The PDF must contain at least one page."
            )
        if page_count > max_pages:
            raise InvalidRequestError(
                code="pdf_page_limit_exceeded",
                detail=f"The PDF must not exceed {max_pages} pages.",
            )
        text_available = any(
            bool((reader.pages[index].extract_text() or "").strip())
            for index in range(min(page_count, 20))
        )
        return page_count, text_available
    except InvalidRequestError:
        raise
    except (PdfReadError, OSError, ValueError) as error:
        raise InvalidRequestError(
            code="malformed_pdf", detail="The uploaded PDF is malformed or unreadable."
        ) from error


def _parse_range(value: str | None, size: int) -> tuple[int, int, int]:
    if value is None:
        return 0, size - 1, 200
    if not value.startswith("bytes=") or "," in value:
        raise RangeNotSatisfiableError(size=size)
    raw_start, separator, raw_end = value[6:].partition("-")
    if not separator:
        raise RangeNotSatisfiableError(size=size)
    try:
        if raw_start:
            start = int(raw_start)
            end = int(raw_end) if raw_end else size - 1
        else:
            suffix = int(raw_end)
            if suffix <= 0:
                raise ValueError
            start = max(0, size - suffix)
            end = size - 1
    except ValueError as error:
        raise RangeNotSatisfiableError(size=size) from error
    if start < 0 or start >= size or end < start:
        raise RangeNotSatisfiableError(size=size)
    return start, min(end, size - 1), 206
