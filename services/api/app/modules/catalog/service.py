from __future__ import annotations

from collections.abc import Sequence
from datetime import UTC, datetime
from typing import Protocol, cast
from uuid import UUID

from sqlalchemy.ext.asyncio import AsyncSession

from sqlalchemy.exc import IntegrityError

from app.core.errors import ConflictError, InvalidRequestError, NotFoundError
from app.modules.catalog.models import (
    Chapter,
    ChapterTranslation,
    ContentItem,
    EducationalCategory,
    EducationalCategoryTranslation,
    GradeLevel,
    GradeSubject,
    Subject,
    SubjectTranslation,
)
from app.modules.catalog.models import (
    ContentTranslation as ContentTranslationModel,
)
from app.modules.catalog.repository import CatalogRepository
from app.modules.catalog.schemas import (
    AcademicStream,
    AcademicTerm,
    CategoryAdmin,
    CategoryAdminPage,
    CategoryCreate,
    CategoryPage,
    CategoryUpdate,
    CategoryView,
    ChapterAdmin,
    ChapterAdminPage,
    ChapterCreate,
    ChapterPage,
    ChapterUpdate,
    ChapterView,
    ContentAdmin,
    ContentAdminPage,
    ContentCreate,
    ContentKind,
    ContentPage,
    ContentTranslation,
    ContentTranslationInput,
    ContentUpdate,
    ContentView,
    EducationStage,
    EducationTrack,
    FilePurpose,
    FileSummary,
    GradeLevelAdmin,
    GradeLevelAdminPage,
    GradeLevelCreate,
    GradeLevelPage,
    GradeLevelUpdate,
    GradeLevelView,
    LocaleCode,
    NamedTranslation,
    OcrStatus,
    PublicationStatus,
    RagIndexStatus,
    ResourceType,
    SubjectAcademicMapping,
    SubjectAcademicMappingInput,
    SubjectAdmin,
    SubjectAdminPage,
    SubjectCreate,
    SubjectPage,
    SubjectUpdate,
    SubjectView,
)
from app.modules.files.models import ContentFile, StoredFile
from app.modules.files.repository import FileRepository
from app.modules.notifications.service import queue_publication_notification
from app.shared.pagination import (
    decode_datetime_cursor,
    decode_sort_cursor,
    decode_uuid_cursor,
    encode_datetime_cursor,
    encode_sort_cursor,
    encode_uuid_cursor,
)


class CatalogService:
    def __init__(
        self,
        *,
        catalog: CatalogRepository,
        files: FileRepository,
        session: AsyncSession,
    ) -> None:
        self._catalog = catalog
        self._files = files
        self._session = session

    async def list_subjects(
        self,
        *,
        locale: LocaleCode,
        cursor: str | None,
        limit: int,
        stage: EducationStage | None = None,
        grade_level_id: UUID | None = None,
        education_track: EducationTrack | None = None,
        stream: AcademicStream | None = None,
        term: AcademicTerm | None = None,
        academic_year: str | None = None,
    ) -> SubjectPage:
        rows = await self._catalog.list_subjects(
            cursor=decode_sort_cursor(cursor),
            limit=limit + 1,
            published_only=True,
            stage=stage,
            grade_level_id=grade_level_id,
            education_track=education_track,
            stream=stream,
            term=term,
            academic_year=academic_year,
        )
        visible, next_cursor = _sorted_page(rows, limit)
        subject_ids = [row.id for row in visible]
        translations = await self._catalog.subject_translations(subject_ids)
        mappings = await self._catalog.subject_academic_mappings(subject_ids)
        return SubjectPage(
            items=[
                _subject_view(row, translations.get(row.id, []), mappings.get(row.id, []), locale)
                for row in visible
            ],
            next_cursor=next_cursor,
        )

    async def get_subject(self, subject_id: UUID, *, locale: LocaleCode) -> SubjectView:
        subject = await self._catalog.get_subject(subject_id, published_only=True)
        if subject is None:
            raise NotFoundError("The subject was not found or is not published.")
        translations = await self._catalog.subject_translations([subject.id])
        mappings = await self._catalog.subject_academic_mappings([subject.id])
        return _subject_view(
            subject, translations.get(subject.id, []), mappings.get(subject.id, []), locale
        )

    async def list_grade_levels(
        self,
        *,
        locale: LocaleCode,
        stage: EducationStage | None = None,
        cursor: str | None = None,
        limit: int = 50,
    ) -> GradeLevelPage:
        rows = await self._catalog.list_grade_levels(
            cursor=decode_sort_cursor(cursor),
            limit=limit + 1,
            published_only=True,
            stage=stage,
        )
        visible, next_cursor = _sorted_page(rows, limit)
        return GradeLevelPage(
            items=[_grade_level_view(row, locale) for row in visible],
            next_cursor=next_cursor,
        )

    async def validate_study_classification(
        self, subject_id: UUID | None, chapter_id: UUID | None
    ) -> None:
        if subject_id is None:
            if chapter_id is not None:
                raise InvalidRequestError(
                    code="invalid_chapter", detail="A chapter requires a subject."
                )
            return
        if await self._catalog.get_subject(subject_id, published_only=True) is None:
            raise InvalidRequestError(code="invalid_subject", detail="The subject is unavailable.")
        if chapter_id is not None:
            chapter = await self._catalog.get_chapter(chapter_id, published_only=True)
            if chapter is None or chapter.subject_id != subject_id:
                raise InvalidRequestError(
                    code="invalid_chapter", detail="The chapter is unavailable for this subject."
                )

    async def list_categories(
        self, *, locale: LocaleCode, cursor: str | None, limit: int
    ) -> CategoryPage:
        rows = await self._catalog.list_categories(
            cursor=decode_sort_cursor(cursor), limit=limit + 1, published_only=True
        )
        visible, next_cursor = _sorted_page(rows, limit)
        translations = await self._catalog.category_translations([row.id for row in visible])
        return CategoryPage(
            items=[_category_view(row, translations.get(row.id, []), locale) for row in visible],
            next_cursor=next_cursor,
        )

    async def list_chapters(
        self,
        *,
        subject_id: UUID,
        locale: LocaleCode,
        cursor: str | None,
        limit: int,
        term: AcademicTerm | None = None,
    ) -> ChapterPage:
        if await self._catalog.get_subject(subject_id, published_only=True) is None:
            raise NotFoundError("The subject was not found or is not published.")
        rows = await self._catalog.list_chapters(
            subject_id=subject_id,
            cursor=decode_sort_cursor(cursor),
            limit=limit + 1,
            published_only=True,
            term=term,
        )
        visible, next_cursor = _sorted_page(rows, limit)
        translations = await self._catalog.chapter_translations([row.id for row in visible])
        return ChapterPage(
            items=[_chapter_view(row, translations.get(row.id, []), locale) for row in visible],
            next_cursor=next_cursor,
        )

    async def list_content(
        self,
        *,
        user_id: UUID,
        locale: LocaleCode,
        cursor: str | None,
        limit: int,
        kind: ContentKind | None,
        resource_type: ResourceType | None = None,
        subject_id: UUID | None,
        chapter_id: UUID | None,
        category_id: UUID | None,
        query: str | None,
        stage: EducationStage | None = None,
        grade_level_id: UUID | None = None,
        education_track: EducationTrack | None = None,
        stream: AcademicStream | None = None,
        term: AcademicTerm | None = None,
        academic_year: str | None = None,
    ) -> ContentPage:
        normalized_query = query.strip() if query else None
        rows = await self._catalog.list_content(
            cursor=decode_sort_cursor(cursor),
            limit=limit + 1,
            published_only=True,
            kind=kind,
            resource_type=resource_type,
            subject_id=subject_id,
            chapter_id=chapter_id,
            category_id=category_id,
            query=normalized_query,
            stage=stage,
            grade_level_id=grade_level_id,
            education_track=education_track,
            stream=stream,
            term=term,
            academic_year=academic_year,
        )
        visible, next_cursor = _sorted_page(rows, limit)
        return ContentPage(
            items=await self._content_views(visible, user_id=user_id, locale=locale),
            next_cursor=next_cursor,
        )

    async def get_content(
        self, content_id: UUID, *, user_id: UUID, locale: LocaleCode
    ) -> ContentView:
        content = await self._catalog.get_content(content_id, published_only=True)
        if content is None:
            raise NotFoundError("The content was not found or is not published.")
        await self._files.track_view(user_id=user_id, content_id=content.id)
        await self._session.commit()
        return (await self._content_views([content], user_id=user_id, locale=locale))[0]

    async def add_favorite(self, content_id: UUID, *, user_id: UUID) -> None:
        content = await self._catalog.get_content(content_id, published_only=True)
        if content is None:
            raise NotFoundError("The content was not found or is not published.")
        if content.kind not in {"book", "summary"}:
            raise InvalidRequestError(
                code="unsupported_favorite_type",
                detail="Only books and summaries can be added to favorites.",
            )
        await self._files.add_favorite(user_id=user_id, content_id=content_id)
        await self._session.commit()

    async def require_visible_content(self, content_id: UUID) -> None:
        if await self._catalog.get_content(content_id, published_only=True) is None:
            raise NotFoundError("The content was not found or is not published.")

    async def require_visible_lesson(self, content_id: UUID) -> None:
        content = await self._catalog.get_content(content_id, published_only=True)
        if content is None or content.kind != "lesson":
            raise NotFoundError("The lesson was not found or is not published.")

    async def titles_for_visible_content(
        self, content_ids: list[UUID], *, locale: LocaleCode
    ) -> dict[UUID, str]:
        if not content_ids:
            return {}
        rows = await self._catalog.list_content(
            cursor=None,
            limit=len(content_ids),
            published_only=True,
            content_ids=content_ids,
        )
        translations = await self._catalog.content_translations([row.id for row in rows])
        return {
            row.id: _choose_translation(translations[row.id], locale).title
            for row in rows
            if translations.get(row.id)
        }

    async def remove_favorite(self, content_id: UUID, *, user_id: UUID) -> None:
        await self._files.remove_favorite(user_id=user_id, content_id=content_id)
        await self._session.commit()

    async def list_favorites(
        self,
        *,
        user_id: UUID,
        locale: LocaleCode,
        cursor: str | None,
        limit: int,
        kind: str | None = None,
        query: str | None = None,
    ) -> ContentPage:
        favorite_rows = await self._files.list_favorites(
            user_id=user_id,
            cursor=decode_uuid_cursor(cursor),
            limit=limit + 1,
            kind=kind,
            query=query,
        )
        visible, next_cursor = _page(favorite_rows, limit)
        ids = [row.content_id for row in visible]
        content = await self._catalog.list_content(
            cursor=None,
            limit=len(ids) or 1,
            published_only=True,
            content_ids=ids,
        )
        by_id = {row.id: row for row in content}
        ordered = [by_id[item_id] for item_id in ids if item_id in by_id]
        return ContentPage(
            items=await self._content_views(ordered, user_id=user_id, locale=locale),
            next_cursor=next_cursor,
        )

    async def list_recent(
        self,
        *,
        user_id: UUID,
        locale: LocaleCode,
        limit: int,
        cursor: str | None = None,
        query: str | None = None,
    ) -> ContentPage:
        rows = await self._files.list_recent_content(
            user_id=user_id,
            cursor=decode_datetime_cursor(cursor),
            limit=limit + 1,
            query=query,
        )
        visible = rows[:limit]
        ids = [row.content_id for row in visible]
        content = await self._catalog.list_content(
            cursor=None,
            limit=len(ids) or 1,
            published_only=True,
            content_ids=ids,
        )
        by_id = {row.id: row for row in content}
        ordered = [by_id[item_id] for item_id in ids if item_id in by_id]
        return ContentPage(
            items=await self._content_views(ordered, user_id=user_id, locale=locale),
            next_cursor=(
                encode_datetime_cursor(visible[-1].last_viewed_at, visible[-1].id)
                if len(rows) > limit
                else None
            ),
        )

    async def admin_list_subjects(
        self,
        *,
        cursor: str | None,
        limit: int,
        query: str | None = None,
        status: str | None = None,
        stage: EducationStage | None = None,
        grade_level_id: UUID | None = None,
        education_track: EducationTrack | None = None,
        stream: AcademicStream | None = None,
        term: AcademicTerm | None = None,
        academic_year: str | None = None,
    ) -> SubjectAdminPage:
        rows = await self._catalog.list_subjects(
            cursor=decode_sort_cursor(cursor),
            limit=limit + 1,
            published_only=False,
            query=query,
            status=status,
            stage=stage,
            grade_level_id=grade_level_id,
            education_track=education_track,
            stream=stream,
            term=term,
            academic_year=academic_year,
        )
        visible, next_cursor = _sorted_page(rows, limit)
        subject_ids = [row.id for row in visible]
        translations = await self._catalog.subject_translations(subject_ids)
        mappings = await self._catalog.subject_academic_mappings(subject_ids)
        return SubjectAdminPage(
            items=[
                _subject_admin(row, translations.get(row.id, []), mappings.get(row.id, []))
                for row in visible
            ],
            next_cursor=next_cursor,
        )

    async def create_subject(self, request: SubjectCreate) -> SubjectAdmin:
        await self._validate_academic_mappings(request.academic_mappings)
        subject = await self._catalog.create_subject(
            status=request.status,
            sort_order=request.sort_order,
            translations=request.translations,
            academic_mappings=request.academic_mappings,
        )
        await self._session.commit()
        translations = await self._catalog.subject_translations([subject.id])
        mappings = await self._catalog.subject_academic_mappings([subject.id])
        return _subject_admin(subject, translations[subject.id], mappings.get(subject.id, []))

    async def update_subject(self, subject_id: UUID, request: SubjectUpdate) -> SubjectAdmin:
        subject = await self._required_subject(subject_id)
        if request.academic_mappings is not None:
            await self._validate_academic_mappings(request.academic_mappings)
            await self._catalog.replace_subject_academic_mappings(
                subject.id, request.academic_mappings
            )
        if request.translations is not None:
            await self._catalog.replace_subject_translations(subject.id, request.translations)
        if request.sort_order is not None:
            subject.sort_order = request.sort_order
        if request.status is not None:
            subject.status = request.status
        await self._catalog.touch(subject)
        await self._session.commit()
        translations = await self._catalog.subject_translations([subject.id])
        mappings = await self._catalog.subject_academic_mappings([subject.id])
        return _subject_admin(subject, translations[subject.id], mappings.get(subject.id, []))

    async def delete_subject(self, subject_id: UUID) -> None:
        subject = await self._required_subject(subject_id)
        subject.status = "archived"
        await self._catalog.touch(subject)
        await self._session.commit()

    async def admin_list_grade_levels(
        self,
        *,
        cursor: str | None,
        limit: int,
        stage: EducationStage | None = None,
        query: str | None = None,
        status: str | None = None,
    ) -> GradeLevelAdminPage:
        rows = await self._catalog.list_grade_levels(
            cursor=decode_sort_cursor(cursor),
            limit=limit + 1,
            published_only=False,
            stage=stage,
            query=query,
            status=status,
        )
        visible, next_cursor = _sorted_page(rows, limit)
        return GradeLevelAdminPage(
            items=[_grade_level_admin(row) for row in visible],
            next_cursor=next_cursor,
        )

    async def create_grade_level(self, request: GradeLevelCreate) -> GradeLevelAdmin:
        if await self._catalog.get_grade_level_by_code(request.code) is not None:
            raise ConflictError(
                code="grade_code_exists",
                detail="A grade level with this code already exists.",
            )
        try:
            grade = await self._catalog.create_grade_level(
                code=request.code,
                stage=request.stage,
                grade_number=request.grade_number,
                name_en=request.name_en,
                name_ar=request.name_ar,
                status=request.status,
                sort_order=request.sort_order,
            )
            await self._session.commit()
        except IntegrityError as error:
            await self._session.rollback()
            raise ConflictError(
                code="grade_code_exists",
                detail="A grade level with this code already exists.",
            ) from error
        return _grade_level_admin(grade)

    async def update_grade_level(
        self, grade_level_id: UUID, request: GradeLevelUpdate
    ) -> GradeLevelAdmin:
        grade = await self._required_grade_level(grade_level_id)
        if request.code is not None and request.code != grade.code:
            existing = await self._catalog.get_grade_level_by_code(request.code)
            if existing is not None and existing.id != grade.id:
                raise ConflictError(
                    code="grade_code_exists",
                    detail="A grade level with this code already exists.",
                )
            grade.code = request.code
        if request.stage is not None:
            grade.stage = request.stage
        if request.grade_number is not None:
            grade.grade_number = request.grade_number
        if request.name_en is not None:
            grade.name_en = request.name_en
        if request.name_ar is not None:
            grade.name_ar = request.name_ar
        if request.sort_order is not None:
            grade.sort_order = request.sort_order
        if request.status is not None:
            grade.status = request.status
        try:
            await self._catalog.touch(grade)
            await self._session.commit()
        except IntegrityError as error:
            await self._session.rollback()
            raise ConflictError(
                code="grade_code_exists",
                detail="A grade level with this code already exists.",
            ) from error
        return _grade_level_admin(grade)

    async def delete_grade_level(self, grade_level_id: UUID) -> None:
        grade = await self._required_grade_level(grade_level_id)
        grade.status = "archived"
        await self._catalog.touch(grade)
        await self._session.commit()

    async def admin_list_categories(
        self, *, cursor: str | None, limit: int, query: str | None = None, status: str | None = None
    ) -> CategoryAdminPage:
        rows = await self._catalog.list_categories(
            cursor=decode_sort_cursor(cursor),
            limit=limit + 1,
            published_only=False,
            query=query,
            status=status,
        )
        visible, next_cursor = _sorted_page(rows, limit)
        translations = await self._catalog.category_translations([row.id for row in visible])
        return CategoryAdminPage(
            items=[_category_admin(row, translations.get(row.id, [])) for row in visible],
            next_cursor=next_cursor,
        )

    async def create_category(self, request: CategoryCreate) -> CategoryAdmin:
        category = await self._catalog.create_category(
            status=request.status,
            sort_order=request.sort_order,
            translations=request.translations,
        )
        await self._session.commit()
        translations = await self._catalog.category_translations([category.id])
        return _category_admin(category, translations[category.id])

    async def update_category(self, category_id: UUID, request: CategoryUpdate) -> CategoryAdmin:
        category = await self._required_category(category_id)
        if request.translations is not None:
            await self._catalog.replace_category_translations(category.id, request.translations)
        if request.sort_order is not None:
            category.sort_order = request.sort_order
        if request.status is not None:
            category.status = request.status
        await self._catalog.touch(category)
        await self._session.commit()
        translations = await self._catalog.category_translations([category.id])
        return _category_admin(category, translations[category.id])

    async def delete_category(self, category_id: UUID) -> None:
        category = await self._required_category(category_id)
        category.status = "archived"
        await self._catalog.touch(category)
        await self._session.commit()

    async def admin_list_chapters(
        self,
        *,
        subject_id: UUID | None,
        cursor: str | None,
        limit: int,
        query: str | None = None,
        status: str | None = None,
        term: AcademicTerm | None = None,
    ) -> ChapterAdminPage:
        rows = await self._catalog.list_chapters(
            subject_id=subject_id,
            cursor=decode_sort_cursor(cursor),
            limit=limit + 1,
            published_only=False,
            query=query,
            status=status,
            term=term,
        )
        visible, next_cursor = _sorted_page(rows, limit)
        translations = await self._catalog.chapter_translations([row.id for row in visible])
        return ChapterAdminPage(
            items=[_chapter_admin(row, translations.get(row.id, [])) for row in visible],
            next_cursor=next_cursor,
        )

    async def create_chapter(self, request: ChapterCreate) -> ChapterAdmin:
        subject = await self._required_subject(request.subject_id)
        if request.status == "published" and subject.status != "published":
            raise _invalid_parent("A chapter cannot be published before its subject.")
        chapter = await self._catalog.create_chapter(
            subject_id=request.subject_id,
            term=request.term,
            status=request.status,
            sort_order=request.sort_order,
            translations=request.translations,
        )
        await self._session.commit()
        translations = await self._catalog.chapter_translations([chapter.id])
        return _chapter_admin(chapter, translations[chapter.id])

    async def update_chapter(self, chapter_id: UUID, request: ChapterUpdate) -> ChapterAdmin:
        chapter = await self._required_chapter(chapter_id)
        subject_id = request.subject_id or chapter.subject_id
        subject = await self._required_subject(subject_id)
        requested_status = request.status or cast(PublicationStatus, chapter.status)
        if requested_status == "published" and subject.status != "published":
            raise _invalid_parent("A chapter cannot be published before its subject.")
        chapter.subject_id = subject_id
        if request.clear_term:
            chapter.term = None
        elif request.term is not None:
            chapter.term = request.term
        if request.translations is not None:
            await self._catalog.replace_chapter_translations(chapter.id, request.translations)
        if request.sort_order is not None:
            chapter.sort_order = request.sort_order
        if request.status is not None:
            chapter.status = request.status
        await self._catalog.touch(chapter)
        await self._session.commit()
        translations = await self._catalog.chapter_translations([chapter.id])
        return _chapter_admin(chapter, translations[chapter.id])

    async def delete_chapter(self, chapter_id: UUID) -> None:
        chapter = await self._required_chapter(chapter_id)
        chapter.status = "archived"
        await self._catalog.touch(chapter)
        await self._session.commit()

    async def admin_list_content(
        self,
        *,
        cursor: str | None,
        limit: int,
        kind: ContentKind | None,
        resource_type: ResourceType | None = None,
        subject_id: UUID | None,
        category_id: UUID | None,
        query: str | None,
        status: str | None = None,
        chapter_id: UUID | None = None,
        stage: EducationStage | None = None,
        grade_level_id: UUID | None = None,
        education_track: EducationTrack | None = None,
        stream: AcademicStream | None = None,
        term: AcademicTerm | None = None,
        academic_year: str | None = None,
        rag_indexed: bool | None = None,
    ) -> ContentAdminPage:
        rows = await self._catalog.list_content(
            cursor=decode_sort_cursor(cursor),
            limit=limit + 1,
            published_only=False,
            kind=kind,
            resource_type=resource_type,
            subject_id=subject_id,
            chapter_id=chapter_id,
            category_id=category_id,
            query=query.strip() if query else None,
            status=status,
            stage=stage,
            grade_level_id=grade_level_id,
            education_track=education_track,
            stream=stream,
            term=term,
            academic_year=academic_year,
            rag_indexed=rag_indexed,
        )
        visible, next_cursor = _sorted_page(rows, limit)
        return ContentAdminPage(items=await self._content_admins(visible), next_cursor=next_cursor)

    async def create_content(self, request: ContentCreate) -> ContentAdmin:
        await self._validate_content_parents(
            subject_id=request.subject_id,
            chapter_id=request.chapter_id,
            category_id=request.category_id,
            publishing=request.status == "published",
        )
        if request.status == "published":
            self._validate_text_content(request.kind, request.translations, has_pdf=False)
        content = await self._catalog.create_content(
            kind=request.kind,
            resource_type=request.resource_type,
            term=request.term,
            academic_year=request.academic_year,
            author_or_source=request.author_or_source,
            subject_id=request.subject_id,
            chapter_id=request.chapter_id,
            category_id=request.category_id,
            status=request.status,
            sort_order=request.sort_order,
            translations=request.translations,
        )
        if request.status == "published":
            await self._notify_new_content(content.id, request.translations)
        await self._session.commit()
        return (await self._content_admins([content]))[0]

    async def update_content(self, content_id: UUID, request: ContentUpdate) -> ContentAdmin:
        content = await self._required_content(content_id)
        was_published = content.status == "published"
        subject_id = request.subject_id or content.subject_id
        chapter_id = None if request.clear_chapter else (request.chapter_id or content.chapter_id)
        category_id = (
            None if request.clear_category else (request.category_id or content.category_id)
        )
        target_status = request.status or cast(PublicationStatus, content.status)
        await self._validate_content_parents(
            subject_id=subject_id,
            chapter_id=chapter_id,
            category_id=category_id,
            publishing=target_status == "published",
        )
        translations = (
            request.translations
            if request.translations is not None
            else _translation_inputs(
                (await self._catalog.content_translations([content.id])).get(content.id, [])
            )
        )
        files = (await self._files.files_for_content([content.id])).get(content.id, [])
        if target_status == "published":
            self._validate_text_content(content.kind, translations, has_pdf=bool(files))
        content.subject_id = subject_id
        content.chapter_id = chapter_id
        content.category_id = category_id
        if request.clear_resource_type:
            content.resource_type = None
        elif request.resource_type is not None:
            content.resource_type = request.resource_type
        if request.clear_term:
            content.term = None
        elif request.term is not None:
            content.term = request.term
        if request.clear_academic_year:
            content.academic_year = None
        elif request.academic_year is not None:
            content.academic_year = request.academic_year
        if request.clear_author_or_source:
            content.author_or_source = None
        elif request.author_or_source is not None:
            content.author_or_source = request.author_or_source
        if request.translations is not None:
            await self._catalog.replace_content_translations(content.id, request.translations)
        if request.sort_order is not None:
            content.sort_order = request.sort_order
        if request.status is not None:
            content.status = request.status
            if request.status == "published" and content.published_at is None:
                content.published_at = datetime.now(UTC)
        await self._catalog.touch(content)
        if not was_published and content.status == "published":
            await self._notify_new_content(content.id, translations)
        await self._session.commit()
        return (await self._content_admins([content]))[0]

    async def _notify_new_content(
        self, content_id: UUID, translations: Sequence[ContentTranslation | ContentTranslationInput]
    ) -> None:
        titles = {item.locale: item.title for item in translations}
        english = titles.get("en") or next(iter(titles.values()))
        await queue_publication_notification(
            self._session,
            source_key=f"content:{content_id}",
            type="new_content",
            title_en="New educational content",
            title_ar="محتوى تعليمي جديد",
            body_en=english,
            body_ar=titles.get("ar"),
        )

    async def delete_content(self, content_id: UUID) -> None:
        content = await self._required_content(content_id)
        content.status = "archived"
        await self._catalog.touch(content)
        await self._session.commit()

    async def _content_views(
        self, rows: list[ContentItem], *, user_id: UUID, locale: LocaleCode
    ) -> list[ContentView]:
        ids = [row.id for row in rows]
        translations = await self._catalog.content_translations(ids)
        files = await self._files.files_for_content(ids)
        favorite_ids = await self._files.favorite_ids_for_content(user_id=user_id, content_ids=ids)
        return [
            _content_view(
                row,
                translations.get(row.id, []),
                files.get(row.id, []),
                locale,
                row.id in favorite_ids,
            )
            for row in rows
        ]

    async def _content_admins(self, rows: list[ContentItem]) -> list[ContentAdmin]:
        ids = [row.id for row in rows]
        translations = await self._catalog.content_translations(ids)
        files = await self._files.files_for_content(ids)
        rag_summaries = await self._catalog.rag_summaries(ids)
        return [
            _content_admin(
                row,
                translations.get(row.id, []),
                files.get(row.id, []),
                rag_summaries.get(row.id, (False, "not_indexed", 0)),
            )
            for row in rows
        ]

    async def validate_question_classification(
        self,
        *,
        subject_id: UUID,
        chapter_id: UUID | None,
        lesson_id: UUID | None,
        publishing: bool,
    ) -> None:
        """Validate assessment references through the catalog's public service boundary."""
        subject = await self._required_subject(subject_id)
        if publishing and subject.status != "published":
            raise _invalid_parent("A question cannot be published before its subject.")
        if chapter_id is not None:
            chapter = await self._required_chapter(chapter_id)
            if chapter.subject_id != subject_id:
                raise _invalid_parent("The chapter does not belong to the selected subject.")
            if publishing and chapter.status != "published":
                raise _invalid_parent("A question cannot be published before its chapter.")
        if lesson_id is not None:
            lesson = await self._required_content(lesson_id)
            if lesson.kind != "lesson":
                raise _invalid_parent("The selected content item is not a lesson.")
            if lesson.subject_id != subject_id:
                raise _invalid_parent("The lesson does not belong to the selected subject.")
            if lesson.chapter_id != chapter_id:
                raise _invalid_parent("The lesson does not belong to the selected chapter.")
            if publishing and lesson.status != "published":
                raise _invalid_parent("A question cannot be published before its lesson.")

    async def question_topic_label(
        self,
        *,
        subject_id: UUID,
        chapter_id: UUID | None,
        lesson_id: UUID | None,
        locale: LocaleCode,
    ) -> str:
        """Resolve the most specific assessment topic through the catalog boundary."""
        if lesson_id is not None:
            lesson = await self._required_content(lesson_id)
            lesson_translations = await self._catalog.content_translations([lesson.id])
            selected_lesson = _choose_translation(lesson_translations.get(lesson.id, []), locale)
            return selected_lesson.title
        if chapter_id is not None:
            chapter = await self._required_chapter(chapter_id)
            chapter_translations = await self._catalog.chapter_translations([chapter.id])
            selected_chapter = _choose_translation(chapter_translations.get(chapter.id, []), locale)
            return selected_chapter.name
        subject = await self._required_subject(subject_id)
        subject_translations = await self._catalog.subject_translations([subject.id])
        selected_subject = _choose_translation(subject_translations.get(subject.id, []), locale)
        return selected_subject.name

    async def _required_subject(self, subject_id: UUID) -> Subject:
        subject = await self._catalog.get_subject(subject_id)
        if subject is None:
            raise NotFoundError("The subject was not found.")
        return subject

    async def _required_grade_level(self, grade_level_id: UUID) -> GradeLevel:
        grade = await self._catalog.get_grade_level(grade_level_id)
        if grade is None:
            raise NotFoundError("The grade level was not found.")
        return grade

    async def _validate_academic_mappings(
        self, mappings: list[SubjectAcademicMappingInput]
    ) -> None:
        if not mappings:
            return
        ids = list({item.grade_level_id for item in mappings})
        found = await self._catalog.grade_levels_by_ids(ids)
        missing = [str(grade_id) for grade_id in ids if grade_id not in found]
        if missing:
            raise InvalidRequestError(
                code="invalid_grade_level",
                detail="One or more selected grade levels do not exist.",
            )

    async def _required_category(self, category_id: UUID) -> EducationalCategory:
        category = await self._catalog.get_category(category_id)
        if category is None:
            raise NotFoundError("The educational category was not found.")
        return category

    async def _required_chapter(self, chapter_id: UUID) -> Chapter:
        chapter = await self._catalog.get_chapter(chapter_id)
        if chapter is None:
            raise NotFoundError("The chapter was not found.")
        return chapter

    async def _required_content(self, content_id: UUID) -> ContentItem:
        content = await self._catalog.get_content(content_id)
        if content is None:
            raise NotFoundError("The content was not found.")
        return content

    async def _validate_content_parents(
        self,
        *,
        subject_id: UUID,
        chapter_id: UUID | None,
        category_id: UUID | None,
        publishing: bool,
    ) -> None:
        subject = await self._required_subject(subject_id)
        if publishing and subject.status != "published":
            raise _invalid_parent("Content cannot be published before its subject.")
        if chapter_id is not None:
            chapter = await self._required_chapter(chapter_id)
            if chapter.subject_id != subject_id:
                raise _invalid_parent("The chapter does not belong to the selected subject.")
            if publishing and chapter.status != "published":
                raise _invalid_parent("Content cannot be published before its chapter.")
        if category_id is not None:
            category = await self._required_category(category_id)
            if publishing and category.status != "published":
                raise _invalid_parent("Content cannot be published before its category.")

    @staticmethod
    def _validate_text_content(kind: str, translations: Sequence[object], *, has_pdf: bool) -> None:
        bodies = [getattr(item, "body", None) for item in translations]
        if kind == "book" and not has_pdf:
            raise InvalidRequestError(
                code="book_pdf_required",
                detail="A book requires a validated PDF before it can be published.",
            )
        if kind in {"lesson", "summary"} and not has_pdf and not any(bodies):
            raise InvalidRequestError(
                code="content_body_required",
                detail="A lesson or summary requires localized body text or a PDF.",
            )


class _HasId(Protocol):
    id: UUID


class _HasSortOrder(_HasId, Protocol):
    sort_order: int


class _HasLocale(Protocol):
    locale: str


def _page[T: _HasId](rows: list[T], limit: int) -> tuple[list[T], str | None]:
    has_more = len(rows) > limit
    visible = rows[:limit]
    next_cursor = encode_uuid_cursor(visible[-1].id) if has_more and visible else None
    return visible, next_cursor


def _sorted_page[T: _HasSortOrder](rows: list[T], limit: int) -> tuple[list[T], str | None]:
    has_more = len(rows) > limit
    visible = rows[:limit]
    next_cursor = (
        encode_sort_cursor(visible[-1].sort_order, visible[-1].id) if has_more and visible else None
    )
    return visible, next_cursor


def _choose_translation[T: _HasLocale](translations: list[T], locale: LocaleCode) -> T:
    if not translations:
        raise RuntimeError("Catalog entity has no translations.")
    by_locale = {item.locale: item for item in translations}
    return by_locale.get(locale) or by_locale.get("en") or translations[0]


def _subject_view(
    subject: Subject,
    translations: list[SubjectTranslation],
    mappings: list[tuple[GradeSubject, GradeLevel]],
    locale: LocaleCode,
) -> SubjectView:
    selected = _choose_translation(translations, locale)
    return SubjectView(
        id=subject.id,
        locale=cast(LocaleCode, selected.locale),
        available_locales=[cast(LocaleCode, item.locale) for item in translations],
        name=selected.name,
        description=selected.description,
        academic_mappings=[
            _subject_academic_mapping(mapping, grade) for mapping, grade in mappings
        ],
    )


def _grade_level_view(grade: GradeLevel, locale: LocaleCode) -> GradeLevelView:
    return GradeLevelView(
        id=grade.id,
        code=grade.code,
        stage=cast(EducationStage, grade.stage),
        grade_number=grade.grade_number,
        locale=locale,
        name=grade.name_ar if locale == "ar" else grade.name_en,
        name_en=grade.name_en,
        name_ar=grade.name_ar,
    )


def _grade_level_admin(grade: GradeLevel) -> GradeLevelAdmin:
    return GradeLevelAdmin(
        id=grade.id,
        code=grade.code,
        stage=cast(EducationStage, grade.stage),
        grade_number=grade.grade_number,
        name_en=grade.name_en,
        name_ar=grade.name_ar,
        status=cast(PublicationStatus, grade.status),
        sort_order=grade.sort_order,
        created_at=grade.created_at,
        updated_at=grade.updated_at,
    )


def _subject_academic_mapping(
    mapping: GradeSubject, grade: GradeLevel
) -> SubjectAcademicMapping:
    return SubjectAcademicMapping(
        id=mapping.id,
        grade_level_id=mapping.grade_level_id,
        grade_code=grade.code,
        stage=cast(EducationStage, grade.stage),
        grade_number=grade.grade_number,
        grade_name_en=grade.name_en,
        grade_name_ar=grade.name_ar,
        education_track=cast(EducationTrack, mapping.education_track),
        stream=cast(AcademicStream, mapping.stream),
        term=cast(AcademicTerm, mapping.term),
        academic_year=mapping.academic_year,
        sort_order=mapping.sort_order,
    )


def _category_view(
    category: EducationalCategory,
    translations: list[EducationalCategoryTranslation],
    locale: LocaleCode,
) -> CategoryView:
    selected = _choose_translation(translations, locale)
    return CategoryView(
        id=category.id,
        locale=cast(LocaleCode, selected.locale),
        available_locales=[cast(LocaleCode, item.locale) for item in translations],
        name=selected.name,
        description=selected.description,
    )


def _chapter_view(
    chapter: Chapter, translations: list[ChapterTranslation], locale: LocaleCode
) -> ChapterView:
    selected = _choose_translation(translations, locale)
    return ChapterView(
        id=chapter.id,
        subject_id=chapter.subject_id,
        term=cast(AcademicTerm | None, chapter.term),
        locale=cast(LocaleCode, selected.locale),
        available_locales=[cast(LocaleCode, item.locale) for item in translations],
        name=selected.name,
        description=selected.description,
    )


def _subject_admin(
    subject: Subject,
    translations: list[SubjectTranslation],
    mappings: list[tuple[GradeSubject, GradeLevel]],
) -> SubjectAdmin:
    return SubjectAdmin(
        id=subject.id,
        status=cast(PublicationStatus, subject.status),
        sort_order=subject.sort_order,
        translations=[
            NamedTranslation(
                locale=cast(LocaleCode, item.locale),
                name=item.name,
                description=item.description,
            )
            for item in translations
        ],
        academic_mappings=[
            _subject_academic_mapping(mapping, grade) for mapping, grade in mappings
        ],
        created_at=subject.created_at,
        updated_at=subject.updated_at,
    )


def _category_admin(
    category: EducationalCategory, translations: list[EducationalCategoryTranslation]
) -> CategoryAdmin:
    return CategoryAdmin(
        id=category.id,
        status=cast(PublicationStatus, category.status),
        sort_order=category.sort_order,
        translations=[
            NamedTranslation(
                locale=cast(LocaleCode, item.locale),
                name=item.name,
                description=item.description,
            )
            for item in translations
        ],
        created_at=category.created_at,
        updated_at=category.updated_at,
    )


def _chapter_admin(chapter: Chapter, translations: list[ChapterTranslation]) -> ChapterAdmin:
    return ChapterAdmin(
        id=chapter.id,
        subject_id=chapter.subject_id,
        term=cast(AcademicTerm | None, chapter.term),
        status=cast(PublicationStatus, chapter.status),
        sort_order=chapter.sort_order,
        translations=[
            NamedTranslation(
                locale=cast(LocaleCode, item.locale),
                name=item.name,
                description=item.description,
            )
            for item in translations
        ],
        created_at=chapter.created_at,
        updated_at=chapter.updated_at,
    )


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


def _content_view(
    content: ContentItem,
    translations: list[ContentTranslationModel],
    files: list[tuple[ContentFile, StoredFile]],
    locale: LocaleCode,
    is_favorite: bool,
) -> ContentView:
    selected = _choose_translation(translations, locale)
    return ContentView(
        id=content.id,
        kind=cast(ContentKind, content.kind),
        resource_type=cast(ResourceType | None, content.resource_type),
        term=cast(AcademicTerm | None, content.term),
        academic_year=content.academic_year,
        author_or_source=content.author_or_source,
        subject_id=content.subject_id,
        chapter_id=content.chapter_id,
        category_id=content.category_id,
        locale=cast(LocaleCode, selected.locale),
        available_locales=[cast(LocaleCode, item.locale) for item in translations],
        title=selected.title,
        description=selected.description,
        body=selected.body,
        files=[_file_summary(association, stored) for association, stored in files],
        is_favorite=is_favorite,
    )


def _content_admin(
    content: ContentItem,
    translations: list[ContentTranslationModel],
    files: list[tuple[ContentFile, StoredFile]],
    rag_summary: tuple[bool, str, int] = (False, "not_indexed", 0),
) -> ContentAdmin:
    rag_indexed, rag_status, rag_chunk_count = rag_summary
    return ContentAdmin(
        id=content.id,
        kind=cast(ContentKind, content.kind),
        resource_type=cast(ResourceType | None, content.resource_type),
        term=cast(AcademicTerm | None, content.term),
        academic_year=content.academic_year,
        author_or_source=content.author_or_source,
        subject_id=content.subject_id,
        chapter_id=content.chapter_id,
        category_id=content.category_id,
        status=cast(PublicationStatus, content.status),
        sort_order=content.sort_order,
        published_at=content.published_at,
        translations=[
            ContentTranslation(
                locale=cast(LocaleCode, item.locale),
                title=item.title,
                description=item.description,
                body=item.body,
            )
            for item in translations
        ],
        files=[_file_summary(association, stored) for association, stored in files],
        rag_indexed=rag_indexed,
        rag_status=cast(RagIndexStatus, rag_status),
        rag_chunk_count=rag_chunk_count,
        created_at=content.created_at,
        updated_at=content.updated_at,
    )


def _translation_inputs(translations: list[ContentTranslationModel]) -> list[ContentTranslation]:
    return [
        ContentTranslation(
            locale=cast(LocaleCode, item.locale),
            title=item.title,
            description=item.description,
            body=item.body,
        )
        for item in translations
    ]


def _invalid_parent(detail: str) -> InvalidRequestError:
    return InvalidRequestError(code="invalid_catalog_relationship", detail=detail)
