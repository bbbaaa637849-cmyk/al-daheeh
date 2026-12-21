from __future__ import annotations

import csv
import json
from io import StringIO
from typing import cast
from uuid import UUID

from sqlalchemy.ext.asyncio import AsyncSession

from app.core.errors import InvalidRequestError, NotFoundError
from app.modules.assessments.grading import grade_answer, practice_awarded_marks, validate_answer
from app.modules.assessments.models import QuestionRevisionTranslation
from app.modules.assessments.repository import (
    QuestionBundle,
    QuestionOptionBundle,
    QuestionRepository,
)
from app.modules.assessments.schemas import (
    AnswerValue,
    FlatQuestionImportItem,
    LocaleCode,
    PublicationStatus,
    QuestionAdmin,
    QuestionAdminPage,
    QuestionCreate,
    QuestionDifficulty,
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
)
from app.modules.catalog.service import CatalogService
from app.shared.pagination import decode_uuid_cursor, encode_uuid_cursor


class QuestionService:
    def __init__(
        self,
        *,
        questions: QuestionRepository,
        catalog: CatalogService,
        session: AsyncSession,
    ) -> None:
        self._questions = questions
        self._catalog = catalog
        self._session = session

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
    ) -> QuestionPage:
        rows = await self._questions.list_questions(
            cursor=decode_uuid_cursor(cursor),
            limit=limit + 1,
            published_only=True,
            subject_id=subject_id,
            chapter_id=chapter_id,
            lesson_id=lesson_id,
            difficulty=difficulty,
            question_type=question_type,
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
        )
        awarded_marks = practice_awarded_marks(
            bundle.revision.question_type,
            request.answer,
            bundle.revision.correct_answer,
            bundle.revision.marks,
            bundle.revision.partial_credit_keywords,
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
            awarded_marks=awarded_marks,
            marks=bundle.revision.marks,
            correct_answer=cast(AnswerValue, bundle.revision.correct_answer),
            explanation=translation.explanation,
        )

    async def admin_list_questions(
        self,
        *,
        cursor: str | None,
        limit: int,
        subject_id: UUID | None,
        chapter_id: UUID | None,
        lesson_id: UUID | None,
        difficulty: QuestionDifficulty | None,
        question_type: QuestionType | None,
        status: PublicationStatus | None,
        query: str | None = None,
    ) -> QuestionAdminPage:
        rows = await self._questions.list_questions(
            cursor=decode_uuid_cursor(cursor),
            limit=limit + 1,
            published_only=False,
            subject_id=subject_id,
            chapter_id=chapter_id,
            lesson_id=lesson_id,
            difficulty=difficulty,
            question_type=question_type,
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


def _page(rows: list[QuestionBundle], limit: int) -> tuple[list[QuestionBundle], str | None]:
    visible = rows[:limit]
    next_cursor = (
        encode_uuid_cursor(visible[-1].question.id) if len(rows) > limit and visible else None
    )
    return visible, next_cursor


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
        marks=bundle.revision.marks,
        unit=bundle.revision.unit,
    )


def _admin_view(bundle: QuestionBundle) -> QuestionAdmin:
    return QuestionAdmin(
        id=bundle.question.id,
        subject_id=bundle.question.subject_id,
        chapter_id=bundle.question.chapter_id,
        lesson_id=bundle.question.lesson_id,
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
        marks=bundle.revision.marks,
        partial_credit_keywords=bundle.revision.partial_credit_keywords,
        created_by=bundle.question.created_by_user_id,
        created_at=bundle.question.created_at,
        updated_at=bundle.question.updated_at,
        published_at=bundle.revision.published_at,
    )


def _parse_import(request: QuestionImportRequest) -> list[QuestionCreate]:
    try:
        flat_items = (
            _parse_json_import(request.content)
            if request.format == "json"
            else _parse_csv_import(request.content)
        )
        return [_flat_to_create(item, request.locale) for item in flat_items]
    except (csv.Error, json.JSONDecodeError, TypeError, ValueError) as error:
        raise InvalidRequestError(
            code="invalid_question_import",
            detail="The structured question import is invalid.",
        ) from error


def _parse_json_import(content: str) -> list[FlatQuestionImportItem]:
    payload = json.loads(content)
    if isinstance(payload, dict):
        payload = payload.get("questions")
    if not isinstance(payload, list) or not payload:
        raise ValueError("JSON import must contain a non-empty question array.")
    return [FlatQuestionImportItem.model_validate(item) for item in payload]


def _parse_csv_import(content: str) -> list[FlatQuestionImportItem]:
    reader = csv.DictReader(StringIO(content))
    required = {
        "subject_id",
        "difficulty",
        "question_type",
        "question_text",
        "correct_answer",
        "explanation",
        "marks",
    }
    if reader.fieldnames is None or not required.issubset(reader.fieldnames):
        raise ValueError("CSV import is missing required columns.")
    items: list[FlatQuestionImportItem] = []
    for row in reader:
        question_type = row["question_type"].strip()
        options_text = row.get("options_json", "").strip()
        options = json.loads(options_text) if options_text else []
        raw_answer: object = row["correct_answer"].strip()
        if question_type == "true_false":
            normalized = cast(str, raw_answer).casefold()
            if normalized not in {"true", "false"}:
                raise ValueError("True/false CSV answers must be true or false.")
            raw_answer = normalized == "true"
        elif question_type == "numerical":
            raw_answer = float(cast(str, raw_answer))
        items.append(
            FlatQuestionImportItem.model_validate(
                {
                    "subject_id": row["subject_id"].strip(),
                    "chapter_id": row.get("chapter_id", "").strip() or None,
                    "lesson_id": row.get("lesson_id", "").strip() or None,
                    "difficulty": row["difficulty"].strip(),
                    "question_type": question_type,
                    "question_text": row["question_text"],
                    "options": options,
                    "correct_answer": raw_answer,
                    "explanation": row["explanation"],
                    "marks": int(row["marks"]),
                    "status": row.get("status", "").strip() or "draft",
                }
            )
        )
    if not items:
        raise ValueError("CSV import must contain at least one question.")
    return items


def _flat_to_create(item: FlatQuestionImportItem, locale: LocaleCode) -> QuestionCreate:
    return QuestionCreate(
        subject_id=item.subject_id,
        chapter_id=item.chapter_id,
        lesson_id=item.lesson_id,
        difficulty=item.difficulty,
        question_type=item.question_type,
        translations=[
            QuestionTranslationInput(
                locale=locale,
                question_text=item.question_text,
                explanation=item.explanation,
            )
        ],
        options=[
            QuestionOptionInput(
                key=option.key,
                translations=[QuestionOptionTranslationInput(locale=locale, text=option.text)],
            )
            for option in item.options
        ],
        correct_answer=item.correct_answer,
        marks=item.marks,
        status=item.status,
    )
