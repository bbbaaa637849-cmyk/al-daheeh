from __future__ import annotations

from collections.abc import Sequence
from datetime import UTC, datetime
from uuid import UUID, uuid4

from sqlalchemy import delete, exists, func, or_, select, tuple_
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy.sql.elements import ColumnElement

from app.modules.ai.models import DocumentIngestion
from app.modules.catalog.models import (
    Chapter,
    ChapterTranslation,
    ContentItem,
    ContentTranslation,
    EducationalCategory,
    EducationalCategoryTranslation,
    GradeLevel,
    GradeSubject,
    Subject,
    SubjectTranslation,
)
from app.modules.catalog.schemas import (
    ContentTranslationInput,
    NamedTranslationInput,
    SubjectAcademicMappingInput,
)
from app.shared.pagination import SortCursor


class CatalogRepository:
    def __init__(self, session: AsyncSession) -> None:
        self._session = session

    async def get_grade_level(
        self, grade_level_id: UUID, *, published_only: bool = False
    ) -> GradeLevel | None:
        statement = select(GradeLevel).where(GradeLevel.id == grade_level_id)
        if published_only:
            statement = statement.where(GradeLevel.status == "published")
        return (await self._session.execute(statement)).scalar_one_or_none()

    async def get_grade_level_by_code(self, code: str) -> GradeLevel | None:
        return (
            await self._session.execute(select(GradeLevel).where(GradeLevel.code == code))
        ).scalar_one_or_none()

    async def grade_levels_by_ids(self, grade_level_ids: list[UUID]) -> dict[UUID, GradeLevel]:
        if not grade_level_ids:
            return {}
        rows = (
            await self._session.scalars(
                select(GradeLevel).where(GradeLevel.id.in_(grade_level_ids))
            )
        ).all()
        return {row.id: row for row in rows}

    async def list_grade_levels(
        self,
        *,
        cursor: SortCursor | None,
        limit: int,
        published_only: bool,
        stage: str | None = None,
        query: str | None = None,
        status: str | None = None,
    ) -> list[GradeLevel]:
        statement = select(GradeLevel).order_by(GradeLevel.sort_order, GradeLevel.id).limit(limit)
        if published_only:
            statement = statement.where(GradeLevel.status == "published")
        elif status is not None:
            statement = statement.where(GradeLevel.status == status)
        if stage is not None:
            statement = statement.where(GradeLevel.stage == stage)
        if query:
            escaped = query.replace("\\", "\\\\").replace("%", "\\%").replace("_", "\\_")
            pattern = f"%{escaped}%"
            statement = statement.where(
                or_(
                    GradeLevel.code.ilike(pattern, escape="\\"),
                    GradeLevel.name_en.ilike(pattern, escape="\\"),
                    GradeLevel.name_ar.ilike(pattern, escape="\\"),
                )
            )
        if cursor is not None:
            statement = statement.where(
                tuple_(GradeLevel.sort_order, GradeLevel.id) > (cursor.sort_order, cursor.id)
            )
        return list((await self._session.scalars(statement)).all())

    async def create_grade_level(
        self,
        *,
        code: str,
        stage: str,
        grade_number: int,
        name_en: str,
        name_ar: str,
        status: str,
        sort_order: int,
    ) -> GradeLevel:
        grade = GradeLevel(
            id=uuid4(),
            code=code,
            stage=stage,
            grade_number=grade_number,
            name_en=name_en,
            name_ar=name_ar,
            status=status,
            sort_order=sort_order,
        )
        self._session.add(grade)
        await self._session.flush()
        return grade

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
        stage: str | None = None,
        grade_level_id: UUID | None = None,
        education_track: str | None = None,
        stream: str | None = None,
        term: str | None = None,
        academic_year: str | None = None,
    ) -> list[Subject]:
        statement = select(Subject).order_by(Subject.sort_order, Subject.id).limit(limit)
        if published_only:
            statement = statement.where(Subject.status == "published")
        elif status is not None:
            statement = statement.where(Subject.status == status)
        academic_condition = _subject_academic_scope_condition(
            Subject.id,
            stage=stage,
            grade_level_id=grade_level_id,
            education_track=education_track,
            stream=stream,
            term=term,
            academic_year=academic_year,
        )
        if academic_condition is not None:
            statement = statement.where(academic_condition)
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
        academic_mappings: list[SubjectAcademicMappingInput] | None = None,
    ) -> Subject:
        subject = Subject(id=uuid4(), status=status, sort_order=sort_order)
        self._session.add(subject)
        await self._session.flush()
        await self.replace_subject_translations(subject.id, translations)
        if academic_mappings:
            await self.replace_subject_academic_mappings(subject.id, academic_mappings)
        return subject

    async def replace_subject_academic_mappings(
        self, subject_id: UUID, mappings: list[SubjectAcademicMappingInput]
    ) -> None:
        await self._session.execute(
            delete(GradeSubject).where(GradeSubject.subject_id == subject_id)
        )
        if mappings:
            self._session.add_all(
                [
                    GradeSubject(
                        id=uuid4(),
                        subject_id=subject_id,
                        grade_level_id=item.grade_level_id,
                        education_track=item.education_track,
                        stream=item.stream,
                        term=item.term,
                        academic_year=item.academic_year,
                        sort_order=item.sort_order,
                    )
                    for item in mappings
                ]
            )
        await self._session.flush()

    async def subject_academic_mappings(
        self, subject_ids: list[UUID]
    ) -> dict[UUID, list[tuple[GradeSubject, GradeLevel]]]:
        if not subject_ids:
            return {}
        rows = (
            await self._session.execute(
                select(GradeSubject, GradeLevel)
                .join(GradeLevel, GradeLevel.id == GradeSubject.grade_level_id)
                .where(GradeSubject.subject_id.in_(subject_ids))
                .order_by(
                    GradeLevel.sort_order,
                    GradeSubject.sort_order,
                    GradeSubject.education_track,
                    GradeSubject.stream,
                    GradeSubject.term,
                    GradeSubject.id,
                )
            )
        ).all()
        grouped: dict[UUID, list[tuple[GradeSubject, GradeLevel]]] = {}
        for mapping, grade in rows:
            grouped.setdefault(mapping.subject_id, []).append((mapping, grade))
        return grouped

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
        term: str | None = None,
    ) -> list[Chapter]:
        statement = select(Chapter).order_by(Chapter.sort_order, Chapter.id).limit(limit)
        if subject_id is not None:
            statement = statement.where(Chapter.subject_id == subject_id)
        if published_only:
            statement = statement.where(Chapter.status == "published")
        elif status is not None:
            statement = statement.where(Chapter.status == status)
        if term is not None:
            statement = statement.where(Chapter.term == term)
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
        term: str | None = None,
        status: str,
        sort_order: int,
        translations: list[NamedTranslationInput],
    ) -> Chapter:
        chapter = Chapter(
            id=uuid4(),
            subject_id=subject_id,
            term=term,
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
        resource_type: str | None = None,
        subject_id: UUID | None = None,
        chapter_id: UUID | None = None,
        category_id: UUID | None = None,
        query: str | None = None,
        content_ids: list[UUID] | None = None,
        status: str | None = None,
        stage: str | None = None,
        grade_level_id: UUID | None = None,
        education_track: str | None = None,
        stream: str | None = None,
        term: str | None = None,
        academic_year: str | None = None,
        rag_indexed: bool | None = None,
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
        if resource_type is not None:
            statement = statement.where(ContentItem.resource_type == resource_type)
        if subject_id is not None:
            statement = statement.where(ContentItem.subject_id == subject_id)
        if chapter_id is not None:
            statement = statement.where(ContentItem.chapter_id == chapter_id)
        if category_id is not None:
            statement = statement.where(ContentItem.category_id == category_id)
        academic_condition = _subject_academic_scope_condition(
            ContentItem.subject_id,
            stage=stage,
            grade_level_id=grade_level_id,
            education_track=education_track,
            stream=stream,
            term=None,
            academic_year=None,
        )
        if academic_condition is not None:
            statement = statement.where(academic_condition)
        if academic_year is not None:
            subject_year_condition = _subject_academic_scope_condition(
                ContentItem.subject_id,
                stage=stage,
                grade_level_id=grade_level_id,
                education_track=education_track,
                stream=stream,
                term=None,
                academic_year=academic_year,
            )
            if subject_year_condition is not None:
                statement = statement.where(
                    or_(ContentItem.academic_year == academic_year, subject_year_condition)
                )
            else:
                statement = statement.where(ContentItem.academic_year == academic_year)
        if term is not None:
            subject_term_condition = _subject_academic_scope_condition(
                ContentItem.subject_id,
                stage=stage,
                grade_level_id=grade_level_id,
                education_track=education_track,
                stream=stream,
                term=term,
                academic_year=None,
            )
            chapter_term_condition = exists(
                select(Chapter.id).where(
                    Chapter.id == ContentItem.chapter_id,
                    Chapter.term == term,
                )
            )
            term_conditions: list[ColumnElement[bool]] = [
                ContentItem.term == term,
                chapter_term_condition,
            ]
            if subject_term_condition is not None:
                term_conditions.append(subject_term_condition)
            statement = statement.where(or_(*term_conditions))
        if content_ids is not None:
            if not content_ids:
                return []
            statement = statement.where(ContentItem.id.in_(content_ids))
        if rag_indexed is not None:
            completed_rag = exists(
                select(DocumentIngestion.id).where(
                    DocumentIngestion.content_id == ContentItem.id,
                    DocumentIngestion.status == "completed",
                )
            )
            statement = statement.where(completed_rag if rag_indexed else ~completed_rag)
        if cursor is not None:
            statement = statement.where(
                tuple_(ContentItem.sort_order, ContentItem.id) > (cursor.sort_order, cursor.id)
            )
        if query:
            escaped = query.replace("\\", "\\\\").replace("%", "\\%").replace("_", "\\_")
            pattern = f"%{escaped}%"
            statement = statement.where(
                or_(
                    ContentItem.author_or_source.ilike(pattern, escape="\\"),
                    exists(
                        select(ContentTranslation.id).where(
                            ContentTranslation.content_id == ContentItem.id,
                            or_(
                                ContentTranslation.title.ilike(pattern, escape="\\"),
                                ContentTranslation.description.ilike(pattern, escape="\\"),
                                ContentTranslation.body.ilike(pattern, escape="\\"),
                            ),
                        )
                    ),
                )
            )
        return list((await self._session.scalars(statement)).all())

    async def create_content(
        self,
        *,
        kind: str,
        resource_type: str | None = None,
        term: str | None = None,
        academic_year: str | None = None,
        author_or_source: str | None = None,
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
            resource_type=resource_type,
            term=term,
            academic_year=academic_year,
            author_or_source=author_or_source,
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

    async def rag_summaries(
        self, content_ids: list[UUID]
    ) -> dict[UUID, tuple[bool, str, int]]:
        if not content_ids:
            return {}
        rows = (
            await self._session.execute(
                select(
                    DocumentIngestion.content_id,
                    DocumentIngestion.status,
                    func.coalesce(func.sum(DocumentIngestion.chunk_count), 0),
                )
                .where(DocumentIngestion.content_id.in_(content_ids))
                .group_by(DocumentIngestion.content_id, DocumentIngestion.status)
            )
        ).all()
        by_content: dict[UUID, dict[str, int]] = {}
        for content_id, ingestion_status, chunk_sum in rows:
            by_content.setdefault(content_id, {})[ingestion_status] = int(chunk_sum or 0)
        summaries: dict[UUID, tuple[bool, str, int]] = {}
        for content_id in content_ids:
            statuses = by_content.get(content_id)
            if not statuses:
                summaries[content_id] = (False, "not_indexed", 0)
                continue
            if "completed" in statuses:
                summaries[content_id] = (True, "indexed", statuses["completed"])
            elif "processing" in statuses:
                summaries[content_id] = (False, "processing", 0)
            elif "queued" in statuses:
                summaries[content_id] = (False, "queued", 0)
            elif "failed" in statuses:
                summaries[content_id] = (False, "failed", 0)
            else:
                summaries[content_id] = (False, "not_indexed", 0)
        return summaries

    async def touch(
        self, model: GradeLevel | Subject | EducationalCategory | Chapter | ContentItem
    ) -> None:
        model.updated_at = datetime.now(UTC)
        await self._session.flush()


def _subject_academic_scope_condition(
    subject_id_column: ColumnElement[UUID],
    *,
    stage: str | None,
    grade_level_id: UUID | None,
    education_track: str | None,
    stream: str | None,
    term: str | None,
    academic_year: str | None,
) -> ColumnElement[bool] | None:
    if all(
        value is None
        for value in (stage, grade_level_id, education_track, stream, term, academic_year)
    ):
        return None
    query = select(GradeSubject.id).where(GradeSubject.subject_id == subject_id_column)
    if stage is not None:
        query = query.join(GradeLevel, GradeLevel.id == GradeSubject.grade_level_id).where(
            GradeLevel.stage == stage
        )
    if grade_level_id is not None:
        query = query.where(GradeSubject.grade_level_id == grade_level_id)
    if education_track is not None:
        query = query.where(GradeSubject.education_track == education_track)
    if stream is not None:
        query = query.where(GradeSubject.stream == stream)
    if term is not None:
        query = query.where(GradeSubject.term == term)
    if academic_year is not None:
        query = query.where(GradeSubject.academic_year == academic_year)
    return exists(query)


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
