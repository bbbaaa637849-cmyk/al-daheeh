from __future__ import annotations

from collections import defaultdict
from collections.abc import Sequence
from dataclasses import dataclass
from datetime import UTC, datetime
from decimal import Decimal
from uuid import UUID, uuid4

from sqlalchemy import and_, delete, exists, func, or_, select
from sqlalchemy.dialects.postgresql import insert
from sqlalchemy.ext.asyncio import AsyncSession

from app.modules.assessments.models import (
    AssessmentMedia,
    PracticeQuestionAttempt,
    Question,
    QuestionGroup,
    QuestionGroupTranslation,
    QuestionOption,
    QuestionOptionTranslation,
    QuestionRevision,
    QuestionRevisionTranslation,
    QuizAttempt,
    QuizAttemptQuestion,
    QuizRevisionQuestion,
    SavedQuestion,
)
from app.modules.assessments.schemas import QuestionCreate, QuestionGroupCreate
from app.modules.catalog.models import Chapter, ContentItem, GradeSubject, Subject


@dataclass(frozen=True, slots=True)
class QuestionGroupBundle:
    group: QuestionGroup
    translations: list[QuestionGroupTranslation]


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
    group: QuestionGroupBundle | None = None


class QuestionRepository:
    def __init__(self, session: AsyncSession) -> None:
        self._session = session

    async def create_media(
        self,
        *,
        storage_key: str,
        original_filename: str,
        mime_type: str,
        size_bytes: int,
        sha256: str,
        width: int,
        height: int,
        created_by_user_id: UUID,
    ) -> AssessmentMedia:
        media = AssessmentMedia(
            id=uuid4(),
            storage_key=storage_key,
            original_filename=original_filename,
            mime_type=mime_type,
            size_bytes=size_bytes,
            sha256=sha256,
            width=width,
            height=height,
            created_by_user_id=created_by_user_id,
        )
        self._session.add(media)
        await self._session.flush()
        return media

    async def get_media(self, media_id: UUID) -> AssessmentMedia | None:
        return (
            await self._session.scalars(
                select(AssessmentMedia).where(AssessmentMedia.id == media_id)
            )
        ).one_or_none()

    async def media_reference_count(self, storage_key: str) -> int:
        count = await self._session.scalar(
            select(func.count(AssessmentMedia.id)).where(
                AssessmentMedia.storage_key == storage_key
            )
        )
        return int(count or 0)

    async def media_is_student_accessible(self, media_id: UUID, *, user_id: UUID) -> bool:
        published_question_ref = await self._session.scalar(
            select(
                exists(
                    select(QuestionRevision.id)
                    .join(Question, QuestionRevision.question_id == Question.id)
                    .join(Subject, Question.subject_id == Subject.id)
                    .where(
                        QuestionRevision.image_media_id == media_id,
                        Question.status == "published",
                        QuestionRevision.published_at.is_not(None),
                        Subject.status == "published",
                    )
                )
            )
        )
        if published_question_ref:
            return True

        published_group_ref = await self._session.scalar(
            select(
                exists(
                    select(QuestionGroup.id)
                    .join(Subject, QuestionGroup.subject_id == Subject.id)
                    .where(
                        QuestionGroup.image_media_id == media_id,
                        QuestionGroup.status == "published",
                        Subject.status == "published",
                    )
                )
            )
        )
        if published_group_ref:
            return True

        attempt_ref = await self._session.scalar(
            select(
                exists(
                    select(QuizAttemptQuestion.id)
                    .join(QuizAttempt, QuizAttemptQuestion.attempt_id == QuizAttempt.id)
                    .join(
                        QuestionRevision,
                        QuizAttemptQuestion.question_revision_id == QuestionRevision.id,
                    )
                    .join(Question, QuizAttemptQuestion.question_id == Question.id)
                    .outerjoin(QuestionGroup, Question.group_id == QuestionGroup.id)
                    .where(
                        QuizAttempt.user_id == user_id,
                        or_(
                            QuestionRevision.image_media_id == media_id,
                            QuestionGroup.image_media_id == media_id,
                        ),
                    )
                )
            )
        )
        return bool(attempt_ref)

    async def list_groups(
        self,
        *,
        cursor: UUID | None,
        limit: int,
        published_only: bool,
        subject_id: UUID | None = None,
        chapter_id: UUID | None = None,
        lesson_id: UUID | None = None,
        status: str | None = None,
        query: str | None = None,
    ) -> list[QuestionGroupBundle]:
        statement = select(QuestionGroup).order_by(QuestionGroup.id).limit(limit)
        if published_only:
            statement = statement.join(Subject, QuestionGroup.subject_id == Subject.id).where(
                QuestionGroup.status == "published",
                Subject.status == "published",
            )
        elif status is not None:
            statement = statement.where(QuestionGroup.status == status)
        if cursor is not None:
            statement = statement.where(QuestionGroup.id > cursor)
        if subject_id is not None:
            statement = statement.where(QuestionGroup.subject_id == subject_id)
        if chapter_id is not None:
            statement = statement.where(QuestionGroup.chapter_id == chapter_id)
        if lesson_id is not None:
            statement = statement.where(QuestionGroup.lesson_id == lesson_id)
        if query:
            escaped = query.replace("\\", "\\\\").replace("%", "\\%").replace("_", "\\_")
            statement = statement.where(
                exists(
                    select(QuestionGroupTranslation.id).where(
                        QuestionGroupTranslation.group_id == QuestionGroup.id,
                        or_(
                            QuestionGroupTranslation.title.ilike(
                                f"%{escaped}%", escape="\\"
                            ),
                            QuestionGroupTranslation.passage_text.ilike(
                                f"%{escaped}%", escape="\\"
                            ),
                        ),
                    )
                )
            )
        groups = list((await self._session.scalars(statement)).all())
        return await self._hydrate_groups(groups)

    async def get_group(
        self, group_id: UUID, *, published_only: bool = False
    ) -> QuestionGroupBundle | None:
        statement = select(QuestionGroup).where(QuestionGroup.id == group_id)
        if published_only:
            statement = statement.where(QuestionGroup.status == "published")
        group = (await self._session.scalars(statement)).one_or_none()
        if group is None:
            return None
        hydrated = await self._hydrate_groups([group])
        return hydrated[0] if hydrated else None

    async def create_group(
        self, request: QuestionGroupCreate, *, created_by_user_id: UUID
    ) -> QuestionGroupBundle:
        group = QuestionGroup(
            id=uuid4(),
            subject_id=request.subject_id,
            chapter_id=request.chapter_id,
            lesson_id=request.lesson_id,
            status=request.status,
            image_media_id=request.image_media_id,
            created_by_user_id=created_by_user_id,
        )
        self._session.add(group)
        await self._session.flush()
        translations = [
            QuestionGroupTranslation(
                id=uuid4(),
                group_id=group.id,
                locale=item.locale,
                title=item.title,
                passage_text=item.passage_text,
            )
            for item in request.translations
        ]
        self._session.add_all(translations)
        await self._session.flush()
        return QuestionGroupBundle(
            group=group,
            translations=sorted(translations, key=lambda item: item.locale),
        )

    async def update_group(
        self, group_id: UUID, request: QuestionGroupCreate
    ) -> QuestionGroupBundle | None:
        group = (
            await self._session.scalars(
                select(QuestionGroup).where(QuestionGroup.id == group_id).with_for_update()
            )
        ).one_or_none()
        if group is None:
            return None
        group.subject_id = request.subject_id
        group.chapter_id = request.chapter_id
        group.lesson_id = request.lesson_id
        group.status = request.status
        group.image_media_id = request.image_media_id
        group.updated_at = datetime.now(UTC)
        await self._session.execute(
            delete(QuestionGroupTranslation).where(QuestionGroupTranslation.group_id == group.id)
        )
        await self._session.flush()
        translations = [
            QuestionGroupTranslation(
                id=uuid4(),
                group_id=group.id,
                locale=item.locale,
                title=item.title,
                passage_text=item.passage_text,
            )
            for item in request.translations
        ]
        self._session.add_all(translations)
        await self._session.flush()
        return QuestionGroupBundle(
            group=group,
            translations=sorted(translations, key=lambda item: item.locale),
        )

    async def delete_group(self, group_id: UUID) -> bool | None:
        group = (
            await self._session.scalars(
                select(QuestionGroup).where(QuestionGroup.id == group_id).with_for_update()
            )
        ).one_or_none()
        if group is None:
            return None
        in_use = bool(
            await self._session.scalar(
                select(exists().where(Question.group_id == group_id))
            )
        )
        if in_use:
            group.status = "archived"
            group.updated_at = datetime.now(UTC)
            await self._session.flush()
            return False
        await self._session.delete(group)
        await self._session.flush()
        return True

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
        grade_level_id: UUID | None = None,
        subject_id: UUID | None = None,
        chapter_id: UUID | None = None,
        lesson_id: UUID | None = None,
        group_id: UUID | None = None,
        difficulty: str | None = None,
        question_type: str | None = None,
        cognitive_level: str | None = None,
        term: str | None = None,
        exam_year: int | None = None,
        source_tag: str | None = None,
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
        if grade_level_id is not None:
            statement = statement.where(
                exists(
                    select(GradeSubject.id).where(
                        GradeSubject.subject_id == Question.subject_id,
                        GradeSubject.grade_level_id == grade_level_id,
                    )
                )
            )
        if subject_id is not None:
            statement = statement.where(Question.subject_id == subject_id)
        if chapter_id is not None:
            statement = statement.where(Question.chapter_id == chapter_id)
        if lesson_id is not None:
            statement = statement.where(Question.lesson_id == lesson_id)
        if group_id is not None:
            statement = statement.where(Question.group_id == group_id)
        if difficulty is not None:
            statement = statement.where(QuestionRevision.difficulty == difficulty)
        if question_type is not None:
            statement = statement.where(QuestionRevision.question_type == question_type)
        if cognitive_level is not None:
            statement = statement.where(QuestionRevision.cognitive_level == cognitive_level)
        if term is not None:
            statement = statement.where(QuestionRevision.term == term)
        if exam_year is not None:
            statement = statement.where(QuestionRevision.exam_year == exam_year)
        if source_tag:
            escaped_source = (
                source_tag.strip().replace("\\", "\\\\").replace("%", "\\%").replace("_", "\\_")
            )
            if escaped_source:
                statement = statement.where(
                    QuestionRevision.source_tag.ilike(f"%{escaped_source}%", escape="\\")
                )
        if query:
            escaped = query.replace("\\", "\\\\").replace("%", "\\%").replace("_", "\\_")
            statement = statement.where(
                or_(
                    exists(
                        select(QuestionRevisionTranslation.id).where(
                            QuestionRevisionTranslation.revision_id == QuestionRevision.id,
                            QuestionRevisionTranslation.question_text.ilike(
                                f"%{escaped}%", escape="\\"
                            ),
                        )
                    ),
                    QuestionRevision.source_tag.ilike(f"%{escaped}%", escape="\\"),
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
        questions = [question for question, _ in rows]
        hydrated = await self._hydrate_parts(revisions)
        groups_by_id = await self._hydrate_groups_for_questions(questions)
        return {
            revision.id: QuestionBundle(
                question=question,
                revision=revision,
                translations=hydrated[revision.id][0],
                options=hydrated[revision.id][1],
                group=(
                    groups_by_id.get(question.group_id)
                    if question.group_id is not None
                    else None
                ),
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
            group_id=request.group_id,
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
        question.group_id = request.group_id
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
        awarded_marks: Decimal,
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
            numeric_tolerance=(
                Decimal(str(request.numeric_tolerance))
                if request.numeric_tolerance is not None
                else None
            ),
            partial_credit_keywords=request.partial_credit_keywords,
            marks=Decimal(str(request.marks)),
            cognitive_level=request.cognitive_level,
            source_tag=request.source_tag,
            exam_year=request.exam_year,
            term=request.term,
            image_media_id=request.image_media_id,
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

    async def _hydrate_groups(
        self, groups: list[QuestionGroup]
    ) -> list[QuestionGroupBundle]:
        if not groups:
            return []
        group_ids = [group.id for group in groups]
        translation_rows = list(
            (
                await self._session.scalars(
                    select(QuestionGroupTranslation)
                    .where(QuestionGroupTranslation.group_id.in_(group_ids))
                    .order_by(QuestionGroupTranslation.locale)
                )
            ).all()
        )
        by_group: dict[UUID, list[QuestionGroupTranslation]] = defaultdict(list)
        for item in translation_rows:
            by_group[item.group_id].append(item)
        return [
            QuestionGroupBundle(group=group, translations=by_group[group.id])
            for group in groups
        ]

    async def _hydrate_groups_for_questions(
        self, questions: list[Question]
    ) -> dict[UUID, QuestionGroupBundle]:
        group_ids = list(
            {question.group_id for question in questions if question.group_id is not None}
        )
        if not group_ids:
            return {}
        groups = list(
            (
                await self._session.scalars(
                    select(QuestionGroup).where(QuestionGroup.id.in_(group_ids))
                )
            ).all()
        )
        hydrated = await self._hydrate_groups(groups)
        return {bundle.group.id: bundle for bundle in hydrated}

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
        groups_by_id = await self._hydrate_groups_for_questions(questions)
        return [
            QuestionBundle(
                question=question,
                revision=revisions_by_id[question.current_revision_id],
                translations=hydrated[question.current_revision_id][0],
                options=hydrated[question.current_revision_id][1],
                group=(
                    groups_by_id.get(question.group_id)
                    if question.group_id is not None
                    else None
                ),
            )
            for question in questions
            if question.current_revision_id in revisions_by_id
        ]

    async def _hydrate_one(self, question: Question, revision: QuestionRevision) -> QuestionBundle:
        hydrated = await self._hydrate_parts([revision])
        translations, options = hydrated[revision.id]
        groups_by_id = await self._hydrate_groups_for_questions([question])
        return QuestionBundle(
            question=question,
            revision=revision,
            translations=translations,
            options=options,
            group=(
                groups_by_id.get(question.group_id)
                if question.group_id is not None
                else None
            ),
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
