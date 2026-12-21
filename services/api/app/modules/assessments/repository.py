from __future__ import annotations

from collections import defaultdict
from collections.abc import Sequence
from dataclasses import dataclass
from datetime import UTC, datetime
from uuid import UUID, uuid4

from sqlalchemy import and_, delete, exists, func, or_, select
from sqlalchemy.dialects.postgresql import insert
from sqlalchemy.ext.asyncio import AsyncSession

from app.modules.assessments.models import (
    PracticeQuestionAttempt,
    Question,
    QuestionOption,
    QuestionOptionTranslation,
    QuestionRevision,
    QuestionRevisionTranslation,
    QuizRevisionQuestion,
    SavedQuestion,
)
from app.modules.assessments.schemas import QuestionCreate
from app.modules.catalog.models import Chapter, ContentItem, Subject


@dataclass(frozen=True, slots=True)
class QuestionOptionBundle:
    option: QuestionOption
    translations: list[QuestionOptionTranslation]


@dataclass(frozen=True, slots=True)
class QuestionBundle:
    question: Question
    revision: QuestionRevision
    translations: list[QuestionRevisionTranslation]
    options: list[QuestionOptionBundle]


class QuestionRepository:
    def __init__(self, session: AsyncSession) -> None:
        self._session = session

    async def save_question(self, *, user_id: UUID, question_id: UUID) -> None:
        await self._session.execute(
            insert(SavedQuestion)
            .values(id=uuid4(), user_id=user_id, question_id=question_id)
            .on_conflict_do_nothing(constraint="uq_saved_questions_user_question")
        )

    async def remove_saved_question(self, *, user_id: UUID, question_id: UUID) -> None:
        await self._session.execute(
            delete(SavedQuestion).where(
                SavedQuestion.user_id == user_id,
                SavedQuestion.question_id == question_id,
            )
        )

    async def list_saved_question_ids(
        self,
        *,
        user_id: UUID,
        cursor: UUID | None,
        limit: int,
        query: str | None,
    ) -> list[UUID]:
        statement = (
            select(SavedQuestion.question_id)
            .join(Question, SavedQuestion.question_id == Question.id)
            .join(QuestionRevision, Question.current_revision_id == QuestionRevision.id)
            .join(Subject, Question.subject_id == Subject.id)
            .outerjoin(Chapter, Question.chapter_id == Chapter.id)
            .outerjoin(ContentItem, Question.lesson_id == ContentItem.id)
            .where(
                SavedQuestion.user_id == user_id,
                Question.status == "published",
                QuestionRevision.published_at.is_not(None),
                Subject.status == "published",
                or_(Question.chapter_id.is_(None), Chapter.status == "published"),
                or_(
                    Question.lesson_id.is_(None),
                    and_(ContentItem.kind == "lesson", ContentItem.status == "published"),
                ),
            )
            .order_by(SavedQuestion.question_id)
            .limit(limit)
        )
        if cursor is not None:
            statement = statement.where(SavedQuestion.question_id > cursor)
        if query:
            escaped = query.replace("\\", "\\\\").replace("%", "\\%").replace("_", "\\_")
            statement = statement.where(
                exists(
                    select(QuestionRevisionTranslation.id).where(
                        QuestionRevisionTranslation.revision_id == QuestionRevision.id,
                        QuestionRevisionTranslation.question_text.ilike(
                            f"%{escaped}%", escape="\\"
                        ),
                    )
                )
            )
        return list((await self._session.scalars(statement)).all())

    async def list_questions(
        self,
        *,
        cursor: UUID | None,
        limit: int,
        published_only: bool,
        subject_id: UUID | None = None,
        chapter_id: UUID | None = None,
        lesson_id: UUID | None = None,
        difficulty: str | None = None,
        question_type: str | None = None,
        status: str | None = None,
        query: str | None = None,
    ) -> list[QuestionBundle]:
        statement = (
            select(Question)
            .join(
                QuestionRevision,
                Question.current_revision_id == QuestionRevision.id,
            )
            .order_by(Question.id)
            .limit(limit)
        )
        if published_only:
            statement = (
                statement.join(Subject, Question.subject_id == Subject.id)
                .outerjoin(Chapter, Question.chapter_id == Chapter.id)
                .outerjoin(ContentItem, Question.lesson_id == ContentItem.id)
                .where(
                    Question.status == "published",
                    QuestionRevision.published_at.is_not(None),
                    Subject.status == "published",
                    or_(Question.chapter_id.is_(None), Chapter.status == "published"),
                    or_(
                        Question.lesson_id.is_(None),
                        and_(
                            ContentItem.kind == "lesson",
                            ContentItem.status == "published",
                        ),
                    ),
                )
            )
        elif status is not None:
            statement = statement.where(Question.status == status)
        if cursor is not None:
            statement = statement.where(Question.id > cursor)
        if subject_id is not None:
            statement = statement.where(Question.subject_id == subject_id)
        if chapter_id is not None:
            statement = statement.where(Question.chapter_id == chapter_id)
        if lesson_id is not None:
            statement = statement.where(Question.lesson_id == lesson_id)
        if difficulty is not None:
            statement = statement.where(QuestionRevision.difficulty == difficulty)
        if question_type is not None:
            statement = statement.where(QuestionRevision.question_type == question_type)
        if query:
            escaped = query.replace("\\", "\\\\").replace("%", "\\%").replace("_", "\\_")
            statement = statement.where(
                exists(
                    select(QuestionRevisionTranslation.id).where(
                        QuestionRevisionTranslation.revision_id == QuestionRevision.id,
                        QuestionRevisionTranslation.question_text.ilike(
                            f"%{escaped}%", escape="\\"
                        ),
                    )
                )
            )
        questions = list((await self._session.scalars(statement)).all())
        return await self._hydrate_current(questions)

    async def get_current(
        self, question_id: UUID, *, published_only: bool
    ) -> QuestionBundle | None:
        statement = select(Question).where(
            Question.id == question_id,
            Question.current_revision_id.is_not(None),
        )
        if published_only:
            statement = (
                statement.join(
                    QuestionRevision,
                    Question.current_revision_id == QuestionRevision.id,
                )
                .join(Subject, Question.subject_id == Subject.id)
                .outerjoin(Chapter, Question.chapter_id == Chapter.id)
                .outerjoin(ContentItem, Question.lesson_id == ContentItem.id)
                .where(
                    Question.status == "published",
                    QuestionRevision.published_at.is_not(None),
                    Subject.status == "published",
                    or_(Question.chapter_id.is_(None), Chapter.status == "published"),
                    or_(
                        Question.lesson_id.is_(None),
                        and_(
                            ContentItem.kind == "lesson",
                            ContentItem.status == "published",
                        ),
                    ),
                )
            )
        question = (await self._session.scalars(statement)).one_or_none()
        if question is None:
            return None
        bundles = await self._hydrate_current([question])
        return bundles[0] if bundles else None

    async def get_currents(
        self, question_ids: Sequence[UUID], *, published_only: bool
    ) -> list[QuestionBundle]:
        if not question_ids:
            return []
        statement = select(Question).where(
            Question.id.in_(question_ids),
            Question.current_revision_id.is_not(None),
        )
        if published_only:
            statement = (
                statement.join(
                    QuestionRevision,
                    Question.current_revision_id == QuestionRevision.id,
                )
                .join(Subject, Question.subject_id == Subject.id)
                .outerjoin(Chapter, Question.chapter_id == Chapter.id)
                .outerjoin(ContentItem, Question.lesson_id == ContentItem.id)
                .where(
                    Question.status == "published",
                    QuestionRevision.published_at.is_not(None),
                    Subject.status == "published",
                    or_(Question.chapter_id.is_(None), Chapter.status == "published"),
                    or_(
                        Question.lesson_id.is_(None),
                        and_(
                            ContentItem.kind == "lesson",
                            ContentItem.status == "published",
                        ),
                    ),
                )
            )
        questions = list((await self._session.scalars(statement)).all())
        bundles = await self._hydrate_current(questions)
        by_id = {bundle.question.id: bundle for bundle in bundles}
        return [by_id[question_id] for question_id in question_ids if question_id in by_id]

    async def get_revisions_by_ids(
        self, revision_ids: Sequence[UUID]
    ) -> dict[UUID, QuestionBundle]:
        if not revision_ids:
            return {}
        rows = list(
            (
                await self._session.execute(
                    select(Question, QuestionRevision)
                    .join(QuestionRevision, QuestionRevision.question_id == Question.id)
                    .where(QuestionRevision.id.in_(revision_ids))
                )
            ).all()
        )
        revisions = [revision for _, revision in rows]
        hydrated = await self._hydrate_parts(revisions)
        return {
            revision.id: QuestionBundle(
                question=question,
                revision=revision,
                translations=hydrated[revision.id][0],
                options=hydrated[revision.id][1],
            )
            for question, revision in rows
        }

    async def get_revision(
        self,
        *,
        question_id: UUID,
        revision_id: UUID,
        published_only: bool,
    ) -> QuestionBundle | None:
        question_statement = select(Question).where(Question.id == question_id)
        if published_only:
            question_statement = (
                question_statement.join(Subject, Question.subject_id == Subject.id)
                .outerjoin(Chapter, Question.chapter_id == Chapter.id)
                .outerjoin(ContentItem, Question.lesson_id == ContentItem.id)
                .where(
                    Question.status == "published",
                    Subject.status == "published",
                    or_(Question.chapter_id.is_(None), Chapter.status == "published"),
                    or_(
                        Question.lesson_id.is_(None),
                        and_(
                            ContentItem.kind == "lesson",
                            ContentItem.status == "published",
                        ),
                    ),
                )
            )
        question = (await self._session.scalars(question_statement)).one_or_none()
        if question is None:
            return None
        statement = select(QuestionRevision).where(
            QuestionRevision.id == revision_id,
            QuestionRevision.question_id == question_id,
        )
        if published_only:
            statement = statement.where(QuestionRevision.published_at.is_not(None))
        revision = (await self._session.scalars(statement)).one_or_none()
        if revision is None:
            return None
        return await self._hydrate_one(question, revision)

    async def create_question(
        self, request: QuestionCreate, *, created_by_user_id: UUID
    ) -> QuestionBundle:
        question = Question(
            id=uuid4(),
            subject_id=request.subject_id,
            chapter_id=request.chapter_id,
            lesson_id=request.lesson_id,
            status=request.status,
            current_revision_id=None,
            created_by_user_id=created_by_user_id,
        )
        self._session.add(question)
        await self._session.flush()
        revision = await self._append_revision(
            question,
            request,
            created_by_user_id=created_by_user_id,
            version=1,
        )
        question.current_revision_id = revision.id
        await self._session.flush()
        return await self._hydrate_one(question, revision)

    async def update_question(
        self,
        question_id: UUID,
        request: QuestionCreate,
        *,
        updated_by_user_id: UUID,
    ) -> QuestionBundle | None:
        question = (
            await self._session.scalars(
                select(Question).where(Question.id == question_id).with_for_update()
            )
        ).one_or_none()
        if question is None:
            return None
        latest_version = await self._session.scalar(
            select(func.max(QuestionRevision.version)).where(
                QuestionRevision.question_id == question.id
            )
        )
        question.subject_id = request.subject_id
        question.chapter_id = request.chapter_id
        question.lesson_id = request.lesson_id
        question.status = request.status
        question.updated_at = datetime.now(UTC)
        revision = await self._append_revision(
            question,
            request,
            created_by_user_id=updated_by_user_id,
            version=int(latest_version or 0) + 1,
        )
        question.current_revision_id = revision.id
        await self._session.flush()
        return await self._hydrate_one(question, revision)

    async def delete_question(self, question_id: UUID) -> bool | None:
        question = (
            await self._session.scalars(
                select(Question).where(Question.id == question_id).with_for_update()
            )
        ).one_or_none()
        if question is None:
            return None
        has_attempts = bool(
            await self._session.scalar(
                select(exists().where(PracticeQuestionAttempt.question_id == question_id))
            )
        )
        is_used_by_quiz = bool(
            await self._session.scalar(
                select(exists().where(QuizRevisionQuestion.question_id == question_id))
            )
        )
        if has_attempts or is_used_by_quiz:
            question.status = "archived"
            question.updated_at = datetime.now(UTC)
            await self._session.flush()
            return False
        await self._session.delete(question)
        await self._session.flush()
        return True

    async def add_attempt(
        self,
        *,
        question_id: UUID,
        revision_id: UUID,
        user_id: UUID,
        submitted_answer: object,
        is_correct: bool,
        awarded_marks: int,
    ) -> PracticeQuestionAttempt:
        attempt = PracticeQuestionAttempt(
            id=uuid4(),
            question_id=question_id,
            revision_id=revision_id,
            user_id=user_id,
            submitted_answer=submitted_answer,
            is_correct=is_correct,
            awarded_marks=awarded_marks,
        )
        self._session.add(attempt)
        await self._session.flush()
        return attempt

    async def _append_revision(
        self,
        question: Question,
        request: QuestionCreate,
        *,
        created_by_user_id: UUID,
        version: int,
    ) -> QuestionRevision:
        revision = QuestionRevision(
            id=uuid4(),
            question_id=question.id,
            version=version,
            difficulty=request.difficulty,
            question_type=request.question_type,
            correct_answer=request.correct_answer,
            unit=request.unit,
            partial_credit_keywords=request.partial_credit_keywords,
            marks=request.marks,
            created_by_user_id=created_by_user_id,
            published_at=datetime.now(UTC) if request.status == "published" else None,
        )
        self._session.add(revision)
        await self._session.flush()
        self._session.add_all(
            [
                QuestionRevisionTranslation(
                    id=uuid4(),
                    revision_id=revision.id,
                    locale=item.locale,
                    question_text=item.question_text,
                    explanation=item.explanation,
                )
                for item in request.translations
            ]
        )
        for position, item in enumerate(request.options):
            option = QuestionOption(
                id=uuid4(),
                revision_id=revision.id,
                option_key=item.key,
                position=position,
            )
            self._session.add(option)
            self._session.add_all(
                [
                    QuestionOptionTranslation(
                        id=uuid4(),
                        option_id=option.id,
                        locale=translation.locale,
                        text=translation.text,
                    )
                    for translation in item.translations
                ]
            )
        await self._session.flush()
        return revision

    async def _hydrate_current(self, questions: list[Question]) -> list[QuestionBundle]:
        revision_ids = [
            question.current_revision_id
            for question in questions
            if question.current_revision_id is not None
        ]
        if not revision_ids:
            return []
        revisions = list(
            (
                await self._session.scalars(
                    select(QuestionRevision).where(QuestionRevision.id.in_(revision_ids))
                )
            ).all()
        )
        revisions_by_id = {revision.id: revision for revision in revisions}
        hydrated = await self._hydrate_parts(revisions)
        return [
            QuestionBundle(
                question=question,
                revision=revisions_by_id[question.current_revision_id],
                translations=hydrated[question.current_revision_id][0],
                options=hydrated[question.current_revision_id][1],
            )
            for question in questions
            if question.current_revision_id in revisions_by_id
        ]

    async def _hydrate_one(self, question: Question, revision: QuestionRevision) -> QuestionBundle:
        hydrated = await self._hydrate_parts([revision])
        translations, options = hydrated[revision.id]
        return QuestionBundle(
            question=question,
            revision=revision,
            translations=translations,
            options=options,
        )

    async def _hydrate_parts(
        self, revisions: list[QuestionRevision]
    ) -> dict[
        UUID,
        tuple[list[QuestionRevisionTranslation], list[QuestionOptionBundle]],
    ]:
        revision_ids = [revision.id for revision in revisions]
        translation_rows = list(
            (
                await self._session.scalars(
                    select(QuestionRevisionTranslation)
                    .where(QuestionRevisionTranslation.revision_id.in_(revision_ids))
                    .order_by(QuestionRevisionTranslation.locale)
                )
            ).all()
        )
        option_rows = list(
            (
                await self._session.scalars(
                    select(QuestionOption)
                    .where(QuestionOption.revision_id.in_(revision_ids))
                    .order_by(QuestionOption.revision_id, QuestionOption.position)
                )
            ).all()
        )
        option_ids = [option.id for option in option_rows]
        option_translation_rows = (
            list(
                (
                    await self._session.scalars(
                        select(QuestionOptionTranslation)
                        .where(QuestionOptionTranslation.option_id.in_(option_ids))
                        .order_by(QuestionOptionTranslation.locale)
                    )
                ).all()
            )
            if option_ids
            else []
        )
        translations_by_revision: dict[UUID, list[QuestionRevisionTranslation]] = defaultdict(list)
        for revision_translation in translation_rows:
            translations_by_revision[revision_translation.revision_id].append(revision_translation)
        option_translations: dict[UUID, list[QuestionOptionTranslation]] = defaultdict(list)
        for option_translation in option_translation_rows:
            option_translations[option_translation.option_id].append(option_translation)
        options_by_revision: dict[UUID, list[QuestionOptionBundle]] = defaultdict(list)
        for option in option_rows:
            options_by_revision[option.revision_id].append(
                QuestionOptionBundle(
                    option=option,
                    translations=option_translations[option.id],
                )
            )
        return {
            revision.id: (
                translations_by_revision[revision.id],
                options_by_revision[revision.id],
            )
            for revision in revisions
        }
