from __future__ import annotations

import csv
import json
import struct
from collections.abc import AsyncIterable, AsyncIterator
from dataclasses import dataclass
from io import StringIO
from pathlib import Path
from typing import BinaryIO, cast
from uuid import UUID

from sqlalchemy.ext.asyncio import AsyncSession

from app.core.errors import InvalidRequestError, NotFoundError
from app.modules.assessments.grading import grade_answer, practice_awarded_marks, validate_answer
from app.modules.assessments.models import (
    AssessmentMedia,
    QuestionGroupTranslation,
    QuestionRevisionTranslation,
)
from app.modules.assessments.repository import (
    QuestionBundle,
    QuestionGroupBundle,
    QuestionOptionBundle,
    QuestionRepository,
)
from app.modules.assessments.schemas import (
    AnswerValue,
    AssessmentMediaView,
    CognitiveLevel,
    FlatQuestionImportItem,
    LocaleCode,
    PublicationStatus,
    QuestionAdmin,
    QuestionAdminPage,
    QuestionCreate,
    QuestionDifficulty,
    QuestionGroupAdmin,
    QuestionGroupAdminPage,
    QuestionGroupCreate,
    QuestionGroupTranslationView,
    QuestionGroupUpdate,
    QuestionGroupView,
    QuestionImportRequest,
    QuestionImportResult,
    QuestionOptionAdmin,
    QuestionOptionInput,
    QuestionOptionTranslationInput,
    QuestionOptionTranslationView,
    QuestionOptionView,
    QuestionPage,
    QuestionSubmission,
    QuestionSubmissionResult,
    QuestionTranslationInput,
    QuestionTranslationView,
    QuestionType,
    QuestionUpdate,
    QuestionView,
    TermCode,
)
from app.modules.catalog.service import CatalogService
from app.providers.storage import StagedObject, StorageProvider
from app.shared.pagination import decode_uuid_cursor, encode_uuid_cursor

MAX_ASSESSMENT_MEDIA_BYTES = 10 * 1024 * 1024  # 10 MB


@dataclass(frozen=True, slots=True)
class MediaDownload:
    storage_key: str
    mime_type: str
    size_bytes: int
    sha256: str


def media_content_url(media_id: UUID | None) -> str | None:
    if media_id is None:
        return None
    return f"/v1/questions/media/{media_id}/content"


class QuestionService:
    def __init__(
        self,
        *,
        questions: QuestionRepository,
        catalog: CatalogService,
        session: AsyncSession,
        storage: StorageProvider | None = None,
    ) -> None:
        self._questions = questions
        self._catalog = catalog
        self._session = session
        self._storage = storage

    # ── Assessment media (PNG / JPEG / WebP) ────────────────────────────────

    async def upload_media(
        self,
        *,
        filename: str,
        content_type: str | None,
        chunks: AsyncIterable[bytes],
        created_by_user_id: UUID,
    ) -> AssessmentMediaView:
        if self._storage is None:
            raise RuntimeError("StorageProvider is required for assessment media uploads.")
        safe_filename = _validate_media_filename(filename)
        expected_mime = _media_mime_from_filename(safe_filename)
        if content_type is not None and content_type.split(";", 1)[0].strip().lower() not in {
            expected_mime,
            "application/octet-stream",
        }:
            raise InvalidRequestError(
                code="invalid_media_mime",
                detail="Question images must be PNG, JPEG, or WebP with a matching MIME type.",
            )
        staged = await self._storage.stage(chunks, max_bytes=MAX_ASSESSMENT_MEDIA_BYTES)
        promoted_key: str | None = None
        committed = False
        try:
            detected_mime, width, height = _inspect_media_image(staged)
            if detected_mime != expected_mime:
                raise InvalidRequestError(
                    code="invalid_media_signature",
                    detail="The uploaded image bytes do not match the declared file extension.",
                )
            if width > 4096 or height > 4096 or width * height > 16_777_216:
                raise InvalidRequestError(
                    code="media_dimensions_exceeded",
                    detail="Question image dimensions must not exceed 4096 by 4096 pixels.",
                )
            promoted_key = await self._storage.promote(staged, namespace="media")
            media = await self._questions.create_media(
                storage_key=promoted_key,
                original_filename=safe_filename,
                mime_type=detected_mime,
                size_bytes=staged.size_bytes,
                sha256=staged.sha256,
                width=width,
                height=height,
                created_by_user_id=created_by_user_id,
            )
            await self._session.commit()
            committed = True
        except BaseException:
            if not committed:
                await self._session.rollback()
                await self._storage.discard(staged)
                if promoted_key is not None:
                    if await self._questions.media_reference_count(promoted_key) == 0:
                        await self._storage.delete(promoted_key)
            raise
        return _media_view(media)

    async def prepare_media_download(
        self,
        media_id: UUID,
        *,
        user_id: UUID,
        is_admin: bool,
    ) -> MediaDownload:
        if self._storage is None:
            raise RuntimeError("StorageProvider is required for assessment media downloads.")
        media = await self._questions.get_media(media_id)
        if media is None or not await self._storage.exists(media.storage_key):
            raise NotFoundError("The question image was not found.")
        if not is_admin:
            allowed = await self._questions.media_is_student_accessible(
                media_id, user_id=user_id
            )
            if not allowed:
                raise NotFoundError("The question image was not found.")
        return MediaDownload(
            storage_key=media.storage_key,
            mime_type=media.mime_type,
            size_bytes=media.size_bytes,
            sha256=media.sha256,
        )

    def stream_media(self, media: MediaDownload) -> AsyncIterator[bytes]:
        if self._storage is None:
            raise RuntimeError("StorageProvider is required for assessment media downloads.")
        return self._storage.iter_range(
            media.storage_key,
            start=0,
            end_inclusive=media.size_bytes - 1,
        )

    # ── Passages / Question Groups ──────────────────────────────────────────

    async def admin_list_groups(
        self,
        *,
        cursor: str | None,
        limit: int,
        subject_id: UUID | None = None,
        chapter_id: UUID | None = None,
        lesson_id: UUID | None = None,
        status: PublicationStatus | None = None,
        query: str | None = None,
    ) -> QuestionGroupAdminPage:
        rows = await self._questions.list_groups(
            cursor=decode_uuid_cursor(cursor),
            limit=limit + 1,
            published_only=False,
            subject_id=subject_id,
            chapter_id=chapter_id,
            lesson_id=lesson_id,
            status=status,
            query=query.strip() if query else None,
        )
        visible = rows[:limit]
        next_cursor = (
            encode_uuid_cursor(visible[-1].group.id) if len(rows) > limit and visible else None
        )
        return QuestionGroupAdminPage(
            items=[_group_admin_view(item) for item in visible],
            next_cursor=next_cursor,
        )

    async def admin_get_group(self, group_id: UUID) -> QuestionGroupAdmin:
        bundle = await self._questions.get_group(group_id, published_only=False)
        if bundle is None:
            raise NotFoundError("The question passage was not found.")
        return _group_admin_view(bundle)

    async def create_group(
        self, request: QuestionGroupCreate, *, created_by_user_id: UUID
    ) -> QuestionGroupAdmin:
        await self._catalog.validate_question_classification(
            subject_id=request.subject_id,
            chapter_id=request.chapter_id,
            lesson_id=request.lesson_id,
            publishing=request.status == "published",
        )
        await self._validate_media_id(request.image_media_id)
        bundle = await self._questions.create_group(
            request, created_by_user_id=created_by_user_id
        )
        await self._session.commit()
        return _group_admin_view(bundle)

    async def update_group(
        self, group_id: UUID, request: QuestionGroupUpdate
    ) -> QuestionGroupAdmin:
        await self._catalog.validate_question_classification(
            subject_id=request.subject_id,
            chapter_id=request.chapter_id,
            lesson_id=request.lesson_id,
            publishing=request.status == "published",
        )
        await self._validate_media_id(request.image_media_id)
        bundle = await self._questions.update_group(group_id, request)
        if bundle is None:
            raise NotFoundError("The question passage was not found.")
        await self._session.commit()
        return _group_admin_view(bundle)

    async def delete_group(self, group_id: UUID) -> None:
        deleted = await self._questions.delete_group(group_id)
        if deleted is None:
            raise NotFoundError("The question passage was not found.")
        await self._session.commit()

    # ── Student Question Bank ───────────────────────────────────────────────

    async def list_questions(
        self,
        *,
        locale: LocaleCode,
        cursor: str | None,
        limit: int,
        subject_id: UUID | None,
        chapter_id: UUID | None,
        lesson_id: UUID | None,
        difficulty: QuestionDifficulty | None,
        question_type: QuestionType | None,
        group_id: UUID | None = None,
        cognitive_level: CognitiveLevel | None = None,
        term: TermCode | None = None,
        exam_year: int | None = None,
    ) -> QuestionPage:
        rows = await self._questions.list_questions(
            cursor=decode_uuid_cursor(cursor),
            limit=limit + 1,
            published_only=True,
            subject_id=subject_id,
            chapter_id=chapter_id,
            lesson_id=lesson_id,
            group_id=group_id,
            difficulty=difficulty,
            question_type=question_type,
            cognitive_level=cognitive_level,
            term=term,
            exam_year=exam_year,
        )
        visible, next_cursor = _page(rows, limit)
        return QuestionPage(
            items=[_student_view(item, locale) for item in visible],
            next_cursor=next_cursor,
        )

    async def get_question(self, question_id: UUID, *, locale: LocaleCode) -> QuestionView:
        bundle = await self._questions.get_current(question_id, published_only=True)
        if bundle is None:
            raise NotFoundError("The question was not found or is not published.")
        return _student_view(bundle, locale)

    async def save_question(self, *, user_id: UUID, question_id: UUID) -> None:
        await self.get_question(question_id, locale="en")
        await self._questions.save_question(user_id=user_id, question_id=question_id)
        await self._session.commit()

    async def remove_saved_question(self, *, user_id: UUID, question_id: UUID) -> None:
        await self._questions.remove_saved_question(user_id=user_id, question_id=question_id)
        await self._session.commit()

    async def list_saved_questions(
        self,
        *,
        user_id: UUID,
        locale: LocaleCode,
        cursor: str | None,
        limit: int,
        query: str | None,
    ) -> QuestionPage:
        ids = await self._questions.list_saved_question_ids(
            user_id=user_id,
            cursor=decode_uuid_cursor(cursor),
            limit=limit + 1,
            query=query.strip() if query else None,
        )
        visible = ids[:limit]
        rows = await self._questions.get_currents(visible, published_only=True)
        next_cursor = encode_uuid_cursor(visible[-1]) if len(ids) > limit else None
        return QuestionPage(
            items=[_student_view(item, locale) for item in rows], next_cursor=next_cursor
        )

    async def submit_answer(
        self,
        question_id: UUID,
        request: QuestionSubmission,
        *,
        user_id: UUID,
        locale: LocaleCode,
    ) -> QuestionSubmissionResult:
        bundle = await self._questions.get_revision(
            question_id=question_id,
            revision_id=request.revision_id,
            published_only=True,
        )
        if bundle is None:
            raise NotFoundError("The published question revision was not found.")
        validate_answer(
            bundle.revision.question_type,
            request.answer,
            option_keys={option.option.option_key for option in bundle.options},
        )
        is_correct = grade_answer(
            bundle.revision.question_type,
            request.answer,
            bundle.revision.correct_answer,
            numeric_tolerance=bundle.revision.numeric_tolerance,
            partial_credit_keywords=(
                bundle.revision.partial_credit_keywords
                if bundle.revision.question_type == "essay"
                else None
            ),
        )
        awarded_marks = practice_awarded_marks(
            bundle.revision.question_type,
            request.answer,
            bundle.revision.correct_answer,
            bundle.revision.marks,
            bundle.revision.partial_credit_keywords,
            numeric_tolerance=bundle.revision.numeric_tolerance,
        )
        attempt = await self._questions.add_attempt(
            question_id=question_id,
            revision_id=request.revision_id,
            user_id=user_id,
            submitted_answer=request.answer,
            is_correct=is_correct,
            awarded_marks=awarded_marks,
        )
        await self._session.commit()
        translation = _translation(bundle, locale)
        return QuestionSubmissionResult(
            attempt_id=attempt.id,
            question_id=question_id,
            revision_id=request.revision_id,
            is_correct=is_correct,
            awarded_marks=float(awarded_marks),
            marks=float(bundle.revision.marks),
            correct_answer=cast(AnswerValue, bundle.revision.correct_answer),
            explanation=translation.explanation,
        )

    # ── Admin Question Bank ─────────────────────────────────────────────────

    async def admin_list_questions(
        self,
        *,
        cursor: str | None,
        limit: int,
        grade_level_id: UUID | None = None,
        subject_id: UUID | None = None,
        chapter_id: UUID | None = None,
        lesson_id: UUID | None = None,
        group_id: UUID | None = None,
        difficulty: QuestionDifficulty | None = None,
        question_type: QuestionType | None = None,
        cognitive_level: CognitiveLevel | None = None,
        term: TermCode | None = None,
        exam_year: int | None = None,
        source_tag: str | None = None,
        status: PublicationStatus | None = None,
        query: str | None = None,
    ) -> QuestionAdminPage:
        rows = await self._questions.list_questions(
            cursor=decode_uuid_cursor(cursor),
            limit=limit + 1,
            published_only=False,
            grade_level_id=grade_level_id,
            subject_id=subject_id,
            chapter_id=chapter_id,
            lesson_id=lesson_id,
            group_id=group_id,
            difficulty=difficulty,
            question_type=question_type,
            cognitive_level=cognitive_level,
            term=term,
            exam_year=exam_year,
            source_tag=source_tag,
            status=status,
            query=query,
        )
        visible, next_cursor = _page(rows, limit)
        return QuestionAdminPage(
            items=[_admin_view(item) for item in visible],
            next_cursor=next_cursor,
        )

    async def admin_get_question(self, question_id: UUID) -> QuestionAdmin:
        bundle = await self._questions.get_current(question_id, published_only=False)
        if bundle is None:
            raise NotFoundError("The question was not found.")
        return _admin_view(bundle)

    async def create_question(
        self, request: QuestionCreate, *, created_by_user_id: UUID, commit: bool = True
    ) -> QuestionAdmin:
        await self._catalog.validate_question_classification(
            subject_id=request.subject_id,
            chapter_id=request.chapter_id,
            lesson_id=request.lesson_id,
            publishing=request.status == "published",
        )
        await self._validate_group_id(request.group_id, subject_id=request.subject_id)
        await self._validate_media_id(request.image_media_id)
        bundle = await self._questions.create_question(
            request, created_by_user_id=created_by_user_id
        )
        if commit:
            await self._session.commit()
        return _admin_view(bundle)

    async def update_question(
        self,
        question_id: UUID,
        request: QuestionUpdate,
        *,
        updated_by_user_id: UUID,
    ) -> QuestionAdmin:
        await self._catalog.validate_question_classification(
            subject_id=request.subject_id,
            chapter_id=request.chapter_id,
            lesson_id=request.lesson_id,
            publishing=request.status == "published",
        )
        await self._validate_group_id(request.group_id, subject_id=request.subject_id)
        await self._validate_media_id(request.image_media_id)
        bundle = await self._questions.update_question(
            question_id,
            request,
            updated_by_user_id=updated_by_user_id,
        )
        if bundle is None:
            raise NotFoundError("The question was not found.")
        await self._session.commit()
        return _admin_view(bundle)

    async def delete_question(self, question_id: UUID) -> None:
        deleted = await self._questions.delete_question(question_id)
        if deleted is None:
            raise NotFoundError("The question was not found.")
        await self._session.commit()

    async def import_questions(
        self, request: QuestionImportRequest, *, created_by_user_id: UUID
    ) -> QuestionImportResult:
        items = _parse_import(request)
        if len(items) > 200:
            raise InvalidRequestError(
                code="question_import_too_large",
                detail="A single import may contain no more than 200 questions.",
            )
        created: list[QuestionAdmin] = []
        for item in items:
            created.append(
                await self.create_question(
                    item,
                    created_by_user_id=created_by_user_id,
                    commit=False,
                )
            )
        await self._session.commit()
        return QuestionImportResult(created_count=len(created), questions=created)

    async def _validate_group_id(self, group_id: UUID | None, *, subject_id: UUID) -> None:
        if group_id is None:
            return
        group_bundle = await self._questions.get_group(group_id, published_only=False)
        if group_bundle is None:
            raise NotFoundError("The referenced question passage was not found.")
        if group_bundle.group.subject_id != subject_id:
            raise InvalidRequestError(
                code="invalid_question_group_subject",
                detail="The selected question passage must belong to the same subject.",
            )

    async def _validate_media_id(self, media_id: UUID | None) -> None:
        if media_id is None:
            return
        media = await self._questions.get_media(media_id)
        if media is None:
            raise NotFoundError("The referenced question image was not found.")


def _page(rows: list[QuestionBundle], limit: int) -> tuple[list[QuestionBundle], str | None]:
    visible = rows[:limit]
    next_cursor = (
        encode_uuid_cursor(visible[-1].question.id) if len(rows) > limit and visible else None
    )
    return visible, next_cursor


def _media_view(media: AssessmentMedia) -> AssessmentMediaView:
    return AssessmentMediaView(
        id=media.id,
        original_filename=media.original_filename,
        mime_type=media.mime_type,
        size_bytes=media.size_bytes,
        width=media.width,
        height=media.height,
        url=media_content_url(media.id) or "",
        created_at=media.created_at,
    )


def _group_translation(
    bundle: QuestionGroupBundle, locale: LocaleCode
) -> QuestionGroupTranslation:
    preferred = next((item for item in bundle.translations if item.locale == locale), None)
    english = next((item for item in bundle.translations if item.locale == "en"), None)
    selected = preferred or english or (bundle.translations[0] if bundle.translations else None)
    if selected is None:
        raise RuntimeError("A question passage must have at least one translation.")
    return selected


def _group_admin_view(bundle: QuestionGroupBundle) -> QuestionGroupAdmin:
    return QuestionGroupAdmin(
        id=bundle.group.id,
        subject_id=bundle.group.subject_id,
        chapter_id=bundle.group.chapter_id,
        lesson_id=bundle.group.lesson_id,
        status=cast(PublicationStatus, bundle.group.status),
        image_media_id=bundle.group.image_media_id,
        image_url=media_content_url(bundle.group.image_media_id),
        translations=[
            QuestionGroupTranslationView(
                locale=cast(LocaleCode, item.locale),
                title=item.title,
                passage_text=item.passage_text,
            )
            for item in bundle.translations
        ],
        created_by=bundle.group.created_by_user_id,
        created_at=bundle.group.created_at,
        updated_at=bundle.group.updated_at,
    )


def group_student_view(
    bundle: QuestionGroupBundle | None, locale: LocaleCode
) -> QuestionGroupView | None:
    if bundle is None or not bundle.translations:
        return None
    translation = _group_translation(bundle, locale)
    return QuestionGroupView(
        id=bundle.group.id,
        locale=cast(LocaleCode, translation.locale),
        title=translation.title,
        passage_text=translation.passage_text,
        image_media_id=bundle.group.image_media_id,
        image_url=media_content_url(bundle.group.image_media_id),
    )


def _translation(bundle: QuestionBundle, locale: LocaleCode) -> QuestionRevisionTranslation:
    preferred = next((item for item in bundle.translations if item.locale == locale), None)
    english = next((item for item in bundle.translations if item.locale == "en"), None)
    if preferred is not None:
        return preferred
    if english is not None:
        return english
    if bundle.translations:
        return bundle.translations[0]
    raise RuntimeError("A question revision must have at least one translation.")


def _option_text(option: QuestionOptionBundle, locale: LocaleCode) -> str:
    preferred = next((item for item in option.translations if item.locale == locale), None)
    english = next((item for item in option.translations if item.locale == "en"), None)
    selected = preferred or english or (option.translations[0] if option.translations else None)
    if selected is None:
        raise RuntimeError("A question option must have at least one translation.")
    return selected.text


def _student_view(bundle: QuestionBundle, locale: LocaleCode) -> QuestionView:
    translation = _translation(bundle, locale)
    resolved_locale = cast(LocaleCode, translation.locale)
    return QuestionView(
        id=bundle.question.id,
        revision_id=bundle.revision.id,
        subject_id=bundle.question.subject_id,
        chapter_id=bundle.question.chapter_id,
        lesson_id=bundle.question.lesson_id,
        group_id=bundle.question.group_id,
        group=group_student_view(bundle.group, resolved_locale),
        locale=resolved_locale,
        available_locales=[cast(LocaleCode, item.locale) for item in bundle.translations],
        difficulty=cast(QuestionDifficulty, bundle.revision.difficulty),
        question_type=cast(QuestionType, bundle.revision.question_type),
        question_text=translation.question_text,
        options=[
            QuestionOptionView(
                id=option.option.id,
                key=option.option.option_key,
                text=_option_text(option, resolved_locale),
            )
            for option in bundle.options
        ],
        marks=float(bundle.revision.marks),
        unit=bundle.revision.unit,
        numeric_tolerance=(
            float(bundle.revision.numeric_tolerance)
            if bundle.revision.numeric_tolerance is not None
            else None
        ),
        cognitive_level=cast(CognitiveLevel | None, bundle.revision.cognitive_level),
        source_tag=bundle.revision.source_tag,
        exam_year=bundle.revision.exam_year,
        term=cast(TermCode | None, bundle.revision.term),
        image_media_id=bundle.revision.image_media_id,
        image_url=media_content_url(bundle.revision.image_media_id),
    )


def _admin_view(bundle: QuestionBundle) -> QuestionAdmin:
    return QuestionAdmin(
        id=bundle.question.id,
        subject_id=bundle.question.subject_id,
        chapter_id=bundle.question.chapter_id,
        lesson_id=bundle.question.lesson_id,
        group_id=bundle.question.group_id,
        difficulty=cast(QuestionDifficulty, bundle.revision.difficulty),
        question_type=cast(QuestionType, bundle.revision.question_type),
        status=cast(PublicationStatus, bundle.question.status),
        current_revision_id=bundle.revision.id,
        version=bundle.revision.version,
        translations=[
            QuestionTranslationView(
                locale=cast(LocaleCode, item.locale),
                question_text=item.question_text,
                explanation=item.explanation,
            )
            for item in bundle.translations
        ],
        options=[
            QuestionOptionAdmin(
                id=option.option.id,
                key=option.option.option_key,
                position=option.option.position,
                translations=[
                    QuestionOptionTranslationView(
                        locale=cast(LocaleCode, item.locale), text=item.text
                    )
                    for item in option.translations
                ],
            )
            for option in bundle.options
        ],
        correct_answer=cast(AnswerValue, bundle.revision.correct_answer),
        unit=bundle.revision.unit,
        numeric_tolerance=(
            float(bundle.revision.numeric_tolerance)
            if bundle.revision.numeric_tolerance is not None
            else None
        ),
        marks=float(bundle.revision.marks),
        partial_credit_keywords=bundle.revision.partial_credit_keywords,
        cognitive_level=cast(CognitiveLevel | None, bundle.revision.cognitive_level),
        source_tag=bundle.revision.source_tag,
        exam_year=bundle.revision.exam_year,
        term=cast(TermCode | None, bundle.revision.term),
        image_media_id=bundle.revision.image_media_id,
        image_url=media_content_url(bundle.revision.image_media_id),
        created_by=bundle.question.created_by_user_id,
        created_at=bundle.question.created_at,
        updated_at=bundle.question.updated_at,
        published_at=bundle.revision.published_at,
    )


def _parse_import(request: QuestionImportRequest) -> list[QuestionCreate]:
    try:
        cleaned_content = request.content.lstrip("\ufeff")
        flat_items = (
            _parse_json_import(cleaned_content)
            if request.format == "json"
            else _parse_csv_import(
                cleaned_content, has_default_subject=request.default_subject_id is not None
            )
        )
        return [_flat_to_create(item, request) for item in flat_items]
    except (csv.Error, json.JSONDecodeError, TypeError, ValueError) as error:
        raise InvalidRequestError(
            code="invalid_question_import",
            detail=f"The structured question import is invalid: {error}",
        ) from error


def _parse_json_import(content: str) -> list[FlatQuestionImportItem]:
    payload = json.loads(content)
    if isinstance(payload, dict):
        payload = payload.get("questions")
    if not isinstance(payload, list) or not payload:
        raise ValueError("JSON import must contain a non-empty question array.")
    return [FlatQuestionImportItem.model_validate(item) for item in payload]


def _parse_csv_import(
    content: str, *, has_default_subject: bool
) -> list[FlatQuestionImportItem]:
    reader = csv.DictReader(StringIO(content))
    required = {
        "difficulty",
        "question_type",
        "question_text",
        "correct_answer",
        "explanation",
        "marks",
    }
    if not has_default_subject:
        required.add("subject_id")
    if reader.fieldnames is None:
        raise ValueError("CSV import has no header row.")
    normalized_headers = {name.strip() for name in reader.fieldnames if name}
    if not required.issubset(normalized_headers):
        missing = sorted(required - normalized_headers)
        raise ValueError(f"CSV import is missing required columns: {', '.join(missing)}.")
    items: list[FlatQuestionImportItem] = []
    for raw_row in reader:
        row = {(key or "").strip(): (value or "") for key, value in raw_row.items()}
        if not any(val.strip() for val in row.values()):
            continue
        question_type = row["question_type"].strip()
        options_text = row.get("options_json", "").strip()
        if options_text:
            options = json.loads(options_text)
        else:
            options = []
            for key_letter in ("A", "B", "C", "D", "E", "F"):
                col = row.get(f"option_{key_letter.lower()}", "").strip()
                if col:
                    options.append({"key": key_letter, "text": col})

        raw_answer_str = row["correct_answer"].strip()
        raw_answer: object = raw_answer_str
        if question_type == "true_false":
            normalized = raw_answer_str.casefold()
            if normalized not in {"true", "false"}:
                raise ValueError("True/false CSV answers must be true or false.")
            raw_answer = normalized == "true"
        elif question_type == "numerical":
            raw_answer = float(raw_answer_str)
        elif question_type == "multi_select":
            if raw_answer_str.startswith("["):
                parsed_list = json.loads(raw_answer_str)
                if not isinstance(parsed_list, list):
                    raise ValueError("Multi-select CSV answer must be a list of option keys.")
                raw_answer = [str(item).strip() for item in parsed_list if str(item).strip()]
            else:
                sep = "|" if "|" in raw_answer_str else (";" if ";" in raw_answer_str else ",")
                raw_answer = [
                    part.strip() for part in raw_answer_str.split(sep) if part.strip()
                ]

        keywords_raw = row.get("partial_credit_keywords", "").strip()
        keywords: list[str] = []
        if keywords_raw:
            if keywords_raw.startswith("["):
                parsed_kw = json.loads(keywords_raw)
                if not isinstance(parsed_kw, list):
                    raise ValueError("partial_credit_keywords must be a JSON array or delimited list.")
                keywords = [str(item).strip() for item in parsed_kw if str(item).strip()]
            else:
                sep = "|" if "|" in keywords_raw else (";" if ";" in keywords_raw else ",")
                keywords = [part.strip() for part in keywords_raw.split(sep) if part.strip()]

        tolerance_raw = row.get("numeric_tolerance", "").strip()
        exam_year_raw = row.get("exam_year", "").strip()
        items.append(
            FlatQuestionImportItem.model_validate(
                {
                    "subject_id": row.get("subject_id", "").strip() or None,
                    "chapter_id": row.get("chapter_id", "").strip() or None,
                    "lesson_id": row.get("lesson_id", "").strip() or None,
                    "group_id": row.get("group_id", "").strip() or None,
                    "difficulty": row["difficulty"].strip(),
                    "question_type": question_type,
                    "question_text": row["question_text"],
                    "options": options,
                    "correct_answer": raw_answer,
                    "explanation": row["explanation"],
                    "unit": row.get("unit", "").strip() or None,
                    "numeric_tolerance": float(tolerance_raw) if tolerance_raw else None,
                    "partial_credit_keywords": keywords,
                    "cognitive_level": row.get("cognitive_level", "").strip() or None,
                    "source_tag": row.get("source_tag", "").strip() or None,
                    "exam_year": int(exam_year_raw) if exam_year_raw else None,
                    "term": row.get("term", "").strip() or None,
                    "marks": float(row["marks"]),
                    "status": row.get("status", "").strip() or None,
                }
            )
        )
    if not items:
        raise ValueError("CSV import must contain at least one question.")
    return items


def _flat_to_create(
    item: FlatQuestionImportItem, request: QuestionImportRequest
) -> QuestionCreate:
    subject_id = item.subject_id or request.default_subject_id
    if subject_id is None:
        raise ValueError(
            "Each imported question requires a subject_id or a default_subject_id."
        )
    chapter_id = item.chapter_id if item.chapter_id is not None else request.default_chapter_id
    lesson_id = item.lesson_id if item.lesson_id is not None else request.default_lesson_id
    group_id = item.group_id if item.group_id is not None else request.default_group_id
    term = item.term if item.term is not None else request.default_term
    status = item.status or request.default_status or "draft"
    return QuestionCreate(
        subject_id=subject_id,
        chapter_id=chapter_id,
        lesson_id=lesson_id,
        group_id=group_id,
        difficulty=item.difficulty,
        question_type=item.question_type,
        translations=[
            QuestionTranslationInput(
                locale=request.locale,
                question_text=item.question_text,
                explanation=item.explanation,
            )
        ],
        options=[
            QuestionOptionInput(
                key=option.key,
                translations=[
                    QuestionOptionTranslationInput(locale=request.locale, text=option.text)
                ],
            )
            for option in item.options
        ],
        correct_answer=item.correct_answer,
        unit=item.unit,
        numeric_tolerance=item.numeric_tolerance,
        partial_credit_keywords=item.partial_credit_keywords,
        cognitive_level=item.cognitive_level,
        source_tag=item.source_tag,
        exam_year=item.exam_year,
        term=term,
        marks=item.marks,
        status=status,
    )


def _validate_media_filename(filename: str) -> str:
    safe = Path(filename).name.strip()
    ext = safe.lower().rsplit(".", 1)[-1] if "." in safe else ""
    if not safe or len(safe) > 255 or ext not in {"jpg", "jpeg", "png", "webp"}:
        raise InvalidRequestError(
            code="invalid_media_filename",
            detail="Question images must have a valid .png, .jpg, .jpeg, or .webp filename.",
        )
    return safe


def _media_mime_from_filename(filename: str) -> str:
    lower = filename.lower()
    if lower.endswith(".png"):
        return "image/png"
    if lower.endswith(".webp"):
        return "image/webp"
    return "image/jpeg"


def _inspect_media_image(staged: StagedObject) -> tuple[str, int, int]:
    if staged.size_bytes == 0:
        raise InvalidRequestError(
            code="empty_media", detail="The uploaded image must not be empty."
        )
    with staged.path.open("rb") as source:
        header = source.read(32)
        if header.startswith(b"\x89PNG\r\n\x1a\n"):
            if len(header) < 24 or header[12:16] != b"IHDR":
                raise InvalidRequestError(
                    code="malformed_media", detail="The PNG image header is malformed."
                )
            width, height = struct.unpack(">II", header[16:24])
            if width < 1 or height < 1:
                raise InvalidRequestError(
                    code="malformed_media", detail="The PNG dimensions are invalid."
                )
            return "image/png", width, height
        if len(header) >= 12 and header[:4] == b"RIFF" and header[8:12] == b"WEBP":
            dimensions = _webp_dimensions(header)
            if dimensions is not None and dimensions[0] >= 1 and dimensions[1] >= 1:
                return "image/webp", dimensions[0], dimensions[1]
            raise InvalidRequestError(
                code="malformed_media", detail="The WebP image header is malformed."
            )
        source.seek(0)
        if source.read(2) == b"\xff\xd8":
            dimensions = _jpeg_dimensions(source)
            if dimensions is not None and dimensions[0] >= 1 and dimensions[1] >= 1:
                return "image/jpeg", dimensions[0], dimensions[1]
    raise InvalidRequestError(
        code="invalid_media_signature",
        detail="Question images must contain valid PNG, JPEG, or WebP bytes.",
    )


def _webp_dimensions(header: bytes) -> tuple[int, int] | None:
    if len(header) < 30:
        return None
    chunk_type = header[12:16]
    if chunk_type == b"VP8X" and len(header) >= 30:
        width = 1 + int.from_bytes(header[24:27], "little")
        height = 1 + int.from_bytes(header[27:30], "little")
        return width, height
    if chunk_type == b"VP8L" and len(header) >= 25 and header[20] == 0x2F:
        bits = int.from_bytes(header[21:25], "little")
        width = (bits & 0x3FFF) + 1
        height = ((bits >> 14) & 0x3FFF) + 1
        return width, height
    if chunk_type == b"VP8 " and len(header) >= 30 and header[23:26] == b"\x9d\x01\x2a":
        width = int.from_bytes(header[26:28], "little") & 0x3FFF
        height = int.from_bytes(header[28:30], "little") & 0x3FFF
        return width, height
    return None


def _jpeg_dimensions(source: BinaryIO) -> tuple[int, int] | None:
    read = source.read
    seek = source.seek
    start_of_frame = {
        0xC0,
        0xC1,
        0xC2,
        0xC3,
        0xC5,
        0xC6,
        0xC7,
        0xC9,
        0xCA,
        0xCB,
        0xCD,
        0xCE,
        0xCF,
    }
    while True:
        byte = read(1)
        if not byte:
            return None
        if byte != b"\xff":
            continue
        while (marker := read(1)) == b"\xff":
            pass
        if not marker:
            return None
        marker_value = marker[0]
        if marker_value in {0xD8, 0xD9} or 0xD0 <= marker_value <= 0xD7:
            continue
        raw_length = read(2)
        if len(raw_length) != 2:
            return None
        segment_length = struct.unpack(">H", raw_length)[0]
        if segment_length < 2:
            return None
        if marker_value in start_of_frame:
            frame = read(5)
            if len(frame) != 5:
                return None
            height, width = struct.unpack(">HH", frame[1:5])
            return width, height
        seek(segment_length - 2, 1)
