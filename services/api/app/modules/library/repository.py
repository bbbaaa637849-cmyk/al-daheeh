from __future__ import annotations

from datetime import UTC, datetime
from uuid import UUID, uuid4

from sqlalchemy import and_, delete, func, or_, select
from sqlalchemy.dialects.postgresql import insert
from sqlalchemy.ext.asyncio import AsyncSession

from app.modules.library.models import (
    PageBookmark,
    PersonalNote,
    ReadingProgress,
    ReadingSyncMutation,
)
from app.shared.pagination import DateTimeCursor


class LibraryRepository:
    def __init__(self, session: AsyncSession) -> None:
        self._session = session

    async def get_progress(self, *, user_id: UUID, content_file_id: UUID) -> ReadingProgress | None:
        return (
            await self._session.scalars(
                select(ReadingProgress).where(
                    ReadingProgress.user_id == user_id,
                    ReadingProgress.content_file_id == content_file_id,
                )
            )
        ).first()

    async def save_progress(
        self,
        *,
        user_id: UUID,
        content_file_id: UUID,
        current_page: int,
        page_count: int,
    ) -> ReadingProgress:
        now = datetime.now(UTC)
        statement = insert(ReadingProgress).values(
            id=uuid4(),
            user_id=user_id,
            content_file_id=content_file_id,
            last_page=current_page,
            furthest_page=current_page,
            updated_at=now,
        )
        await self._session.execute(
            statement.on_conflict_do_update(
                constraint="uq_reading_progress_user_file",
                set_={
                    "last_page": current_page,
                    "furthest_page": func.least(
                        func.greatest(ReadingProgress.furthest_page, current_page),
                        page_count,
                    ),
                    "updated_at": now,
                },
            )
        )
        await self._session.flush()
        progress = await self.get_progress(user_id=user_id, content_file_id=content_file_id)
        if progress is None:  # pragma: no cover - protected by the upsert
            raise RuntimeError("Reading progress upsert did not return a row.")
        return progress

    async def record_sync_mutation(
        self,
        *,
        user_id: UUID,
        content_file_id: UUID,
        client_mutation_id: UUID,
    ) -> bool:
        statement = (
            insert(ReadingSyncMutation)
            .values(
                id=uuid4(),
                user_id=user_id,
                content_file_id=content_file_id,
                client_mutation_id=client_mutation_id,
                applied_at=datetime.now(UTC),
            )
            .on_conflict_do_nothing(constraint="uq_reading_sync_mutations_user_client")
            .returning(ReadingSyncMutation.id)
        )
        result = await self._session.execute(statement)
        return result.scalar_one_or_none() is not None

    async def merge_progress(
        self,
        *,
        user_id: UUID,
        content_file_id: UUID,
        last_page: int | None,
        furthest_page: int | None,
        client_updated_at: datetime | None,
        page_count: int,
    ) -> ReadingProgress | None:
        existing = (
            await self._session.scalars(
                select(ReadingProgress)
                .where(
                    ReadingProgress.user_id == user_id,
                    ReadingProgress.content_file_id == content_file_id,
                )
                .with_for_update()
            )
        ).first()
        if last_page is None and furthest_page is None:
            return existing
        now = datetime.now(UTC)
        candidate_furthest = min(
            max(
                existing.furthest_page if existing is not None else 0,
                furthest_page or 0,
                last_page or 0,
            ),
            page_count,
        )
        if existing is None:
            target_last = min(last_page or candidate_furthest, page_count)
            row = ReadingProgress(
                id=uuid4(),
                user_id=user_id,
                content_file_id=content_file_id,
                last_page=target_last,
                furthest_page=candidate_furthest,
                updated_at=now,
            )
            self._session.add(row)
            await self._session.flush()
            return row
        should_update_last = last_page is not None and (
            client_updated_at is None or client_updated_at >= existing.updated_at
        )
        new_last = (
            min(last_page, page_count)
            if should_update_last and last_page is not None
            else existing.last_page
        )
        if new_last != existing.last_page or candidate_furthest != existing.furthest_page:
            existing.last_page = new_last
            existing.furthest_page = candidate_furthest
            existing.updated_at = now
            await self._session.flush()
        return existing

    async def list_bookmarks(
        self, *, user_id: UUID, content_file_id: UUID, maximum_page: int
    ) -> list[PageBookmark]:
        return list(
            (
                await self._session.scalars(
                    select(PageBookmark)
                    .where(
                        PageBookmark.user_id == user_id,
                        PageBookmark.content_file_id == content_file_id,
                        PageBookmark.page_number <= maximum_page,
                    )
                    .order_by(PageBookmark.page_number)
                )
            ).all()
        )

    async def add_bookmark(
        self, *, user_id: UUID, content_file_id: UUID, page_number: int
    ) -> PageBookmark:
        await self._session.execute(
            insert(PageBookmark)
            .values(
                id=uuid4(),
                user_id=user_id,
                content_file_id=content_file_id,
                page_number=page_number,
            )
            .on_conflict_do_nothing(constraint="uq_page_bookmarks_user_file_page")
        )
        await self._session.flush()
        bookmark = (
            await self._session.scalars(
                select(PageBookmark).where(
                    PageBookmark.user_id == user_id,
                    PageBookmark.content_file_id == content_file_id,
                    PageBookmark.page_number == page_number,
                )
            )
        ).one()
        return bookmark

    async def remove_bookmark(
        self, *, user_id: UUID, content_file_id: UUID, page_number: int
    ) -> None:
        await self._session.execute(
            delete(PageBookmark).where(
                PageBookmark.user_id == user_id,
                PageBookmark.content_file_id == content_file_id,
                PageBookmark.page_number == page_number,
            )
        )

    async def list_workspace_bookmarks(
        self, *, user_id: UUID, cursor: UUID | None, limit: int
    ) -> list[PageBookmark]:
        statement = (
            select(PageBookmark)
            .where(PageBookmark.user_id == user_id)
            .order_by(PageBookmark.id)
            .limit(limit)
        )
        if cursor is not None:
            statement = statement.where(PageBookmark.id > cursor)
        return list((await self._session.scalars(statement)).all())

    async def create_note(
        self,
        *,
        user_id: UUID,
        title: str,
        body: str,
        content_id: UUID | None,
        content_file_id: UUID | None,
        page_number: int | None,
    ) -> PersonalNote:
        now = datetime.now(UTC)
        note = PersonalNote(
            id=uuid4(),
            user_id=user_id,
            title=title,
            body=body,
            content_id=content_id,
            content_file_id=content_file_id,
            page_number=page_number,
            created_at=now,
            updated_at=now,
        )
        self._session.add(note)
        await self._session.flush()
        return note

    async def get_note(self, *, user_id: UUID, note_id: UUID) -> PersonalNote | None:
        return (
            await self._session.scalars(
                select(PersonalNote).where(
                    PersonalNote.id == note_id, PersonalNote.user_id == user_id
                )
            )
        ).one_or_none()

    async def list_notes(
        self,
        *,
        user_id: UUID,
        cursor: DateTimeCursor | None,
        limit: int,
        query: str | None,
        content_id: UUID | None,
    ) -> list[PersonalNote]:
        statement = select(PersonalNote).where(PersonalNote.user_id == user_id)
        if cursor is not None:
            statement = statement.where(
                or_(
                    PersonalNote.created_at < cursor.instant,
                    and_(PersonalNote.created_at == cursor.instant, PersonalNote.id < cursor.id),
                )
            )
        if query:
            escaped = query.replace("\\", "\\\\").replace("%", "\\%").replace("_", "\\_")
            pattern = f"%{escaped}%"
            statement = statement.where(
                or_(
                    PersonalNote.title.ilike(pattern, escape="\\"),
                    PersonalNote.body.ilike(pattern, escape="\\"),
                )
            )
        if content_id is not None:
            statement = statement.where(PersonalNote.content_id == content_id)
        statement = statement.order_by(
            PersonalNote.created_at.desc(), PersonalNote.id.desc()
        ).limit(limit)
        return list((await self._session.scalars(statement)).all())

    async def delete_note(self, *, user_id: UUID, note_id: UUID) -> bool:
        result = await self._session.execute(
            delete(PersonalNote)
            .where(PersonalNote.id == note_id, PersonalNote.user_id == user_id)
            .returning(PersonalNote.id)
        )
        return result.scalar_one_or_none() is not None
