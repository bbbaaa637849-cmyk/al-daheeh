from __future__ import annotations

from collections.abc import Sequence
from datetime import UTC, datetime
from uuid import UUID, uuid4

from sqlalchemy import delete, exists, or_, select, tuple_
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy.sql.elements import ColumnElement

from app.modules.catalog.models import (
    Chapter,
    ChapterTranslation,
    ContentItem,
    ContentTranslation,
    EducationalCategory,
    EducationalCategoryTranslation,
    Subject,
    SubjectTranslation,
)
from app.modules.catalog.schemas import (
    ContentTranslationInput,
    NamedTranslationInput,
)
from app.shared.pagination import SortCursor


class CatalogRepository:
    def __init__(self, session: AsyncSession) -> None:
        self._session = session

    async def get_subject(
        self, subject_id: UUID, *, published_only: bool = False
    ) -> Subject | None:
        statement = select(Subject).where(Subject.id == subject_id)
        if published_only:
            statement = statement.where(Subject.status == "published")
        return (await self._session.execute(statement)).scalar_one_or_none()

    async def list_subjects(
        self,
        *,
        cursor: SortCursor | None,
        limit: int,
        published_only: bool,
        query: str | None = None,
        status: str | None = None,
    ) -> list[Subject]:
        statement = select(Subject).order_by(Subject.sort_order, Subject.id).limit(limit)
        if published_only:
            statement = statement.where(Subject.status == "published")
        elif status is not None:
            statement = statement.where(Subject.status == status)
        if query:
            escaped = query.replace("\\", "\\\\").replace("%", "\\%").replace("_", "\\_")
            statement = statement.where(
                exists(
                    select(SubjectTranslation.id).where(
                        SubjectTranslation.subject_id == Subject.id,
                        SubjectTranslation.name.ilike(f"%{escaped}%", escape="\\"),
                    )
                )
            )
        if cursor is not None:
            statement = statement.where(
                tuple_(Subject.sort_order, Subject.id) > (cursor.sort_order, cursor.id)
            )
        return list((await self._session.scalars(statement)).all())

    async def create_subject(
        self,
        *,
        status: str,
        sort_order: int,
        translations: list[NamedTranslationInput],
    ) -> Subject:
        subject = Subject(id=uuid4(), status=status, sort_order=sort_order)
        self._session.add(subject)
        await self._session.flush()
        await self.replace_subject_translations(subject.id, translations)
        return subject

    async def replace_subject_translations(
        self, subject_id: UUID, translations: list[NamedTranslationInput]
    ) -> None:
        await self._session.execute(
            delete(SubjectTranslation).where(SubjectTranslation.subject_id == subject_id)
        )
        self._session.add_all(
            [
                SubjectTranslation(
                    id=uuid4(),
                    subject_id=subject_id,
                    locale=item.locale,
                    name=item.name,
                    description=item.description,
                )
                for item in translations
            ]
        )
        await self._session.flush()

    async def subject_translations(
        self, subject_ids: list[UUID]
    ) -> dict[UUID, list[SubjectTranslation]]:
        if not subject_ids:
            return {}
        rows = (
            await self._session.scalars(
                select(SubjectTranslation)
                .where(SubjectTranslation.subject_id.in_(subject_ids))
                .order_by(SubjectTranslation.locale)
            )
        ).all()
        return _group_by(rows, "subject_id")

    async def get_category(
        self, category_id: UUID, *, published_only: bool = False
    ) -> EducationalCategory | None:
        statement = select(EducationalCategory).where(EducationalCategory.id == category_id)
        if published_only:
            statement = statement.where(EducationalCategory.status == "published")
        return (await self._session.execute(statement)).scalar_one_or_none()

    async def list_categories(
        self,
        *,
        cursor: SortCursor | None,
        limit: int,
        published_only: bool,
        query: str | None = None,
        status: str | None = None,
    ) -> list[EducationalCategory]:
        statement = (
            select(EducationalCategory)
            .order_by(EducationalCategory.sort_order, EducationalCategory.id)
            .limit(limit)
        )
        if published_only:
            statement = statement.where(EducationalCategory.status == "published")
        elif status is not None:
            statement = statement.where(EducationalCategory.status == status)
        if query:
            escaped = query.replace("\\", "\\\\").replace("%", "\\%").replace("_", "\\_")
            statement = statement.where(
                exists(
                    select(EducationalCategoryTranslation.id).where(
                        EducationalCategoryTranslation.category_id == EducationalCategory.id,
                        EducationalCategoryTranslation.name.ilike(f"%{escaped}%", escape="\\"),
                    )
                )
            )
        if cursor is not None:
            statement = statement.where(
                tuple_(EducationalCategory.sort_order, EducationalCategory.id)
                > (cursor.sort_order, cursor.id)
            )
        return list((await self._session.scalars(statement)).all())

    async def create_category(
        self,
        *,
        status: str,
        sort_order: int,
        translations: list[NamedTranslationInput],
    ) -> EducationalCategory:
        category = EducationalCategory(id=uuid4(), status=status, sort_order=sort_order)
        self._session.add(category)
        await self._session.flush()
        await self.replace_category_translations(category.id, translations)
        return category

    async def replace_category_translations(
        self, category_id: UUID, translations: list[NamedTranslationInput]
    ) -> None:
        await self._session.execute(
            delete(EducationalCategoryTranslation).where(
                EducationalCategoryTranslation.category_id == category_id
            )
        )
        self._session.add_all(
            [
                EducationalCategoryTranslation(
                    id=uuid4(),
                    category_id=category_id,
                    locale=item.locale,
                    name=item.name,
                    description=item.description,
                )
                for item in translations
            ]
        )
        await self._session.flush()

    async def category_translations(
        self, category_ids: list[UUID]
    ) -> dict[UUID, list[EducationalCategoryTranslation]]:
        if not category_ids:
            return {}
        rows = (
            await self._session.scalars(
                select(EducationalCategoryTranslation)
                .where(EducationalCategoryTranslation.category_id.in_(category_ids))
                .order_by(EducationalCategoryTranslation.locale)
            )
        ).all()
        return _group_by(rows, "category_id")

    async def get_chapter(
        self, chapter_id: UUID, *, published_only: bool = False
    ) -> Chapter | None:
        statement = select(Chapter).where(Chapter.id == chapter_id)
        if published_only:
            statement = statement.where(Chapter.status == "published")
        return (await self._session.execute(statement)).scalar_one_or_none()

    async def list_chapters(
        self,
        *,
        subject_id: UUID | None,
        cursor: SortCursor | None,
        limit: int,
        published_only: bool,
        query: str | None = None,
        status: str | None = None,
    ) -> list[Chapter]:
        statement = select(Chapter).order_by(Chapter.sort_order, Chapter.id).limit(limit)
        if subject_id is not None:
            statement = statement.where(Chapter.subject_id == subject_id)
        if published_only:
            statement = statement.where(Chapter.status == "published")
        elif status is not None:
            statement = statement.where(Chapter.status == status)
        if query:
            escaped = query.replace("\\", "\\\\").replace("%", "\\%").replace("_", "\\_")
            statement = statement.where(
                exists(
                    select(ChapterTranslation.id).where(
                        ChapterTranslation.chapter_id == Chapter.id,
                        ChapterTranslation.name.ilike(f"%{escaped}%", escape="\\"),
                    )
                )
            )
        if cursor is not None:
            statement = statement.where(
                tuple_(Chapter.sort_order, Chapter.id) > (cursor.sort_order, cursor.id)
            )
        return list((await self._session.scalars(statement)).all())

    async def create_chapter(
        self,
        *,
        subject_id: UUID,
        status: str,
        sort_order: int,
        translations: list[NamedTranslationInput],
    ) -> Chapter:
        chapter = Chapter(
            id=uuid4(),
            subject_id=subject_id,
            status=status,
            sort_order=sort_order,
        )
        self._session.add(chapter)
        await self._session.flush()
        await self.replace_chapter_translations(chapter.id, translations)
        return chapter

    async def replace_chapter_translations(
        self, chapter_id: UUID, translations: list[NamedTranslationInput]
    ) -> None:
        await self._session.execute(
            delete(ChapterTranslation).where(ChapterTranslation.chapter_id == chapter_id)
        )
        self._session.add_all(
            [
                ChapterTranslation(
                    id=uuid4(),
                    chapter_id=chapter_id,
                    locale=item.locale,
                    name=item.name,
                    description=item.description,
                )
                for item in translations
            ]
        )
        await self._session.flush()

    async def chapter_translations(
        self, chapter_ids: list[UUID]
    ) -> dict[UUID, list[ChapterTranslation]]:
        if not chapter_ids:
            return {}
        rows = (
            await self._session.scalars(
                select(ChapterTranslation)
                .where(ChapterTranslation.chapter_id.in_(chapter_ids))
                .order_by(ChapterTranslation.locale)
            )
        ).all()
        return _group_by(rows, "chapter_id")

    async def get_content(
        self, content_id: UUID, *, published_only: bool = False
    ) -> ContentItem | None:
        statement = select(ContentItem).where(ContentItem.id == content_id)
        if published_only:
            statement = statement.where(*published_content_conditions())
        return (await self._session.execute(statement)).scalar_one_or_none()

    async def published_content_ids(self, content_ids: list[UUID]) -> set[UUID]:
        if not content_ids:
            return set()
        return set(
            (
                await self._session.scalars(
                    select(ContentItem.id).where(
                        ContentItem.id.in_(content_ids), *published_content_conditions()
                    )
                )
            ).all()
        )

    async def list_content(
        self,
        *,
        cursor: SortCursor | None,
        limit: int,
        published_only: bool,
        kind: str | None = None,
        subject_id: UUID | None = None,
        chapter_id: UUID | None = None,
        category_id: UUID | None = None,
        query: str | None = None,
        content_ids: list[UUID] | None = None,
        status: str | None = None,
    ) -> list[ContentItem]:
        statement = (
            select(ContentItem).order_by(ContentItem.sort_order, ContentItem.id).limit(limit)
        )
        if published_only:
            statement = statement.where(*published_content_conditions())
        elif status is not None:
            statement = statement.where(ContentItem.status == status)
        if kind is not None:
            statement = statement.where(ContentItem.kind == kind)
        if subject_id is not None:
            statement = statement.where(ContentItem.subject_id == subject_id)
        if chapter_id is not None:
            statement = statement.where(ContentItem.chapter_id == chapter_id)
        if category_id is not None:
            statement = statement.where(ContentItem.category_id == category_id)
        if content_ids is not None:
            if not content_ids:
                return []
            statement = statement.where(ContentItem.id.in_(content_ids))
        if cursor is not None:
            statement = statement.where(
                tuple_(ContentItem.sort_order, ContentItem.id) > (cursor.sort_order, cursor.id)
            )
        if query:
            escaped = query.replace("\\", "\\\\").replace("%", "\\%").replace("_", "\\_")
            pattern = f"%{escaped}%"
            statement = statement.where(
                exists(
                    select(ContentTranslation.id).where(
                        ContentTranslation.content_id == ContentItem.id,
                        or_(
                            ContentTranslation.title.ilike(pattern, escape="\\"),
                            ContentTranslation.description.ilike(pattern, escape="\\"),
                            ContentTranslation.body.ilike(pattern, escape="\\"),
                        ),
                    )
                )
            )
        return list((await self._session.scalars(statement)).all())

    async def create_content(
        self,
        *,
        kind: str,
        subject_id: UUID,
        chapter_id: UUID | None,
        category_id: UUID | None,
        status: str,
        sort_order: int,
        translations: list[ContentTranslationInput],
    ) -> ContentItem:
        now = datetime.now(UTC)
        content = ContentItem(
            id=uuid4(),
            kind=kind,
            subject_id=subject_id,
            chapter_id=chapter_id,
            category_id=category_id,
            status=status,
            sort_order=sort_order,
            published_at=now if status == "published" else None,
        )
        self._session.add(content)
        await self._session.flush()
        await self.replace_content_translations(content.id, translations)
        return content

    async def replace_content_translations(
        self, content_id: UUID, translations: list[ContentTranslationInput]
    ) -> None:
        await self._session.execute(
            delete(ContentTranslation).where(ContentTranslation.content_id == content_id)
        )
        self._session.add_all(
            [
                ContentTranslation(
                    id=uuid4(),
                    content_id=content_id,
                    locale=item.locale,
                    title=item.title,
                    description=item.description,
                    body=item.body,
                )
                for item in translations
            ]
        )
        await self._session.flush()

    async def content_translations(
        self, content_ids: list[UUID]
    ) -> dict[UUID, list[ContentTranslation]]:
        if not content_ids:
            return {}
        rows = (
            await self._session.scalars(
                select(ContentTranslation)
                .where(ContentTranslation.content_id.in_(content_ids))
                .order_by(ContentTranslation.locale)
            )
        ).all()
        return _group_by(rows, "content_id")

    async def touch(self, model: Subject | EducationalCategory | Chapter | ContentItem) -> None:
        model.updated_at = datetime.now(UTC)
        await self._session.flush()


def published_content_conditions() -> tuple[ColumnElement[bool], ...]:
    return (
        ContentItem.status == "published",
        exists(
            select(Subject.id).where(
                Subject.id == ContentItem.subject_id,
                Subject.status == "published",
            )
        ),
        or_(
            ContentItem.chapter_id.is_(None),
            exists(
                select(Chapter.id).where(
                    Chapter.id == ContentItem.chapter_id,
                    Chapter.status == "published",
                )
            ),
        ),
        or_(
            ContentItem.category_id.is_(None),
            exists(
                select(EducationalCategory.id).where(
                    EducationalCategory.id == ContentItem.category_id,
                    EducationalCategory.status == "published",
                )
            ),
        ),
    )


def _group_by[T](rows: Sequence[T], attribute: str) -> dict[UUID, list[T]]:
    grouped: dict[UUID, list[T]] = {}
    for row in rows:
        key = getattr(row, attribute)
        grouped.setdefault(key, []).append(row)
    return grouped
