from __future__ import annotations

import math
from collections import defaultdict
from collections.abc import Callable
from datetime import UTC, datetime, timedelta
from decimal import Decimal
from random import Random, SystemRandom
from typing import Literal, cast
from uuid import UUID

from sqlalchemy.ext.asyncio import AsyncSession

from app.core.errors import ConflictError, InvalidRequestError, NotFoundError
from app.modules.assessments.grading import (
    QuizScoreItem,
    calculate_quiz_score,
    calculate_time_spent_seconds,
    grade_answer,
    practice_awarded_marks,
    validate_answer,
)
from app.modules.assessments.models import (
    QuestionRevisionTranslation,
    QuizAttempt,
    QuizRevisionTranslation,
)
from app.modules.assessments.quiz_repository import (
    QuizAttemptBundle,
    QuizAttemptQuestionBundle,
    QuizBundle,
    QuizRepository,
)
from app.modules.assessments.quiz_schemas import (
    AssessmentKind,
    QuizAdmin,
    QuizAdminPage,
    QuizAnswerInput,
    QuizAnswerReceipt,
    QuizAttemptActiveView,
    QuizAttemptQuestionView,
    QuizAttemptSubmittedView,
    QuizAttemptView,
    QuizBlueprintRequest,
    QuizBlueprintResponse,
    QuizBlueprintShortfall,
    QuizCreate,
    QuizPage,
    QuizPublicationUpdate,
    QuizQuestionAdmin,
    QuizQuestionSetUpdate,
    QuizResultView,
    QuizReviewItem,
    QuizReviewPolicy,
    QuizTranslationInput,
    QuizTranslationView,
    QuizUpdate,
    QuizView,
    WeakTopicView,
)
from app.modules.assessments.repository import (
    QuestionBundle,
    QuestionOptionBundle,
    QuestionRepository,
)
from app.modules.assessments.schemas import (
    AnswerValue,
    LocaleCode,
    PublicationStatus,
    QuestionDifficulty,
    QuestionOptionView,
    QuestionType,
)
from app.modules.assessments.service import group_student_view, media_content_url
from app.modules.catalog.schemas import AcademicStream, AcademicTerm, EducationTrack
from app.modules.catalog.service import CatalogService
from app.modules.notifications.service import queue_publication_notification
from app.shared.pagination import decode_uuid_cursor, encode_uuid_cursor


class QuizService:
    def __init__(
        self,
        *,
        quizzes: QuizRepository,
        questions: QuestionRepository,
        catalog: CatalogService,
        session: AsyncSession,
        clock: Callable[[], datetime] | None = None,
        randomizer: Random | None = None,
    ) -> None:
        self._quizzes = quizzes
        self._questions = questions
        self._catalog = catalog
        self._session = session
        self._clock = clock or (lambda: datetime.now(UTC))
        self._randomizer = randomizer or SystemRandom()

    async def list_quizzes(
        self,
        *,
        locale: LocaleCode,
        cursor: str | None,
        limit: int,
        subject_id: UUID | None,
        chapter_id: UUID | None,
        assessment_kind: AssessmentKind | None = None,
        term: AcademicTerm | None = None,
        academic_year: str | None = None,
        grade_level_id: UUID | None = None,
        education_track: EducationTrack | None = None,
        stream: AcademicStream | None = None,
        user_id: UUID | None = None,
        status_filter: Literal["all", "available", "completed", "upcoming"] = "all",
        query: str | None = None,
    ) -> QuizPage:
        now = self._now()
        scan_cursor = decode_uuid_cursor(cursor)
        available: list[QuizBundle] = []
        while len(available) <= limit:
            rows = await self._quizzes.list_quizzes(
                cursor=scan_cursor,
                limit=limit + 1,
                published_only=True,
                subject_id=subject_id,
                chapter_id=chapter_id,
                assessment_kind=assessment_kind,
                term=term,
                academic_year=academic_year,
                grade_level_id=grade_level_id,
                education_track=education_track,
                stream=stream,
                query=query,
                user_id=user_id,
                completed=(
                    status_filter == "completed"
                    if status_filter in {"available", "completed"}
                    else None
                ),
            )
            available.extend(
                item
                for item in rows
                if _quiz_available(item)
                and (
                    status_filter == "all"
                    or status_filter == "completed"
                    or (
                        status_filter == "upcoming"
                        and item.revision.starts_at is not None
                        and item.revision.starts_at > now
                    )
                    or (
                        status_filter == "available"
                        and (item.revision.starts_at is None or item.revision.starts_at <= now)
                        and (item.revision.ends_at is None or item.revision.ends_at > now)
                    )
                )
            )
            if len(rows) <= limit:
                break
            scan_cursor = rows[-1].quiz.id
        visible, next_cursor = _page(available, limit)
        quiz_ids = [item.quiz.id for item in visible]
        latest = (
            await self._quizzes.latest_submitted_for_quizzes(user_id, quiz_ids)
            if user_id is not None
            else {}
        )
        attempt_counts = (
            await self._quizzes.submitted_attempt_counts(user_id, quiz_ids)
            if user_id is not None
            else {}
        )
        return QuizPage(
            items=[
                _student_quiz_view(
                    item,
                    locale,
                    latest_submitted=latest.get(item.quiz.id),
                    attempts_used=attempt_counts.get(item.quiz.id, 0),
                )
                for item in visible
            ],
            next_cursor=next_cursor,
        )

    async def get_quiz(
        self, quiz_id: UUID, *, locale: LocaleCode, user_id: UUID | None = None
    ) -> QuizView:
        bundle = await self._quizzes.get_current(quiz_id, published_only=True)
        if bundle is None or not _quiz_available(bundle):
            raise NotFoundError("The quiz was not found or is not published.")
        latest_submitted = None
        attempts_used = 0
        if user_id is not None:
            latest = await self._quizzes.latest_submitted_for_quizzes(user_id, [quiz_id])
            latest_submitted = latest.get(quiz_id)
            attempts_used = await self._quizzes.submitted_attempt_count(user_id, quiz_id)
        return _student_quiz_view(
            bundle,
            locale,
            latest_submitted=latest_submitted,
            attempts_used=attempts_used,
        )

    async def start_attempt(
        self,
        quiz_id: UUID,
        *,
        user_id: UUID,
        session_family_id: UUID,
        locale: LocaleCode,
    ) -> QuizAttemptView:
        await self._quizzes.lock_user_exam(user_id)
        if await self._quizzes.lock_quiz(quiz_id) is None:
            raise NotFoundError("The quiz was not found or is not published.")
        now = self._now()
        active_attempts = await self._quizzes.active_attempts_for_user(user_id)
        for active in active_attempts:
            if now >= active.attempt.deadline_at:
                await self._finalize(active, submitted_at=now)
                continue
            if (
                active.attempt.session_family_id is not None
                and active.attempt.session_family_id != session_family_id
            ):
                raise ConflictError(
                    code="quiz_active_on_another_session",
                    detail=(
                        "A timed quiz is already active on another device. "
                        "Continue there or end that device session first."
                    ),
                )
        existing = next(
            (
                item
                for item in active_attempts
                if item.attempt.quiz_id == quiz_id and item.attempt.status == "active"
            ),
            None,
        )
        if existing is not None:
            return _active_view(existing, locale, now=now)

        quiz = await self._quizzes.get_current(quiz_id, published_only=True)
        if quiz is None or not _quiz_available(quiz):
            raise NotFoundError("The quiz was not found or is not published.")
        if quiz.revision.starts_at is not None and now < quiz.revision.starts_at:
            raise ConflictError(
                code="quiz_not_started",
                detail="This quiz has not reached its scheduled start time.",
            )
        if quiz.revision.ends_at is not None and now >= quiz.revision.ends_at:
            raise ConflictError(
                code="quiz_closed",
                detail="This quiz has passed its closing time and no longer accepts new attempts.",
            )
        if quiz.revision.max_attempts is not None:
            used = await self._quizzes.submitted_attempt_count(user_id, quiz_id)
            if used >= quiz.revision.max_attempts:
                raise ConflictError(
                    code="quiz_max_attempts_reached",
                    detail="You have used all allowed attempts for this quiz.",
                )
        pool = list(quiz.questions)
        count = quiz.revision.number_of_questions
        selected = (
            self._randomizer.sample(pool, count)
            if quiz.revision.randomize_questions
            else pool[:count]
        )
        option_orders: list[list[str]] = []
        for item in selected:
            keys = [option.option.option_key for option in item.question.options]
            if quiz.revision.randomize_options:
                self._randomizer.shuffle(keys)
            option_orders.append(keys)
        deadline_at = now + timedelta(minutes=quiz.revision.time_limit_minutes)
        if quiz.revision.ends_at is not None and quiz.revision.ends_at < deadline_at:
            deadline_at = quiz.revision.ends_at
        attempt = await self._quizzes.create_attempt(
            quiz=quiz,
            selected_questions=selected,
            option_orders=option_orders,
            user_id=user_id,
            session_family_id=session_family_id,
            started_at=now,
            deadline_at=deadline_at,
        )
        await self._session.commit()
        return _active_view(attempt, locale, now=now)

    async def get_attempt(
        self,
        attempt_id: UUID,
        *,
        user_id: UUID,
        session_family_id: UUID,
        locale: LocaleCode,
    ) -> QuizAttemptView:
        bundle = await self._quizzes.get_attempt(
            attempt_id,
            user_id=user_id,
            for_update=True,
        )
        if bundle is None:
            raise NotFoundError("The quiz attempt was not found.")
        _require_attempt_session(bundle, session_family_id)
        now = self._now()
        if bundle.attempt.status == "active" and now >= bundle.attempt.deadline_at:
            await self._finalize(bundle, submitted_at=now)
            await self._session.commit()
        if bundle.attempt.status == "active":
            return _active_view(bundle, locale, now=now)
        return await self._submitted_view(bundle, locale)

    async def save_answer(
        self,
        attempt_id: UUID,
        attempt_question_id: UUID,
        request: QuizAnswerInput,
        *,
        user_id: UUID,
        session_family_id: UUID,
    ) -> QuizAnswerReceipt:
        bundle = await self._required_active_attempt(
            attempt_id,
            user_id=user_id,
            session_family_id=session_family_id,
        )
        now = self._now()
        if now >= bundle.attempt.deadline_at:
            await self._finalize(bundle, submitted_at=now)
            await self._session.commit()
            raise ConflictError(
                code="quiz_attempt_expired",
                detail="The quiz time limit has expired and the attempt was submitted.",
            )
        item = _attempt_question(bundle, attempt_question_id)
        validate_answer(
            item.question.revision.question_type,
            request.answer,
            option_keys={option.option.option_key for option in item.question.options},
        )
        answer = await self._quizzes.save_answer(
            attempt_question_id=item.item.id,
            answer=request.answer,
            saved_at=now,
        )
        await self._session.commit()
        return QuizAnswerReceipt(
            attempt_question_id=answer.attempt_question_id,
            saved_at=answer.saved_at,
        )

    async def clear_answer(
        self,
        attempt_id: UUID,
        attempt_question_id: UUID,
        *,
        user_id: UUID,
        session_family_id: UUID,
    ) -> None:
        bundle = await self._required_active_attempt(
            attempt_id,
            user_id=user_id,
            session_family_id=session_family_id,
        )
        now = self._now()
        if now >= bundle.attempt.deadline_at:
            await self._finalize(bundle, submitted_at=now)
            await self._session.commit()
            raise ConflictError(
                code="quiz_attempt_expired",
                detail="The quiz time limit has expired and the attempt was submitted.",
            )
        item = _attempt_question(bundle, attempt_question_id)
        await self._quizzes.clear_answer(attempt_question_id=item.item.id)
        await self._session.commit()

    async def submit_attempt(
        self,
        attempt_id: UUID,
        *,
        user_id: UUID,
        session_family_id: UUID,
        locale: LocaleCode,
    ) -> QuizAttemptSubmittedView:
        bundle = await self._quizzes.get_attempt(
            attempt_id,
            user_id=user_id,
            for_update=True,
        )
        if bundle is None:
            raise NotFoundError("The quiz attempt was not found.")
        _require_attempt_session(bundle, session_family_id)
        if bundle.attempt.status != "active":
            raise ConflictError(
                code="quiz_attempt_already_submitted",
                detail="This quiz attempt has already been submitted.",
            )
        await self._finalize(bundle, submitted_at=self._now())
        await self._session.commit()
        return await self._submitted_view(bundle, locale)

    async def admin_list_quizzes(
        self,
        *,
        cursor: str | None,
        limit: int,
        subject_id: UUID | None,
        chapter_id: UUID | None,
        assessment_kind: AssessmentKind | None = None,
        term: AcademicTerm | None = None,
        academic_year: str | None = None,
        grade_level_id: UUID | None = None,
        education_track: EducationTrack | None = None,
        stream: AcademicStream | None = None,
        status: PublicationStatus | None,
        query: str | None = None,
    ) -> QuizAdminPage:
        rows = await self._quizzes.list_quizzes(
            cursor=decode_uuid_cursor(cursor),
            limit=limit + 1,
            published_only=False,
            subject_id=subject_id,
            chapter_id=chapter_id,
            assessment_kind=assessment_kind,
            term=term,
            academic_year=academic_year,
            grade_level_id=grade_level_id,
            education_track=education_track,
            stream=stream,
            status=status,
            query=query,
        )
        visible, next_cursor = _page(rows, limit)
        return QuizAdminPage(
            items=[_admin_quiz_view(item) for item in visible],
            next_cursor=next_cursor,
        )

    async def admin_get_quiz(self, quiz_id: UUID) -> QuizAdmin:
        bundle = await self._quizzes.get_current(quiz_id, published_only=False)
        if bundle is None:
            raise NotFoundError("The quiz was not found.")
        return _admin_quiz_view(bundle)

    async def create_quiz(self, request: QuizCreate, *, created_by_user_id: UUID) -> QuizAdmin:
        questions = await self._validate_quiz_request(request)
        bundle = await self._quizzes.create_quiz(
            request,
            questions=questions,
            created_by_user_id=created_by_user_id,
        )
        if request.status == "published" and (
            request.starts_at is None or request.starts_at <= self._now()
        ):
            await self._notify_quiz(bundle.quiz.id, request)
        await self._session.commit()
        return _admin_quiz_view(bundle)

    async def update_quiz(
        self,
        quiz_id: UUID,
        request: QuizUpdate,
        *,
        updated_by_user_id: UUID,
    ) -> QuizAdmin:
        previous = await self._quizzes.get_current(quiz_id, published_only=False)
        was_published = previous is not None and previous.quiz.status == "published"
        questions = await self._validate_quiz_request(request)
        bundle = await self._quizzes.update_quiz(
            quiz_id,
            request,
            questions=questions,
            updated_by_user_id=updated_by_user_id,
        )
        if bundle is None:
            raise NotFoundError("The quiz was not found.")
        if (
            request.status == "published"
            and not was_published
            and (request.starts_at is None or request.starts_at <= self._now())
        ):
            await self._notify_quiz(quiz_id, request)
        await self._session.commit()
        return _admin_quiz_view(bundle)

    async def _notify_quiz(self, quiz_id: UUID, request: QuizCreate) -> None:
        titles = {item.locale: item.title for item in request.translations}
        has_segment = any(
            value is not None
            for value in (
                request.grade_level_id,
                request.education_track,
                request.stream,
                request.academic_year,
            )
        )
        title_en = "New exam available" if request.assessment_kind != "lesson_quiz" else "New quiz available"
        title_ar = "امتحان جديد متاح" if request.assessment_kind != "lesson_quiz" else "اختبار جديد متاح"
        await queue_publication_notification(
            self._session,
            source_key=f"quiz:{quiz_id}",
            type="quiz_reminder",
            title_en=title_en,
            title_ar=title_ar,
            body_en=titles.get("en") or next(iter(titles.values())),
            body_ar=titles.get("ar"),
            audience="segment" if has_segment else "all",
            target_grade_level_id=request.grade_level_id,
            target_education_track=request.education_track,
            target_stream=request.stream,
            target_academic_year=request.academic_year,
        )

    async def build_blueprint(self, request: QuizBlueprintRequest) -> QuizBlueprintResponse:
        await self._catalog.validate_question_classification(
            subject_id=request.subject_id,
            chapter_id=request.chapter_id,
            lesson_id=request.lesson_id,
            publishing=request.published_only,
        )
        if (
            request.grade_level_id is not None
            and not await self._quizzes.grade_level_exists(request.grade_level_id)
        ):
            raise NotFoundError("The selected grade level was not found.")

        candidates: list[QuestionBundle] = []
        scan_cursor: UUID | None = None
        max_scan = 1_000
        while len(candidates) < max_scan:
            batch = await self._questions.list_questions(
                cursor=scan_cursor,
                limit=100,
                published_only=request.published_only,
                grade_level_id=request.grade_level_id,
                subject_id=request.subject_id,
                chapter_id=request.chapter_id,
                lesson_id=request.lesson_id,
                term=request.term,
            )
            if not batch:
                break
            candidates.extend(batch)
            if len(batch) < 100:
                break
            scan_cursor = batch[-1].question.id

        units: list[list[QuestionBundle]] = []
        if request.keep_passages_together:
            grouped: dict[UUID, list[QuestionBundle]] = defaultdict(list)
            for item in candidates:
                if item.question.group_id is not None:
                    grouped[item.question.group_id].append(item)
                else:
                    units.append([item])
            units.extend(grouped.values())
        else:
            units = [[item] for item in candidates]

        self._randomizer.shuffle(units)

        diff_requested = {
            "easy": request.easy_count,
            "medium": request.medium_count,
            "hard": request.hard_count,
        }
        diff_total = sum(diff_requested.values())
        cog_requested = {
            key: value
            for key, value in (request.cognitive_level_counts or {}).items()
            if value > 0
        }
        type_requested = {
            key: value
            for key, value in (request.question_type_counts or {}).items()
            if value > 0
        }
        target_total = min(
            200,
            max(diff_total, sum(cog_requested.values()), sum(type_requested.values())),
        )

        diff_remaining = dict(diff_requested)
        cog_remaining = dict(cog_requested)
        type_remaining = dict(type_requested)

        selected: list[QuestionBundle] = []
        remaining_units = list(units)

        while remaining_units and len(selected) < target_total:
            slots_left = target_total - len(selected)
            best_index: int | None = None
            best_score: tuple[int, int, int] = (0, 0, 0)
            for index, unit in enumerate(remaining_units):
                if len(unit) > slots_left:
                    continue
                diff_hits = 0
                diff_overflow = 0
                cog_hits = 0
                type_hits = 0
                local_diff = dict(diff_remaining)
                local_cog = dict(cog_remaining)
                local_type = dict(type_remaining)
                for q in unit:
                    d = q.revision.difficulty
                    if diff_total > 0:
                        if local_diff.get(d, 0) > 0:
                            diff_hits += 1
                            local_diff[d] -= 1
                        else:
                            diff_overflow += 1
                    c = q.revision.cognitive_level
                    if c is not None and local_cog.get(c, 0) > 0:
                        cog_hits += 1
                        local_cog[c] -= 1
                    t = q.revision.question_type
                    if local_type.get(t, 0) > 0:
                        type_hits += 1
                        local_type[t] -= 1
                primary = (
                    diff_hits * 10 + cog_hits * 4 + type_hits * 4 - diff_overflow * 6
                    if diff_total > 0
                    else cog_hits * 10 + type_hits * 10
                )
                if primary <= 0:
                    continue
                score = (primary, diff_hits + cog_hits + type_hits, -len(unit))
                if best_index is None or score > best_score:
                    best_index = index
                    best_score = score
            if best_index is None:
                break
            chosen = remaining_units.pop(best_index)
            selected.extend(chosen)
            for q in chosen:
                d = q.revision.difficulty
                if diff_remaining.get(d, 0) > 0:
                    diff_remaining[d] -= 1
                c = q.revision.cognitive_level
                if c is not None and cog_remaining.get(c, 0) > 0:
                    cog_remaining[c] -= 1
                t = q.revision.question_type
                if type_remaining.get(t, 0) > 0:
                    type_remaining[t] -= 1

        diff_counts: dict[str, int] = defaultdict(int)
        cog_counts: dict[str, int] = defaultdict(int)
        type_counts: dict[str, int] = defaultdict(int)
        total_marks = Decimal("0.00")
        passage_ids: set[UUID] = set()
        for q in selected:
            diff_counts[q.revision.difficulty] += 1
            if q.revision.cognitive_level is not None:
                cog_counts[q.revision.cognitive_level] += 1
            type_counts[q.revision.question_type] += 1
            total_marks += Decimal(str(q.revision.marks))
            if q.question.group_id is not None:
                passage_ids.add(q.question.group_id)

        shortfalls: list[QuizBlueprintShortfall] = []
        for key, req_count in diff_requested.items():
            if req_count > 0 and diff_counts.get(key, 0) < req_count:
                shortfalls.append(
                    QuizBlueprintShortfall(
                        dimension="difficulty",
                        key=key,
                        requested=req_count,
                        selected=diff_counts.get(key, 0),
                    )
                )
        for key, req_count in cog_requested.items():
            if cog_counts.get(key, 0) < req_count:
                shortfalls.append(
                    QuizBlueprintShortfall(
                        dimension="cognitive_level",
                        key=key,
                        requested=req_count,
                        selected=cog_counts.get(key, 0),
                    )
                )
        for key, req_count in type_requested.items():
            if type_counts.get(key, 0) < req_count:
                shortfalls.append(
                    QuizBlueprintShortfall(
                        dimension="question_type",
                        key=key,
                        requested=req_count,
                        selected=type_counts.get(key, 0),
                    )
                )
        if len(selected) < target_total and not shortfalls:
            shortfalls.append(
                QuizBlueprintShortfall(
                    dimension="total",
                    key="total",
                    requested=target_total,
                    selected=len(selected),
                )
            )

        return QuizBlueprintResponse(
            question_ids=[q.question.id for q in selected],
            total_questions=len(selected),
            total_marks=float(total_marks),
            difficulty_counts=dict(diff_counts),
            cognitive_level_counts=dict(cog_counts),
            question_type_counts=dict(type_counts),
            passage_group_count=len(passage_ids),
            shortfalls=shortfalls,
        )

    async def replace_questions(
        self,
        quiz_id: UUID,
        request: QuizQuestionSetUpdate,
        *,
        updated_by_user_id: UUID,
    ) -> QuizAdmin:
        current = await self._quizzes.get_current(quiz_id, published_only=False)
        if current is None:
            raise NotFoundError("The quiz was not found.")
        if current.revision.number_of_questions > len(request.question_ids):
            raise InvalidRequestError(
                code="quiz_question_count_exceeds_bank",
                detail="The quiz question count exceeds the replacement question bank.",
            )
        update = _request_from_bundle(
            current,
            status=cast(PublicationStatus, current.quiz.status),
            question_ids=request.question_ids,
        )
        return await self.update_quiz(
            quiz_id,
            update,
            updated_by_user_id=updated_by_user_id,
        )

    async def update_publication(
        self,
        quiz_id: UUID,
        request: QuizPublicationUpdate,
        *,
        updated_by_user_id: UUID,
    ) -> QuizAdmin:
        current = await self._quizzes.get_current(quiz_id, published_only=False)
        if current is None:
            raise NotFoundError("The quiz was not found.")
        if not request.published:
            bundle = await self._quizzes.set_status(quiz_id, "draft")
            if bundle is None:
                raise NotFoundError("The quiz was not found.")
            await self._session.commit()
            return _admin_quiz_view(bundle)
        update = _request_from_bundle(
            current,
            status="published",
            question_ids=[item.item.question_id for item in current.questions],
        )
        return await self.update_quiz(
            quiz_id,
            update,
            updated_by_user_id=updated_by_user_id,
        )

    async def delete_quiz(self, quiz_id: UUID) -> None:
        deleted = await self._quizzes.delete_quiz(quiz_id)
        if deleted is None:
            raise NotFoundError("The quiz was not found.")
        await self._session.commit()

    async def _required_active_attempt(
        self,
        attempt_id: UUID,
        *,
        user_id: UUID,
        session_family_id: UUID,
    ) -> QuizAttemptBundle:
        bundle = await self._quizzes.get_attempt(
            attempt_id,
            user_id=user_id,
            for_update=True,
        )
        if bundle is None:
            raise NotFoundError("The quiz attempt was not found.")
        _require_attempt_session(bundle, session_family_id)
        if bundle.attempt.status != "active":
            raise ConflictError(
                code="quiz_attempt_already_submitted",
                detail="This quiz attempt has already been submitted.",
            )
        return bundle

    async def _validate_quiz_request(self, request: QuizCreate) -> list[QuestionBundle]:
        publishing = request.status == "published"
        await self._catalog.validate_question_classification(
            subject_id=request.subject_id,
            chapter_id=request.chapter_id,
            lesson_id=None,
            publishing=publishing,
        )
        if (
            request.grade_level_id is not None
            and not await self._quizzes.grade_level_exists(request.grade_level_id)
        ):
            raise NotFoundError("The selected grade level was not found.")
        questions = await self._questions.get_currents(
            request.question_ids,
            published_only=publishing,
        )
        if len(questions) != len(request.question_ids):
            raise NotFoundError("One or more quiz questions were not found or are not published.")
        for item in questions:
            if item.question.subject_id != request.subject_id:
                raise InvalidRequestError(
                    code="invalid_quiz_question_classification",
                    detail="Every quiz question must belong to the selected subject.",
                )
            if request.chapter_id is not None and item.question.chapter_id != request.chapter_id:
                raise InvalidRequestError(
                    code="invalid_quiz_question_classification",
                    detail="Every chapter quiz question must belong to the selected chapter.",
                )
        return questions

    async def _finalize(self, bundle: QuizAttemptBundle, *, submitted_at: datetime) -> None:
        score_items: list[QuizScoreItem] = []
        for item in bundle.questions:
            if item.answer is None:
                score_items.append(
                    QuizScoreItem(marks=item.question.revision.marks, is_correct=None)
                )
                continue
            q_type = item.question.revision.question_type
            is_correct = grade_answer(
                q_type,
                cast(AnswerValue, item.answer.submitted_answer),
                item.question.revision.correct_answer,
                numeric_tolerance=item.question.revision.numeric_tolerance,
                partial_credit_keywords=(
                    item.question.revision.partial_credit_keywords
                    if q_type == "essay"
                    else None
                ),
            )
            if q_type in {"multi_select", "essay"}:
                earned = practice_awarded_marks(
                    q_type,
                    cast(AnswerValue, item.answer.submitted_answer),
                    item.question.revision.correct_answer,
                    item.question.revision.marks,
                    item.question.revision.partial_credit_keywords,
                    numeric_tolerance=item.question.revision.numeric_tolerance,
                )
            else:
                earned = item.question.revision.marks if is_correct else Decimal("0.00")
            item.answer.is_correct = is_correct
            item.answer.awarded_marks = earned
            score_items.append(
                QuizScoreItem(
                    marks=item.question.revision.marks,
                    is_correct=is_correct,
                    awarded_marks=earned,
                )
            )
        score = calculate_quiz_score(
            score_items,
            passing_score_percentage=bundle.revision.passing_score_percentage,
        )
        attempt = bundle.attempt
        effective_submission = min(max(submitted_at, attempt.started_at), attempt.deadline_at)
        attempt.status = "submitted"
        attempt.submitted_at = effective_submission
        attempt.awarded_marks = score.awarded_marks
        attempt.max_marks = score.max_marks
        attempt.percentage = score.percentage
        attempt.passed = score.passed
        attempt.time_spent_seconds = calculate_time_spent_seconds(
            started_at=attempt.started_at,
            submitted_at=submitted_at,
            deadline_at=attempt.deadline_at,
        )
        attempt.correct_answers = score.correct_answers
        attempt.wrong_answers = score.wrong_answers
        attempt.unanswered_questions = score.unanswered_questions
        await self._session.flush()

    async def _submitted_view(
        self, bundle: QuizAttemptBundle, locale: LocaleCode
    ) -> QuizAttemptSubmittedView:
        attempt = bundle.attempt
        if (
            attempt.submitted_at is None
            or attempt.awarded_marks is None
            or attempt.max_marks is None
            or attempt.percentage is None
            or attempt.passed is None
            or attempt.time_spent_seconds is None
            or attempt.correct_answers is None
            or attempt.wrong_answers is None
            or attempt.unanswered_questions is None
        ):
            raise RuntimeError("A submitted quiz attempt must contain complete result statistics.")
        weak_topics = await self._weak_topics(bundle, locale)
        policy = cast(QuizReviewPolicy, bundle.revision.review_policy)
        ends_at = bundle.revision.ends_at
        if policy == "immediate":
            review_available = True
            review_available_at = None
        elif policy == "after_close":
            review_available = ends_at is None or self._now() >= ends_at
            review_available_at = ends_at
        else:
            review_available = False
            review_available_at = None
        return QuizAttemptSubmittedView(
            id=attempt.id,
            quiz_id=attempt.quiz_id,
            quiz_revision_id=attempt.quiz_revision_id,
            status="submitted",
            title=_quiz_translation(bundle.translations, locale).title,
            started_at=attempt.started_at,
            deadline_at=attempt.deadline_at,
            submitted_at=attempt.submitted_at,
            result=QuizResultView(
                score=float(attempt.awarded_marks),
                max_score=float(attempt.max_marks),
                percentage=float(attempt.percentage),
                passing_score_percentage=bundle.revision.passing_score_percentage,
                passed=attempt.passed,
                time_spent_seconds=attempt.time_spent_seconds,
                correct_answers=attempt.correct_answers,
                wrong_answers=attempt.wrong_answers,
                unanswered_questions=attempt.unanswered_questions,
                weak_topics=weak_topics,
            ),
            review_policy=policy,
            review_available=review_available,
            review_available_at=review_available_at,
            review=(
                [_review_item(item, locale) for item in bundle.questions]
                if review_available
                else []
            ),
        )

    async def _weak_topics(
        self, bundle: QuizAttemptBundle, locale: LocaleCode
    ) -> list[WeakTopicView]:
        wrong_counts: dict[tuple[UUID, UUID | None, UUID | None], int] = defaultdict(int)
        unanswered_counts: dict[tuple[UUID, UUID | None, UUID | None], int] = defaultdict(int)
        lost_marks: dict[tuple[UUID, UUID | None, UUID | None], Decimal] = defaultdict(
            lambda: Decimal("0.00")
        )
        for item in bundle.questions:
            is_correct = item.answer.is_correct if item.answer is not None else None
            if is_correct is True:
                continue
            question = item.question.question
            key = (question.subject_id, question.chapter_id, question.lesson_id)
            if is_correct is False:
                wrong_counts[key] += 1
                awarded = (
                    item.answer.awarded_marks
                    if item.answer is not None and item.answer.awarded_marks is not None
                    else Decimal("0.00")
                )
                lost = max(
                    Decimal("0.00"),
                    Decimal(str(item.question.revision.marks)) - Decimal(str(awarded)),
                )
            else:
                unanswered_counts[key] += 1
                lost = Decimal(str(item.question.revision.marks))
            lost_marks[key] += lost

        output: list[WeakTopicView] = []
        for key, lost_total in lost_marks.items():
            subject_id, chapter_id, lesson_id = key
            label = await self._catalog.question_topic_label(
                subject_id=subject_id,
                chapter_id=chapter_id,
                lesson_id=lesson_id,
                locale=locale,
            )
            output.append(
                WeakTopicView(
                    topic_type=(
                        "lesson"
                        if lesson_id is not None
                        else "chapter"
                        if chapter_id
                        else "subject"
                    ),
                    subject_id=subject_id,
                    chapter_id=chapter_id,
                    lesson_id=lesson_id,
                    label=label,
                    wrong_answers=wrong_counts[key],
                    unanswered_questions=unanswered_counts[key],
                    lost_marks=float(lost_total),
                )
            )
        return sorted(output, key=lambda item: (-item.lost_marks, item.label.casefold()))

    def _now(self) -> datetime:
        value = self._clock()
        if value.tzinfo is None:
            raise RuntimeError("Quiz clocks must return timezone-aware timestamps.")
        return value.astimezone(UTC)


def _page(rows: list[QuizBundle], limit: int) -> tuple[list[QuizBundle], str | None]:
    visible = rows[:limit]
    next_cursor = encode_uuid_cursor(visible[-1].quiz.id) if len(rows) > limit and visible else None
    return visible, next_cursor


def _quiz_translation(
    translations: list[QuizRevisionTranslation], locale: LocaleCode
) -> QuizRevisionTranslation:
    preferred = next((item for item in translations if item.locale == locale), None)
    english = next((item for item in translations if item.locale == "en"), None)
    selected = preferred or english or (translations[0] if translations else None)
    if selected is None:
        raise RuntimeError("A quiz revision must have at least one translation.")
    return selected


def _question_translation(
    bundle: QuestionBundle, locale: LocaleCode
) -> QuestionRevisionTranslation:
    preferred = next((item for item in bundle.translations if item.locale == locale), None)
    english = next((item for item in bundle.translations if item.locale == "en"), None)
    selected = preferred or english or (bundle.translations[0] if bundle.translations else None)
    if selected is None:
        raise RuntimeError("A question revision must have at least one translation.")
    return selected


def _option_text(option: QuestionOptionBundle, locale: LocaleCode) -> str:
    preferred = next((item for item in option.translations if item.locale == locale), None)
    english = next((item for item in option.translations if item.locale == "en"), None)
    selected = preferred or english or (option.translations[0] if option.translations else None)
    if selected is None:
        raise RuntimeError("A question option must have at least one translation.")
    return selected.text


def _quiz_available(bundle: QuizBundle) -> bool:
    if len(bundle.questions) < bundle.revision.number_of_questions:
        return False
    return all(
        item.question.question.status == "published"
        and item.question.revision.published_at is not None
        and item.question.question.subject_id == bundle.quiz.subject_id
        and (
            bundle.quiz.chapter_id is None
            or item.question.question.chapter_id == bundle.quiz.chapter_id
        )
        for item in bundle.questions
    )


def _student_quiz_view(
    bundle: QuizBundle,
    locale: LocaleCode,
    *,
    latest_submitted: QuizAttempt | None = None,
    attempts_used: int = 0,
) -> QuizView:
    translation = _quiz_translation(bundle.translations, locale)
    max_attempts = bundle.revision.max_attempts
    remaining_attempts = (
        max(0, max_attempts - attempts_used) if max_attempts is not None else None
    )
    return QuizView(
        id=bundle.quiz.id,
        revision_id=bundle.revision.id,
        subject_id=bundle.quiz.subject_id,
        chapter_id=bundle.quiz.chapter_id,
        assessment_kind=cast(AssessmentKind, bundle.quiz.assessment_kind),
        term=cast(AcademicTerm | None, bundle.quiz.term),
        academic_year=bundle.quiz.academic_year,
        grade_level_id=bundle.quiz.grade_level_id,
        education_track=cast(EducationTrack | None, bundle.quiz.education_track),
        stream=cast(AcademicStream | None, bundle.quiz.stream),
        locale=cast(LocaleCode, translation.locale),
        available_locales=[cast(LocaleCode, item.locale) for item in bundle.translations],
        title=translation.title,
        description=translation.description,
        time_limit_minutes=bundle.revision.time_limit_minutes,
        number_of_questions=bundle.revision.number_of_questions,
        randomize_questions=bundle.revision.randomize_questions,
        randomize_options=bundle.revision.randomize_options,
        passing_score_percentage=bundle.revision.passing_score_percentage,
        starts_at=bundle.revision.starts_at,
        ends_at=bundle.revision.ends_at,
        max_attempts=max_attempts,
        review_policy=cast(QuizReviewPolicy, bundle.revision.review_policy),
        attempts_used=attempts_used,
        remaining_attempts=remaining_attempts,
        latest_submitted_attempt_id=(latest_submitted.id if latest_submitted is not None else None),
        latest_submitted_percentage=(
            float(latest_submitted.percentage)
            if latest_submitted is not None and latest_submitted.percentage is not None
            else None
        ),
    )


def _admin_quiz_view(bundle: QuizBundle) -> QuizAdmin:
    return QuizAdmin(
        id=bundle.quiz.id,
        current_revision_id=bundle.revision.id,
        version=bundle.revision.version,
        subject_id=bundle.quiz.subject_id,
        chapter_id=bundle.quiz.chapter_id,
        assessment_kind=cast(AssessmentKind, bundle.quiz.assessment_kind),
        term=cast(AcademicTerm | None, bundle.quiz.term),
        academic_year=bundle.quiz.academic_year,
        grade_level_id=bundle.quiz.grade_level_id,
        education_track=cast(EducationTrack | None, bundle.quiz.education_track),
        stream=cast(AcademicStream | None, bundle.quiz.stream),
        status=cast(PublicationStatus, bundle.quiz.status),
        translations=[
            QuizTranslationView(
                locale=cast(LocaleCode, item.locale),
                title=item.title,
                description=item.description,
            )
            for item in bundle.translations
        ],
        time_limit_minutes=bundle.revision.time_limit_minutes,
        number_of_questions=bundle.revision.number_of_questions,
        randomize_questions=bundle.revision.randomize_questions,
        randomize_options=bundle.revision.randomize_options,
        passing_score_percentage=bundle.revision.passing_score_percentage,
        starts_at=bundle.revision.starts_at,
        ends_at=bundle.revision.ends_at,
        max_attempts=bundle.revision.max_attempts,
        review_policy=cast(QuizReviewPolicy, bundle.revision.review_policy),
        questions=[
            QuizQuestionAdmin(
                question_id=item.item.question_id,
                question_revision_id=item.item.question_revision_id,
                position=item.item.position,
                marks=float(item.question.revision.marks),
            )
            for item in bundle.questions
        ],
        created_by=bundle.quiz.created_by_user_id,
        created_at=bundle.quiz.created_at,
        updated_at=bundle.quiz.updated_at,
        published_at=bundle.revision.published_at,
    )


def _active_view(
    bundle: QuizAttemptBundle, locale: LocaleCode, *, now: datetime
) -> QuizAttemptActiveView:
    return QuizAttemptActiveView(
        id=bundle.attempt.id,
        quiz_id=bundle.attempt.quiz_id,
        quiz_revision_id=bundle.attempt.quiz_revision_id,
        status="active",
        title=_quiz_translation(bundle.translations, locale).title,
        started_at=bundle.attempt.started_at,
        deadline_at=bundle.attempt.deadline_at,
        remaining_seconds=max(
            0,
            math.ceil((bundle.attempt.deadline_at - now).total_seconds()),
        ),
        answered_questions=sum(item.answer is not None for item in bundle.questions),
        questions=[_active_question(item, locale) for item in bundle.questions],
    )


def _active_question(
    item: QuizAttemptQuestionBundle, locale: LocaleCode
) -> QuizAttemptQuestionView:
    translation = _question_translation(item.question, locale)
    resolved_locale = cast(LocaleCode, translation.locale)
    option_by_key = {option.option.option_key: option for option in item.question.options}
    ordered_options = [
        option_by_key[key]
        for key in cast(list[str], item.item.option_order)
        if key in option_by_key
    ]
    return QuizAttemptQuestionView(
        attempt_question_id=item.item.id,
        question_id=item.item.question_id,
        revision_id=item.item.question_revision_id,
        position=item.item.position,
        subject_id=item.question.question.subject_id,
        chapter_id=item.question.question.chapter_id,
        lesson_id=item.question.question.lesson_id,
        group_id=item.question.question.group_id,
        group=group_student_view(item.question.group, resolved_locale),
        difficulty=cast(QuestionDifficulty, item.question.revision.difficulty),
        question_type=cast(QuestionType, item.question.revision.question_type),
        question_text=translation.question_text,
        options=[
            QuestionOptionView(
                id=option.option.id,
                key=option.option.option_key,
                text=_option_text(option, resolved_locale),
            )
            for option in ordered_options
        ],
        marks=float(item.question.revision.marks),
        unit=item.question.revision.unit,
        image_media_id=item.question.revision.image_media_id,
        image_url=media_content_url(item.question.revision.image_media_id),
        saved_answer=(
            cast(AnswerValue, item.answer.submitted_answer) if item.answer is not None else None
        ),
    )


def _review_item(item: QuizAttemptQuestionBundle, locale: LocaleCode) -> QuizReviewItem:
    translation = _question_translation(item.question, locale)
    resolved_locale = cast(LocaleCode, translation.locale)
    active = _active_question(item, locale)
    answer = item.answer
    return QuizReviewItem(
        attempt_question_id=item.item.id,
        question_id=item.item.question_id,
        position=item.item.position,
        group_id=item.question.question.group_id,
        group=group_student_view(item.question.group, resolved_locale),
        question_type=cast(QuestionType, item.question.revision.question_type),
        question_text=translation.question_text,
        options=active.options,
        submitted_answer=(
            cast(AnswerValue, answer.submitted_answer) if answer is not None else None
        ),
        correct_answer=cast(AnswerValue, item.question.revision.correct_answer),
        is_correct=answer.is_correct is True if answer is not None else False,
        awarded_marks=float(answer.awarded_marks or 0) if answer is not None else 0.0,
        marks=float(item.question.revision.marks),
        explanation=translation.explanation,
        image_media_id=item.question.revision.image_media_id,
        image_url=media_content_url(item.question.revision.image_media_id),
    )


def _attempt_question(
    bundle: QuizAttemptBundle, attempt_question_id: UUID
) -> QuizAttemptQuestionBundle:
    item = next(
        (item for item in bundle.questions if item.item.id == attempt_question_id),
        None,
    )
    if item is None:
        raise NotFoundError("The quiz attempt question was not found.")
    return item


def _require_attempt_session(bundle: QuizAttemptBundle, session_family_id: UUID) -> None:
    if (
        bundle.attempt.session_family_id is not None
        and bundle.attempt.session_family_id != session_family_id
    ):
        raise ConflictError(
            code="quiz_active_on_another_session",
            detail=(
                "This timed quiz is active on another device. "
                "Continue from the device that started it."
            ),
        )


def _request_from_bundle(
    bundle: QuizBundle,
    *,
    status: PublicationStatus,
    question_ids: list[UUID],
) -> QuizUpdate:
    return QuizUpdate(
        subject_id=bundle.quiz.subject_id,
        chapter_id=bundle.quiz.chapter_id,
        assessment_kind=cast(AssessmentKind, bundle.quiz.assessment_kind),
        term=cast(AcademicTerm | None, bundle.quiz.term),
        academic_year=bundle.quiz.academic_year,
        grade_level_id=bundle.quiz.grade_level_id,
        education_track=cast(EducationTrack | None, bundle.quiz.education_track),
        stream=cast(AcademicStream | None, bundle.quiz.stream),
        translations=[
            QuizTranslationInput(
                locale=cast(LocaleCode, item.locale),
                title=item.title,
                description=item.description,
            )
            for item in bundle.translations
        ],
        time_limit_minutes=bundle.revision.time_limit_minutes,
        number_of_questions=bundle.revision.number_of_questions,
        randomize_questions=bundle.revision.randomize_questions,
        randomize_options=bundle.revision.randomize_options,
        passing_score_percentage=bundle.revision.passing_score_percentage,
        starts_at=bundle.revision.starts_at,
        ends_at=bundle.revision.ends_at,
        max_attempts=bundle.revision.max_attempts,
        review_policy=cast(QuizReviewPolicy, bundle.revision.review_policy),
        question_ids=question_ids,
        status=status,
    )
