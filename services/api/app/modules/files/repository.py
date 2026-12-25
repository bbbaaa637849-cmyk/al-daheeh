from __future__ import annotations

from datetime import UTC, datetime
from uuid import UUID, uuid4

from sqlalchemy import and_, delete, exists, func, or_, select
from sqlalchemy.dialects.postgresql import insert
from sqlalchemy.ext.asyncio import AsyncSession

from app.modules.catalog.models import ContentItem, ContentTranslation
from app.modules.files.models import (
    ContentFile,
    Favorite,
    OcrJob,
    RecentContentView,
    StoredFile,
    StoredFileOcrPage,
)
from app.shared.pagination import DateTimeCursor


class FileRepository:
    def __init__(self, session: AsyncSession) -> None:
        self._session = session

    async def create_file(
        self,
        *,
        storage_key: str,
        original_filename: str,
        size_bytes: int,
        sha256: str,
        page_count: int,
        text_available: bool,
        created_by_user_id: UUID,
    ) -> StoredFile:
        stored = StoredFile(
            id=uuid4(),
            storage_key=storage_key,
            original_filename=original_filename,
            mime_type="application/pdf",
            size_bytes=size_bytes,
            sha256=sha256,
            state="ready",
            page_count=page_count,
            text_available=text_available,
            ocr_status="not_needed" if text_available else "not_requested",
            created_by_user_id=created_by_user_id,
        )
        self._session.add(stored)
        await self._session.flush()
        return stored

    async def link_file(
        self,
        *,
        content_id: UUID,
        file_id: UUID,
        locale: str,
        purpose: str,
        sort_order: int,
        start_page: int | None = None,
        end_page: int | None = None,
        label: str | None = None,
    ) -> ContentFile:
        association = ContentFile(
            id=uuid4(),
            content_id=content_id,
            file_id=file_id,
            locale=locale,
            purpose=purpose,
            sort_order=sort_order,
            start_page=start_page,
            end_page=end_page,
            label=label,
        )
        self._session.add(association)
        await self._session.flush()
        return association

    async def get_association(self, association_id: UUID) -> ContentFile | None:
        return await self._session.get(ContentFile, association_id)

    async def associations_with_files(
        self, association_ids: list[UUID]
    ) -> list[tuple[ContentFile, StoredFile]]:
        if not association_ids:
            return []
        rows = (
            await self._session.execute(
                select(ContentFile, StoredFile)
                .join(StoredFile, StoredFile.id == ContentFile.file_id)
                .where(
                    ContentFile.id.in_(association_ids),
                    StoredFile.state == "ready",
                )
            )
        ).all()
        return [(association, stored) for association, stored in rows]

    async def get_file(self, file_id: UUID) -> StoredFile | None:
        return await self._session.get(StoredFile, file_id)

    async def get_file_by_sha256(self, sha256: str) -> StoredFile | None:
        return (
            (
                await self._session.execute(
                    select(StoredFile).where(
                        StoredFile.sha256 == sha256,
                        StoredFile.state == "ready",
                    )
                )
            )
            .scalars()
            .first()
        )

    async def content_ids_for_file(self, file_id: UUID) -> list[UUID]:
        return list(
            (
                await self._session.scalars(
                    select(ContentFile.content_id).where(ContentFile.file_id == file_id)
                )
            ).all()
        )

    async def files_for_content(
        self, content_ids: list[UUID]
    ) -> dict[UUID, list[tuple[ContentFile, StoredFile]]]:
        if not content_ids:
            return {}
        rows = (
            await self._session.execute(
                select(ContentFile, StoredFile)
                .join(StoredFile, StoredFile.id == ContentFile.file_id)
                .where(
                    ContentFile.content_id.in_(content_ids),
                    StoredFile.state == "ready",
                )
                .order_by(ContentFile.sort_order, ContentFile.id)
            )
        ).all()
        grouped: dict[UUID, list[tuple[ContentFile, StoredFile]]] = {}
        for association, stored in rows:
            grouped.setdefault(association.content_id, []).append((association, stored))
        return grouped

    async def accessible_file(self, file_id: UUID, *, allow_unpublished: bool) -> StoredFile | None:
        statement = (
            select(StoredFile)
            .join(ContentFile, ContentFile.file_id == StoredFile.id)
            .join(ContentItem, ContentItem.id == ContentFile.content_id)
            .where(StoredFile.id == file_id, StoredFile.state == "ready")
        )
        if not allow_unpublished:
            statement = statement.where(ContentItem.status == "published")
        return (await self._session.execute(statement)).scalars().first()

    async def replace_association_file(self, association: ContentFile, new_file_id: UUID) -> UUID:
        previous = association.file_id
        association.file_id = new_file_id
        await self._session.flush()
        return previous

    async def delete_association(self, association: ContentFile) -> UUID:
        file_id = association.file_id
        await self._session.delete(association)
        await self._session.flush()
        return file_id

    async def reference_count(self, file_id: UUID) -> int:
        count = await self._session.scalar(
            select(func.count()).select_from(ContentFile).where(ContentFile.file_id == file_id)
        )
        return int(count or 0)

    async def remove_file_row(self, stored: StoredFile) -> None:
        await self._session.delete(stored)
        await self._session.flush()

    async def add_favorite(self, *, user_id: UUID, content_id: UUID) -> None:
        await self._session.execute(
            insert(Favorite)
            .values(id=uuid4(), user_id=user_id, content_id=content_id)
            .on_conflict_do_nothing(constraint="uq_favorites_user_content")
        )

    async def remove_favorite(self, *, user_id: UUID, content_id: UUID) -> None:
        await self._session.execute(
            delete(Favorite).where(
                Favorite.user_id == user_id,
                Favorite.content_id == content_id,
            )
        )

    async def list_favorites(
        self,
        *,
        user_id: UUID,
        cursor: UUID | None,
        limit: int,
        kind: str | None = None,
        query: str | None = None,
    ) -> list[Favorite]:
        statement = (
            select(Favorite)
            .join(ContentItem, Favorite.content_id == ContentItem.id)
            .where(Favorite.user_id == user_id, ContentItem.status == "published")
            .order_by(Favorite.id)
            .limit(limit)
        )
        if cursor is not None:
            statement = statement.where(Favorite.id > cursor)
        if kind is not None:
            statement = statement.where(ContentItem.kind == kind)
        if query:
            escaped = query.replace("\\", "\\\\").replace("%", "\\%").replace("_", "\\_")
            statement = statement.where(
                exists(
                    select(ContentTranslation.id).where(
                        ContentTranslation.content_id == ContentItem.id,
                        ContentTranslation.title.ilike(f"%{escaped}%", escape="\\"),
                    )
                )
            )
        return list((await self._session.scalars(statement)).all())

    async def favorite_ids_for_content(
        self, *, user_id: UUID, content_ids: list[UUID]
    ) -> set[UUID]:
        if not content_ids:
            return set()
        return set(
            (
                await self._session.scalars(
                    select(Favorite.content_id).where(
                        Favorite.user_id == user_id,
                        Favorite.content_id.in_(content_ids),
                    )
                )
            ).all()
        )

    async def track_view(self, *, user_id: UUID, content_id: UUID) -> None:
        statement = insert(RecentContentView).values(
            id=uuid4(),
            user_id=user_id,
            content_id=content_id,
            view_count=1,
            last_viewed_at=datetime.now(UTC),
        )
        await self._session.execute(
            statement.on_conflict_do_update(
                constraint="uq_recent_content_views_user_content",
                set_={
                    "view_count": RecentContentView.view_count + 1,
                    "last_viewed_at": datetime.now(UTC),
                },
            )
        )

    async def recent_content_ids(self, *, user_id: UUID, limit: int) -> list[UUID]:
        return list(
            (
                await self._session.scalars(
                    select(RecentContentView.content_id)
                    .where(RecentContentView.user_id == user_id)
                    .order_by(RecentContentView.last_viewed_at.desc())
                    .limit(limit)
                )
            ).all()
        )

    async def list_recent_content(
        self,
        *,
        user_id: UUID,
        cursor: DateTimeCursor | None,
        limit: int,
        query: str | None,
    ) -> list[RecentContentView]:
        statement = (
            select(RecentContentView)
            .join(ContentItem, RecentContentView.content_id == ContentItem.id)
            .where(RecentContentView.user_id == user_id, ContentItem.status == "published")
            .order_by(RecentContentView.last_viewed_at.desc(), RecentContentView.id.desc())
            .limit(limit)
        )
        if cursor is not None:
            statement = statement.where(
                or_(
                    RecentContentView.last_viewed_at < cursor.instant,
                    and_(
                        RecentContentView.last_viewed_at == cursor.instant,
                        RecentContentView.id < cursor.id,
                    ),
                )
            )
        if query:
            escaped = query.replace("\\", "\\\\").replace("%", "\\%").replace("_", "\\_")
            statement = statement.where(
                exists(
                    select(ContentTranslation.id).where(
                        ContentTranslation.content_id == ContentItem.id,
                        ContentTranslation.title.ilike(f"%{escaped}%", escape="\\"),
                    )
                )
            )
        return list((await self._session.scalars(statement)).all())

    async def count_ocr_pages(self, stored_file_id: UUID) -> int:
        count = await self._session.scalar(
            select(func.count())
            .select_from(StoredFileOcrPage)
            .where(StoredFileOcrPage.stored_file_id == stored_file_id)
        )
        return int(count or 0)

    async def list_ocr_pages(self, stored_file_id: UUID) -> list[StoredFileOcrPage]:
        return list(
            (
                await self._session.scalars(
                    select(StoredFileOcrPage)
                    .where(StoredFileOcrPage.stored_file_id == stored_file_id)
                    .order_by(StoredFileOcrPage.page_number)
                )
            ).all()
        )

    async def replace_ocr_pages(
        self,
        *,
        stored_file_id: UUID,
        pages: list[tuple[int, str]],
        ocr_version: str,
    ) -> None:
        await self._session.execute(
            delete(StoredFileOcrPage).where(StoredFileOcrPage.stored_file_id == stored_file_id)
        )
        now = datetime.now(UTC)
        for page_number, text in pages:
            self._session.add(
                StoredFileOcrPage(
                    id=uuid4(),
                    stored_file_id=stored_file_id,
                    page_number=page_number,
                    text=text,
                    ocr_version=ocr_version,
                    created_at=now,
                )
            )
        await self._session.flush()

    async def search_ocr_pages(
        self,
        *,
        stored_file_id: UUID,
        query: str,
        limit: int,
    ) -> list[StoredFileOcrPage]:
        escaped = query.replace("\\", "\\\\").replace("%", "\\%").replace("_", "\\_")
        pattern = f"%{escaped}%"
        return list(
            (
                await self._session.scalars(
                    select(StoredFileOcrPage)
                    .where(
                        StoredFileOcrPage.stored_file_id == stored_file_id,
                        StoredFileOcrPage.text.ilike(pattern, escape="\\"),
                    )
                    .order_by(StoredFileOcrPage.page_number)
                    .limit(limit)
                )
            ).all()
        )

    async def active_ocr_job(self, stored_file_id: UUID) -> OcrJob | None:
        return (
            await self._session.scalars(
                select(OcrJob)
                .where(
                    OcrJob.stored_file_id == stored_file_id,
                    OcrJob.status.in_(("queued", "processing")),
                )
                .limit(1)
            )
        ).first()

    async def enqueue_ocr_job(
        self,
        *,
        stored_file_id: UUID,
        requested_by_user_id: UUID,
        max_attempts: int,
    ) -> OcrJob:
        now = datetime.now(UTC)
        job = OcrJob(
            id=uuid4(),
            stored_file_id=stored_file_id,
            requested_by_user_id=requested_by_user_id,
            status="queued",
            attempts=0,
            max_attempts=max_attempts,
            available_at=now,
            created_at=now,
            updated_at=now,
        )
        self._session.add(job)
        await self._session.flush()
        return job

    async def claim_next_ocr_job(self, *, worker_id: str, lease_seconds: int) -> OcrJob | None:
        now = datetime.now(UTC)
        job = (
            await self._session.scalars(
                select(OcrJob)
                .where(
                    or_(
                        and_(OcrJob.status == "queued", OcrJob.available_at <= now),
                        and_(
                            OcrJob.status == "processing",
                            OcrJob.leased_until.is_not(None),
                            OcrJob.leased_until <= now,
                        ),
                    )
                )
                .order_by(OcrJob.available_at, OcrJob.created_at, OcrJob.id)
                .with_for_update(skip_locked=True)
                .limit(1)
            )
        ).first()
        if job is None:
            return None
        from datetime import timedelta

        job.status = "processing"
        job.attempts += 1
        job.lease_owner = worker_id
        job.leased_until = now + timedelta(seconds=lease_seconds)
        job.updated_at = now
        stored = await self.get_file(job.stored_file_id)
        if stored is not None:
            stored.ocr_status = "processing"
            stored.ocr_error_detail = None
        await self._session.flush()
        return job
