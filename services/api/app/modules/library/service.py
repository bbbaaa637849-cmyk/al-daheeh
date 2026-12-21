from __future__ import annotations

from datetime import UTC, datetime
from uuid import UUID

from sqlalchemy.ext.asyncio import AsyncSession

from app.core.errors import InvalidRequestError, NotFoundError
from app.modules.catalog.schemas import LocaleCode
from app.modules.catalog.service import CatalogService
from app.modules.files.service import FileService, ReadableDocument
from app.modules.library.models import PageBookmark, PersonalNote, ReadingProgress
from app.modules.library.repository import LibraryRepository
from app.modules.library.schemas import (
    NoteInput,
    NotePage,
    NoteView,
    PageBookmarkList,
    PageBookmarkView,
    ReadingProgressView,
    ReadingStateSyncRequest,
    ReadingStateSyncResult,
    WorkspaceBookmarkPage,
    WorkspaceBookmarkView,
)
from app.shared.pagination import (
    decode_datetime_cursor,
    decode_uuid_cursor,
    encode_datetime_cursor,
    encode_uuid_cursor,
)


class LibraryService:
    def __init__(
        self,
        *,
        repository: LibraryRepository,
        files: FileService,
        catalog: CatalogService,
        session: AsyncSession,
    ) -> None:
        self._repository = repository
        self._files = files
        self._catalog = catalog
        self._session = session

    async def get_progress(
        self, *, user_id: UUID, roles: tuple[str, ...], content_file_id: UUID
    ) -> ReadingProgressView:
        document = await self._files.require_readable_document(
            association_id=content_file_id, roles=roles
        )
        progress = await self._repository.get_progress(
            user_id=user_id, content_file_id=content_file_id
        )
        return _progress_view(document, progress)

    async def save_progress(
        self,
        *,
        user_id: UUID,
        roles: tuple[str, ...],
        content_file_id: UUID,
        current_page: int,
    ) -> ReadingProgressView:
        document = await self._files.require_readable_document(
            association_id=content_file_id, roles=roles
        )
        _validate_page(current_page, document.page_count)
        progress = await self._repository.save_progress(
            user_id=user_id,
            content_file_id=content_file_id,
            current_page=current_page,
            page_count=document.page_count,
        )
        await self._session.commit()
        return _progress_view(document, progress)

    async def get_bookmarks(
        self, *, user_id: UUID, roles: tuple[str, ...], content_file_id: UUID
    ) -> PageBookmarkList:
        document = await self._files.require_readable_document(
            association_id=content_file_id, roles=roles
        )
        bookmarks = await self._repository.list_bookmarks(
            user_id=user_id,
            content_file_id=content_file_id,
            maximum_page=document.page_count,
        )
        return PageBookmarkList(items=[_bookmark_view(item) for item in bookmarks])

    async def add_bookmark(
        self,
        *,
        user_id: UUID,
        roles: tuple[str, ...],
        content_file_id: UUID,
        page_number: int,
    ) -> PageBookmarkView:
        document = await self._files.require_readable_document(
            association_id=content_file_id, roles=roles
        )
        _validate_page(page_number, document.page_count)
        bookmark = await self._repository.add_bookmark(
            user_id=user_id,
            content_file_id=content_file_id,
            page_number=page_number,
        )
        await self._session.commit()
        return _bookmark_view(bookmark)

    async def remove_bookmark(
        self,
        *,
        user_id: UUID,
        roles: tuple[str, ...],
        content_file_id: UUID,
        page_number: int,
    ) -> None:
        document = await self._files.require_readable_document(
            association_id=content_file_id, roles=roles
        )
        _validate_page(page_number, document.page_count)
        await self._repository.remove_bookmark(
            user_id=user_id,
            content_file_id=content_file_id,
            page_number=page_number,
        )
        await self._session.commit()

    async def sync_reading_state(
        self,
        *,
        user_id: UUID,
        roles: tuple[str, ...],
        content_file_id: UUID,
        request: ReadingStateSyncRequest,
    ) -> ReadingStateSyncResult:
        document = await self._files.require_readable_document(
            association_id=content_file_id, roles=roles
        )
        if request.last_page is not None:
            _validate_page(request.last_page, document.page_count)
        if request.furthest_page is not None:
            _validate_page(request.furthest_page, document.page_count)
        for operation in request.bookmark_operations:
            _validate_page(operation.page_number, document.page_count)

        applied = await self._repository.record_sync_mutation(
            user_id=user_id,
            content_file_id=content_file_id,
            client_mutation_id=request.client_mutation_id,
        )
        if applied:
            progress = await self._repository.merge_progress(
                user_id=user_id,
                content_file_id=content_file_id,
                last_page=request.last_page,
                furthest_page=request.furthest_page,
                client_updated_at=request.client_updated_at,
                page_count=document.page_count,
            )
            ordered_ops = sorted(
                request.bookmark_operations,
                key=lambda item: item.client_timestamp,
            )
            for operation in ordered_ops:
                if operation.action == "add":
                    await self._repository.add_bookmark(
                        user_id=user_id,
                        content_file_id=content_file_id,
                        page_number=operation.page_number,
                    )
                else:
                    await self._repository.remove_bookmark(
                        user_id=user_id,
                        content_file_id=content_file_id,
                        page_number=operation.page_number,
                    )
            await self._session.commit()
        else:
            progress = await self._repository.get_progress(
                user_id=user_id, content_file_id=content_file_id
            )
        bookmarks = await self._repository.list_bookmarks(
            user_id=user_id,
            content_file_id=content_file_id,
            maximum_page=document.page_count,
        )
        return ReadingStateSyncResult(
            client_mutation_id=request.client_mutation_id,
            applied=applied,
            progress=_progress_view(document, progress),
            bookmarks=[_bookmark_view(item) for item in bookmarks],
        )

    async def list_workspace_bookmarks(
        self,
        *,
        user_id: UUID,
        roles: tuple[str, ...],
        locale: LocaleCode,
        cursor: str | None,
        limit: int,
    ) -> WorkspaceBookmarkPage:
        position = decode_uuid_cursor(cursor)
        visible: list[tuple[PageBookmark, ReadableDocument]] = []
        # Skip inaccessible/removed documents without leaking their metadata.
        while len(visible) <= limit:
            rows = await self._repository.list_workspace_bookmarks(
                user_id=user_id, cursor=position, limit=limit + 1
            )
            if not rows:
                break
            documents = await self._files.readable_documents(
                association_ids=[row.content_file_id for row in rows], roles=roles
            )
            for row in rows:
                position = row.id
                document = documents.get(row.content_file_id)
                if document is None:
                    continue
                if row.page_number <= document.page_count:
                    visible.append((row, document))
                if len(visible) > limit:
                    break
            if len(rows) < limit + 1:
                break
        next_cursor = encode_uuid_cursor(visible[limit - 1][0].id) if len(visible) > limit else None
        titles = await self._catalog.titles_for_visible_content(
            [document.content_id for _, document in visible[:limit]], locale=locale
        )
        return WorkspaceBookmarkPage(
            items=[
                WorkspaceBookmarkView(
                    id=row.id,
                    content_id=document.content_id,
                    content_title=titles.get(document.content_id),
                    content_file_id=row.content_file_id,
                    page_number=row.page_number,
                    created_at=row.created_at,
                )
                for row, document in visible[:limit]
            ],
            next_cursor=next_cursor,
        )

    async def create_note(
        self, *, user_id: UUID, roles: tuple[str, ...], request: NoteInput
    ) -> NoteView:
        content_id = await self._validate_note_attachment(request, roles=roles)
        note = await self._repository.create_note(
            user_id=user_id,
            title=request.title.strip(),
            body=request.body.strip(),
            content_id=content_id,
            content_file_id=request.content_file_id,
            page_number=request.page_number,
        )
        await self._session.commit()
        return _note_view(note)

    async def get_note(self, *, user_id: UUID, note_id: UUID) -> NoteView:
        note = await self._repository.get_note(user_id=user_id, note_id=note_id)
        if note is None:
            raise NotFoundError("The note was not found.")
        return _note_view(note)

    async def list_notes(
        self,
        *,
        user_id: UUID,
        cursor: str | None,
        limit: int,
        query: str | None,
        content_id: UUID | None,
    ) -> NotePage:
        rows = await self._repository.list_notes(
            user_id=user_id,
            cursor=decode_datetime_cursor(cursor),
            limit=limit + 1,
            query=query.strip() if query else None,
            content_id=content_id,
        )
        visible = rows[:limit]
        next_cursor = (
            encode_datetime_cursor(visible[-1].created_at, visible[-1].id)
            if len(rows) > limit
            else None
        )
        return NotePage(items=[_note_view(row) for row in visible], next_cursor=next_cursor)

    async def update_note(
        self,
        *,
        user_id: UUID,
        roles: tuple[str, ...],
        note_id: UUID,
        request: NoteInput,
    ) -> NoteView:
        note = await self._repository.get_note(user_id=user_id, note_id=note_id)
        if note is None:
            raise NotFoundError("The note was not found.")
        content_id = await self._validate_note_attachment(request, roles=roles)
        note.title = request.title.strip()
        note.body = request.body.strip()
        note.content_id = content_id
        note.content_file_id = request.content_file_id
        note.page_number = request.page_number
        note.updated_at = datetime.now(UTC)
        await self._session.commit()
        return _note_view(note)

    async def delete_note(self, *, user_id: UUID, note_id: UUID) -> None:
        if not await self._repository.delete_note(user_id=user_id, note_id=note_id):
            raise NotFoundError("The note was not found.")
        await self._session.commit()

    async def _validate_note_attachment(
        self, request: NoteInput, *, roles: tuple[str, ...]
    ) -> UUID | None:
        content_id = request.content_id
        if request.content_file_id is not None:
            document = await self._files.require_readable_document(
                association_id=request.content_file_id, roles=roles
            )
            if content_id is not None and content_id != document.content_id:
                raise InvalidRequestError(
                    code="note_file_content_mismatch",
                    detail="The PDF does not belong to the selected content.",
                )
            _validate_page(request.page_number or 0, document.page_count)
            content_id = document.content_id
        if content_id is not None:
            await self._catalog.require_visible_content(content_id)
        return content_id


def _validate_page(page_number: int, page_count: int) -> None:
    if page_number < 1 or page_number > page_count:
        raise InvalidRequestError(
            code="invalid_page_number",
            detail=f"Page number must be between 1 and {page_count}.",
        )


def _progress_view(
    document: ReadableDocument, progress: ReadingProgress | None
) -> ReadingProgressView:
    if progress is None:
        return ReadingProgressView(
            content_file_id=document.association_id,
            last_page=1,
            furthest_page=0,
            page_count=document.page_count,
            progress_percentage=0,
            updated_at=None,
        )
    last_page = min(progress.last_page, document.page_count)
    furthest_page = min(progress.furthest_page, document.page_count)
    return ReadingProgressView(
        content_file_id=document.association_id,
        last_page=last_page,
        furthest_page=furthest_page,
        page_count=document.page_count,
        progress_percentage=round(furthest_page / document.page_count * 100, 2),
        updated_at=progress.updated_at,
    )


def _bookmark_view(bookmark: PageBookmark) -> PageBookmarkView:
    return PageBookmarkView(
        id=bookmark.id,
        content_file_id=bookmark.content_file_id,
        page_number=bookmark.page_number,
        created_at=bookmark.created_at,
    )


def _note_view(note: PersonalNote) -> NoteView:
    return NoteView(
        id=note.id,
        title=note.title,
        body=note.body,
        content_id=note.content_id,
        content_file_id=note.content_file_id,
        page_number=note.page_number,
        created_at=note.created_at,
        updated_at=note.updated_at,
    )
