from __future__ import annotations

from collections.abc import Sequence
from dataclasses import dataclass
from datetime import UTC, datetime
from uuid import UUID, uuid4

from sqlalchemy import exists, func, or_, select, text
from sqlalchemy.ext.asyncio import AsyncSession

from app.modules.assessments.models import (
    Quiz,
    QuizAttempt,
    QuizAttemptAnswer,
    QuizAttemptQuestion,
    QuizRevision,
    QuizRevisionQuestion,
    QuizRevisionTranslation,
)
from app.modules.assessments.quiz_schemas import QuizCreate
from app.modules.assessments.repository import QuestionBundle, QuestionRepository
from app.modules.catalog.models import Chapter, GradeLevel, Subject


@dataclass(frozen=True, slots=True)
class QuizQuestionBundle:
    item: QuizRevisionQuestion
    question: QuestionBundle


@dataclass(frozen=True, slots=True)
class QuizBundle:
    quiz: Quiz
    revision: QuizRevision
    translations: list[QuizRevisionTranslation]
    questions: list[QuizQuestionBundle]


@dataclass(frozen=True, slots=True)
class QuizAttemptQuestionBundle:
    item: QuizAttemptQuestion
    question: QuestionBundle
    answer: QuizAttemptAnswer | None


@dataclass(frozen=True, slots=True)
class QuizAttemptBundle:
    attempt: QuizAttempt
    quiz: Quiz
    revision: QuizRevision
    translations: list[QuizRevisionTranslation]
    questions: list[QuizAttemptQuestionBundle]


class QuizRepository:
    def __init__(self, session: AsyncSession) -> None:
        self._session = session
        self._questions = QuestionRepository(session)

    async def list_quizzes(
        self,
        *,
        cursor: UUID | None,
        limit: int,
        published_only: bool,
        subject_id: UUID | None = None,
        chapter_id: UUID | None = None,
        assessment_kind: str | None = None,
        term: str | None = None,
        academic_year: str | None = None,
        grade_level_id: UUID | None = None,
        education_track: str | None = None,
        stream: str | None = None,
        status: str | None = None,
        query: str | None = None,
        user_id: UUID | None = None,
        completed: bool | None = None,
    ) -> list[QuizBundle]:
        statement = (
            select(Quiz)
            .join(QuizRevision, Quiz.current_revision_id == QuizRevision.id)
            .order_by(Quiz.id)
            .limit(limit)
        )
        if published_only:
            statement = (
                statement.join(Subject, Quiz.subject_id == Subject.id)
                .outerjoin(Chapter, Quiz.chapter_id == Chapter.id)
                .where(
                    Quiz.status == "published",
                    QuizRevision.published_at.is_not(None),
                    Subject.status == "published",
                    or_(Quiz.chapter_id.is_(None), Chapter.status == "published"),
                )
            )
        elif status is not None:
            statement = statement.where(Quiz.status == status)
        if cursor is not None:
            statement = statement.where(Quiz.id > cursor)
        if subject_id is not None:
            statement = statement.where(Quiz.subject_id == subject_id)
        if chapter_id is not None:
            statement = statement.where(Quiz.chapter_id == chapter_id)
        if assessment_kind is not None:
            statement = statement.where(Quiz.assessment_kind == assessment_kind)
        if term is not None:
            statement = statement.where(Quiz.term == term)
        if academic_year is not None:
            statement = statement.where(Quiz.academic_year == academic_year)
        if grade_level_id is not None:
            statement = statement.where(Quiz.grade_level_id == grade_level_id)
        if education_track is not None:
            statement = statement.where(Quiz.education_track == education_track)
        if stream is not None:
            statement = statement.where(Quiz.stream == stream)
        if completed is not None and user_id is not None:
            submitted = exists(
                select(QuizAttempt.id).where(
                    QuizAttempt.quiz_id == Quiz.id,
                    QuizAttempt.user_id == user_id,
                    QuizAttempt.status == "submitted",
                )
            )
            statement = statement.where(submitted if completed else ~submitted)
        if query:
            escaped = query.replace("\\", "\\\\").replace("%", "\\%").replace("_", "\\_")
            statement = statement.where(
                exists(
                    select(QuizRevisionTranslation.id).where(
                        QuizRevisionTranslation.revision_id == QuizRevision.id,
                        QuizRevisionTranslation.title.ilike(f"%{escaped}%", escape="\\"),
                    )
                )
            )
        quizzes = list((await self._session.scalars(statement)).all())
        return await self._hydrate_current(quizzes)

    async def latest_submitted_for_quizzes(
        self, user_id: UUID, quiz_ids: list[UUID]
    ) -> dict[UUID, QuizAttempt]:
        if not quiz_ids:
            return {}
        attempts = (
            await self._session.scalars(
                select(QuizAttempt)
                .where(
                    QuizAttempt.user_id == user_id,
                    QuizAttempt.quiz_id.in_(quiz_ids),
                    QuizAttempt.status == "submitted",
                )
                .order_by(
                    QuizAttempt.quiz_id,
                    QuizAttempt.submitted_at.desc(),
                    QuizAttempt.id.desc(),
                )
                .distinct(QuizAttempt.quiz_id)
            )
        ).all()
        return {attempt.quiz_id: attempt for attempt in attempts}

    async def submitted_attempt_counts(
        self, user_id: UUID, quiz_ids: list[UUID]
    ) -> dict[UUID, int]:
        if not quiz_ids:
            return {}
        rows = (
            await self._session.execute(
                select(QuizAttempt.quiz_id, func.count(QuizAttempt.id))
                .where(
                    QuizAttempt.user_id == user_id,
                    QuizAttempt.quiz_id.in_(quiz_ids),
                    QuizAttempt.status == "submitted",
                )
                .group_by(QuizAttempt.quiz_id)
            )
        ).all()
        return {quiz_id: int(count) for quiz_id, count in rows}

    async def submitted_attempt_count(self, user_id: UUID, quiz_id: UUID) -> int:
        count = await self._session.scalar(
            select(func.count(QuizAttempt.id)).where(
                QuizAttempt.user_id == user_id,
                QuizAttempt.quiz_id == quiz_id,
                QuizAttempt.status == "submitted",
            )
        )
        return int(count or 0)

    async def grade_level_exists(self, grade_level_id: UUID) -> bool:
        found = await self._session.scalar(
            select(GradeLevel.id).where(GradeLevel.id == grade_level_id)
        )
        return found is not None

    async def get_current(self, quiz_id: UUID, *, published_only: bool) -> QuizBundle | None:
        statement = select(Quiz).where(
            Quiz.id == quiz_id,
            Quiz.current_revision_id.is_not(None),
        )
        if published_only:
            statement = (
                statement.join(QuizRevision, Quiz.current_revision_id == QuizRevision.id)
                .join(Subject, Quiz.subject_id == Subject.id)
                .outerjoin(Chapter, Quiz.chapter_id == Chapter.id)
                .where(
                    Quiz.status == "published",
                    QuizRevision.published_at.is_not(None),
                    Subject.status == "published",
                    or_(Quiz.chapter_id.is_(None), Chapter.status == "published"),
                )
            )
        quiz = (await self._session.scalars(statement)).one_or_none()
        if quiz is None:
            return None
        bundles = await self._hydrate_current([quiz])
        return bundles[0] if bundles else None

    async def lock_quiz(self, quiz_id: UUID) -> Quiz | None:
        return (
            await self._session.scalars(select(Quiz).where(Quiz.id == quiz_id).with_for_update())
        ).one_or_none()

    async def create_quiz(
        self,
        request: QuizCreate,
        *,
        questions: Sequence[QuestionBundle],
        created_by_user_id: UUID,
    ) -> QuizBundle:
        quiz = Quiz(
            id=uuid4(),
            subject_id=request.subject_id,
            chapter_id=request.chapter_id,
            assessment_kind=request.assessment_kind,
            term=request.term,
            academic_year=request.academic_year,
            grade_level_id=request.grade_level_id,
            education_track=request.education_track,
            stream=request.stream,
            status=request.status,
            current_revision_id=None,
            created_by_user_id=created_by_user_id,
        )
        self._session.add(quiz)
        await self._session.flush()
        revision = await self._append_revision(
            quiz,
            request,
            questions=questions,
            created_by_user_id=created_by_user_id,
            version=1,
        )
        quiz.current_revision_id = revision.id
        await self._session.flush()
        return await self._hydrate_one(quiz, revision)

    async def update_quiz(
        self,
        quiz_id: UUID,
        request: QuizCreate,
        *,
        questions: Sequence[QuestionBundle],
        updated_by_user_id: UUID,
    ) -> QuizBundle | None:
        quiz = await self.lock_quiz(quiz_id)
        if quiz is None:
            return None
        latest_version = await self._session.scalar(
            select(func.max(QuizRevision.version)).where(QuizRevision.quiz_id == quiz.id)
        )
        quiz.subject_id = request.subject_id
        quiz.chapter_id = request.chapter_id
        quiz.assessment_kind = request.assessment_kind
        quiz.term = request.term
        quiz.academic_year = request.academic_year
        quiz.grade_level_id = request.grade_level_id
        quiz.education_track = request.education_track
        quiz.stream = request.stream
        quiz.status = request.status
        quiz.updated_at = datetime.now(UTC)
        revision = await self._append_revision(
            quiz,
            request,
            questions=questions,
            created_by_user_id=updated_by_user_id,
            version=int(latest_version or 0) + 1,
        )
        quiz.current_revision_id = revision.id
        await self._session.flush()
        return await self._hydrate_one(quiz, revision)

    async def set_status(self, quiz_id: UUID, status: str) -> QuizBundle | None:
        quiz = await self.lock_quiz(quiz_id)
        if quiz is None:
            return None
        quiz.status = status
        quiz.updated_at = datetime.now(UTC)
        await self._session.flush()
        bundles = await self._hydrate_current([quiz])
        return bundles[0] if bundles else None

    async def delete_quiz(self, quiz_id: UUID) -> bool | None:
        quiz = await self.lock_quiz(quiz_id)
        if quiz is None:
            return None
        has_attempts = bool(
            await self._session.scalar(select(exists().where(QuizAttempt.quiz_id == quiz_id)))
        )
        if has_attempts:
            quiz.status = "archived"
            quiz.updated_at = datetime.now(UTC)
            await self._session.flush()
            return False
        await self._session.delete(quiz)
        await self._session.flush()
        return True

    async def get_active_attempt(
        self, *, quiz_id: UUID, user_id: UUID, for_update: bool
    ) -> QuizAttemptBundle | None:
        statement = select(QuizAttempt).where(
            QuizAttempt.quiz_id == quiz_id,
            QuizAttempt.user_id == user_id,
            QuizAttempt.status == "active",
        )
        if for_update:
            statement = statement.with_for_update()
        attempt = (await self._session.scalars(statement)).one_or_none()
        return await self._hydrate_attempt(attempt) if attempt is not None else None

    async def lock_user_exam(self, user_id: UUID) -> None:
        await self._session.execute(
            text("SELECT pg_advisory_xact_lock(hashtextextended(:user_id, 0))"),
            {"user_id": str(user_id)},
        )

    async def active_attempts_for_user(self, user_id: UUID) -> list[QuizAttemptBundle]:
        attempts = list(
            (
                await self._session.scalars(
                    select(QuizAttempt)
                    .where(
                        QuizAttempt.user_id == user_id,
                        QuizAttempt.status == "active",
                    )
                    .order_by(QuizAttempt.started_at)
                    .with_for_update()
                )
            ).all()
        )
        return [await self._hydrate_attempt(attempt) for attempt in attempts]

    async def get_attempt(
        self, attempt_id: UUID, *, user_id: UUID, for_update: bool
    ) -> QuizAttemptBundle | None:
        statement = select(QuizAttempt).where(
            QuizAttempt.id == attempt_id,
            QuizAttempt.user_id == user_id,
        )
        if for_update:
            statement = statement.with_for_update()
        attempt = (await self._session.scalars(statement)).one_or_none()
        return await self._hydrate_attempt(attempt) if attempt is not None else None

    async def create_attempt(
        self,
        *,
        quiz: QuizBundle,
        selected_questions: Sequence[QuizQuestionBundle],
        option_orders: Sequence[list[str]],
        user_id: UUID,
        session_family_id: UUID,
        started_at: datetime,
        deadline_at: datetime,
    ) -> QuizAttemptBundle:
        attempt = QuizAttempt(
            id=uuid4(),
            quiz_id=quiz.quiz.id,
            quiz_revision_id=quiz.revision.id,
            user_id=user_id,
            session_family_id=session_family_id,
            status="active",
            started_at=started_at,
            deadline_at=deadline_at,
        )
        self._session.add(attempt)
        await self._session.flush()
        self._session.add_all(
            [
                QuizAttemptQuestion(
                    id=uuid4(),
                    attempt_id=attempt.id,
                    quiz_revision_question_id=item.item.id,
                    question_id=item.item.question_id,
                    question_revision_id=item.item.question_revision_id,
                    position=position,
                    option_order=option_orders[position],
                )
                for position, item in enumerate(selected_questions)
            ]
        )
        await self._session.flush()
        return await self._hydrate_attempt(attempt)

    async def save_answer(
        self,
        *,
        attempt_question_id: UUID,
        answer: object,
        saved_at: datetime,
    ) -> QuizAttemptAnswer:
        existing = (
            await self._session.scalars(
                select(QuizAttemptAnswer).where(
                    QuizAttemptAnswer.attempt_question_id == attempt_question_id
                )
            )
        ).one_or_none()
        if existing is None:
            existing = QuizAttemptAnswer(
                id=uuid4(),
                attempt_question_id=attempt_question_id,
                submitted_answer=answer,
                saved_at=saved_at,
            )
            self._session.add(existing)
        else:
            existing.submitted_answer = answer
            existing.saved_at = saved_at
            existing.is_correct = None
            existing.awarded_marks = None
        await self._session.flush()
        return existing

    async def clear_answer(self, *, attempt_question_id: UUID) -> None:
        answer = (
            await self._session.scalars(
                select(QuizAttemptAnswer).where(
                    QuizAttemptAnswer.attempt_question_id == attempt_question_id
                )
            )
        ).one_or_none()
        if answer is not None:
            await self._session.delete(answer)
            await self._session.flush()

    async def _append_revision(
        self,
        quiz: Quiz,
        request: QuizCreate,
        *,
        questions: Sequence[QuestionBundle],
        created_by_user_id: UUID,
        version: int,
    ) -> QuizRevision:
        revision = QuizRevision(
            id=uuid4(),
            quiz_id=quiz.id,
            version=version,
            time_limit_minutes=request.time_limit_minutes,
            number_of_questions=request.number_of_questions,
            randomize_questions=request.randomize_questions,
            randomize_options=request.randomize_options,
            passing_score_percentage=request.passing_score_percentage,
            starts_at=request.starts_at,
            ends_at=request.ends_at,
            max_attempts=request.max_attempts,
            review_policy=request.review_policy,
            created_by_user_id=created_by_user_id,
            published_at=datetime.now(UTC) if request.status == "published" else None,
        )
        self._session.add(revision)
        await self._session.flush()
        self._session.add_all(
            [
                QuizRevisionTranslation(
                    id=uuid4(),
                    revision_id=revision.id,
                    locale=item.locale,
                    title=item.title,
                    description=item.description,
                )
                for item in request.translations
            ]
        )
        self._session.add_all(
            [
                QuizRevisionQuestion(
                    id=uuid4(),
                    quiz_revision_id=revision.id,
                    question_id=bundle.question.id,
                    question_revision_id=bundle.revision.id,
                    position=position,
                )
                for position, bundle in enumerate(questions)
            ]
        )
        await self._session.flush()
        return revision

    async def _hydrate_current(self, quizzes: list[Quiz]) -> list[QuizBundle]:
        revision_ids = [
            quiz.current_revision_id for quiz in quizzes if quiz.current_revision_id is not None
        ]
        if not revision_ids:
            return []
        revisions = list(
            (
                await self._session.scalars(
                    select(QuizRevision).where(QuizRevision.id.in_(revision_ids))
                )
            ).all()
        )
        by_id = {revision.id: revision for revision in revisions}
        hydrated = await self._hydrate_revisions(revisions)
        return [
            QuizBundle(
                quiz=quiz,
                revision=by_id[quiz.current_revision_id],
                translations=hydrated[quiz.current_revision_id][0],
                questions=hydrated[quiz.current_revision_id][1],
            )
            for quiz in quizzes
            if quiz.current_revision_id in by_id
        ]

    async def _hydrate_one(self, quiz: Quiz, revision: QuizRevision) -> QuizBundle:
        hydrated = await self._hydrate_revisions([revision])
        translations, questions = hydrated[revision.id]
        return QuizBundle(
            quiz=quiz,
            revision=revision,
            translations=translations,
            questions=questions,
        )

    async def _hydrate_revisions(
        self, revisions: Sequence[QuizRevision]
    ) -> dict[UUID, tuple[list[QuizRevisionTranslation], list[QuizQuestionBundle]]]:
        revision_ids = [revision.id for revision in revisions]
        translations = list(
            (
                await self._session.scalars(
                    select(QuizRevisionTranslation)
                    .where(QuizRevisionTranslation.revision_id.in_(revision_ids))
                    .order_by(QuizRevisionTranslation.locale)
                )
            ).all()
        )
        question_rows = list(
            (
                await self._session.scalars(
                    select(QuizRevisionQuestion)
                    .where(QuizRevisionQuestion.quiz_revision_id.in_(revision_ids))
                    .order_by(QuizRevisionQuestion.quiz_revision_id, QuizRevisionQuestion.position)
                )
            ).all()
        )
        question_bundles = await self._questions.get_revisions_by_ids(
            [item.question_revision_id for item in question_rows]
        )
        translations_by_revision: dict[UUID, list[QuizRevisionTranslation]] = {
            revision_id: [] for revision_id in revision_ids
        }
        for translation in translations:
            translations_by_revision[translation.revision_id].append(translation)
        questions_by_revision: dict[UUID, list[QuizQuestionBundle]] = {
            revision_id: [] for revision_id in revision_ids
        }
        for question_row in question_rows:
            bundle = question_bundles.get(question_row.question_revision_id)
            if bundle is not None:
                questions_by_revision[question_row.quiz_revision_id].append(
                    QuizQuestionBundle(item=question_row, question=bundle)
                )
        return {
            revision_id: (
                translations_by_revision[revision_id],
                questions_by_revision[revision_id],
            )
            for revision_id in revision_ids
        }

    async def _hydrate_attempt(self, attempt: QuizAttempt) -> QuizAttemptBundle:
        quiz = (await self._session.scalars(select(Quiz).where(Quiz.id == attempt.quiz_id))).one()
        revision = (
            await self._session.scalars(
                select(QuizRevision).where(QuizRevision.id == attempt.quiz_revision_id)
            )
        ).one()
        translations = list(
            (
                await self._session.scalars(
                    select(QuizRevisionTranslation)
                    .where(QuizRevisionTranslation.revision_id == revision.id)
                    .order_by(QuizRevisionTranslation.locale)
                )
            ).all()
        )
        attempt_questions = list(
            (
                await self._session.scalars(
                    select(QuizAttemptQuestion)
                    .where(QuizAttemptQuestion.attempt_id == attempt.id)
                    .order_by(QuizAttemptQuestion.position)
                )
            ).all()
        )
        answers = list(
            (
                await self._session.scalars(
                    select(QuizAttemptAnswer)
                    .join(
                        QuizAttemptQuestion,
                        QuizAttemptAnswer.attempt_question_id == QuizAttemptQuestion.id,
                    )
                    .where(QuizAttemptQuestion.attempt_id == attempt.id)
                )
            ).all()
        )
        answers_by_question = {answer.attempt_question_id: answer for answer in answers}
        question_bundles = await self._questions.get_revisions_by_ids(
            [item.question_revision_id for item in attempt_questions]
        )
        return QuizAttemptBundle(
            attempt=attempt,
            quiz=quiz,
            revision=revision,
            translations=translations,
            questions=[
                QuizAttemptQuestionBundle(
                    item=item,
                    question=question_bundles[item.question_revision_id],
                    answer=answers_by_question.get(item.id),
                )
                for item in attempt_questions
            ],
        )
