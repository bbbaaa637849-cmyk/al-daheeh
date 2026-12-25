from typing import Annotated, Literal
from uuid import UUID

from fastapi import APIRouter, Depends, Query, Response, status

from app.api.dependencies import get_current_principal, get_quiz_service
from app.modules.assessments.quiz_schemas import (
    AssessmentKind,
    QuizAnswerInput,
    QuizAnswerReceipt,
    QuizAttemptSubmittedView,
    QuizAttemptView,
    QuizPage,
    QuizView,
)
from app.modules.assessments.quiz_service import QuizService
from app.modules.assessments.schemas import LocaleCode
from app.modules.auth.entities import Principal
from app.modules.catalog.schemas import AcademicStream, AcademicTerm, EducationTrack

router = APIRouter(prefix="/quizzes", tags=["quizzes"])
attempt_router = APIRouter(prefix="/quiz-attempts", tags=["quiz attempts"])
PrincipalDependency = Annotated[Principal, Depends(get_current_principal)]
QuizServiceDependency = Annotated[QuizService, Depends(get_quiz_service)]


@router.get("", response_model=QuizPage)
async def list_quizzes(
    principal: PrincipalDependency,
    service: QuizServiceDependency,
    locale: LocaleCode = "en",
    subject_id: UUID | None = None,
    chapter_id: UUID | None = None,
    assessment_kind: AssessmentKind | None = None,
    term: AcademicTerm | None = None,
    academic_year: Annotated[str | None, Query(max_length=16)] = None,
    grade_level_id: UUID | None = None,
    education_track: EducationTrack | None = None,
    stream: AcademicStream | None = None,
    status_filter: Annotated[
        Literal["all", "available", "completed", "upcoming"], Query(alias="status")
    ] = "all",
    query: Annotated[str | None, Query(alias="q", max_length=120)] = None,
    cursor: Annotated[str | None, Query(max_length=100)] = None,
    limit: Annotated[int, Query(ge=1, le=100)] = 25,
) -> QuizPage:
    return await service.list_quizzes(
        locale=locale,
        cursor=cursor,
        limit=limit,
        subject_id=subject_id,
        chapter_id=chapter_id,
        assessment_kind=assessment_kind,
        term=term,
        academic_year=academic_year,
        grade_level_id=grade_level_id,
        education_track=education_track,
        stream=stream,
        user_id=principal.user.id,
        status_filter=status_filter,
        query=query,
    )


@router.get("/{quiz_id}", response_model=QuizView)
async def get_quiz(
    quiz_id: UUID,
    principal: PrincipalDependency,
    service: QuizServiceDependency,
    locale: LocaleCode = "en",
) -> QuizView:
    return await service.get_quiz(quiz_id, locale=locale, user_id=principal.user.id)


@router.post(
    "/{quiz_id}/attempts",
    response_model=QuizAttemptView,
    status_code=status.HTTP_201_CREATED,
)
async def start_quiz_attempt(
    quiz_id: UUID,
    principal: PrincipalDependency,
    service: QuizServiceDependency,
    locale: LocaleCode = "en",
) -> QuizAttemptView:
    return await service.start_attempt(
        quiz_id,
        user_id=principal.user.id,
        session_family_id=principal.session_family_id,
        locale=locale,
    )


@attempt_router.get("/{attempt_id}", response_model=QuizAttemptView)
async def get_quiz_attempt(
    attempt_id: UUID,
    principal: PrincipalDependency,
    service: QuizServiceDependency,
    locale: LocaleCode = "en",
) -> QuizAttemptView:
    return await service.get_attempt(
        attempt_id,
        user_id=principal.user.id,
        session_family_id=principal.session_family_id,
        locale=locale,
    )


@attempt_router.put(
    "/{attempt_id}/answers/{attempt_question_id}",
    response_model=QuizAnswerReceipt,
)
async def save_quiz_answer(
    attempt_id: UUID,
    attempt_question_id: UUID,
    request: QuizAnswerInput,
    principal: PrincipalDependency,
    service: QuizServiceDependency,
) -> QuizAnswerReceipt:
    return await service.save_answer(
        attempt_id,
        attempt_question_id,
        request,
        user_id=principal.user.id,
        session_family_id=principal.session_family_id,
    )


@attempt_router.delete(
    "/{attempt_id}/answers/{attempt_question_id}",
    status_code=status.HTTP_204_NO_CONTENT,
)
async def clear_quiz_answer(
    attempt_id: UUID,
    attempt_question_id: UUID,
    principal: PrincipalDependency,
    service: QuizServiceDependency,
) -> Response:
    await service.clear_answer(
        attempt_id,
        attempt_question_id,
        user_id=principal.user.id,
        session_family_id=principal.session_family_id,
    )
    return Response(status_code=status.HTTP_204_NO_CONTENT)


@attempt_router.post(
    "/{attempt_id}/submit",
    response_model=QuizAttemptSubmittedView,
)
async def submit_quiz_attempt(
    attempt_id: UUID,
    principal: PrincipalDependency,
    service: QuizServiceDependency,
    locale: LocaleCode = "en",
) -> QuizAttemptSubmittedView:
    return await service.submit_attempt(
        attempt_id,
        user_id=principal.user.id,
        session_family_id=principal.session_family_id,
        locale=locale,
    )
