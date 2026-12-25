from typing import Annotated
from uuid import UUID

from fastapi import APIRouter, Depends, Query, Response, status
from fastapi.responses import StreamingResponse

from app.api.dependencies import get_current_principal, get_question_service
from app.modules.assessments.schemas import (
    CognitiveLevel,
    LocaleCode,
    QuestionDifficulty,
    QuestionPage,
    QuestionSubmission,
    QuestionSubmissionResult,
    QuestionType,
    QuestionView,
    TermCode,
)
from app.modules.assessments.service import QuestionService
from app.modules.auth.entities import Principal

router = APIRouter(prefix="/questions", tags=["question bank"])
saved_router = APIRouter(prefix="/me/saved-questions", tags=["personal workspace"])
PrincipalDependency = Annotated[Principal, Depends(get_current_principal)]
QuestionServiceDependency = Annotated[QuestionService, Depends(get_question_service)]


@router.get("", response_model=QuestionPage)
async def list_questions(
    _principal: PrincipalDependency,
    service: QuestionServiceDependency,
    locale: LocaleCode = "en",
    subject_id: UUID | None = None,
    chapter_id: UUID | None = None,
    lesson_id: UUID | None = None,
    group_id: UUID | None = None,
    difficulty: QuestionDifficulty | None = None,
    question_type: QuestionType | None = None,
    cognitive_level: CognitiveLevel | None = None,
    term: TermCode | None = None,
    exam_year: Annotated[int | None, Query(ge=1950, le=2100)] = None,
    cursor: Annotated[str | None, Query(max_length=100)] = None,
    limit: Annotated[int, Query(ge=1, le=100)] = 25,
) -> QuestionPage:
    return await service.list_questions(
        locale=locale,
        cursor=cursor,
        limit=limit,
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


@router.get("/media/{media_id}/content")
async def download_question_media(
    media_id: UUID,
    principal: PrincipalDependency,
    service: QuestionServiceDependency,
) -> StreamingResponse:
    download = await service.prepare_media_download(
        media_id,
        user_id=principal.user.id,
        is_admin="admin" in principal.user.roles,
    )
    return StreamingResponse(
        service.stream_media(download),
        media_type=download.mime_type,
        headers={
            "Content-Length": str(download.size_bytes),
            "Cache-Control": "private, max-age=3600",
            "ETag": f'"{download.sha256}"',
            "X-Content-Type-Options": "nosniff",
        },
    )


@router.get("/{question_id}", response_model=QuestionView)
async def get_question(
    question_id: UUID,
    _principal: PrincipalDependency,
    service: QuestionServiceDependency,
    locale: LocaleCode = "en",
) -> QuestionView:
    return await service.get_question(question_id, locale=locale)


@router.post(
    "/{question_id}/submissions",
    response_model=QuestionSubmissionResult,
    status_code=status.HTTP_201_CREATED,
)
async def submit_question_answer(
    question_id: UUID,
    request: QuestionSubmission,
    principal: PrincipalDependency,
    service: QuestionServiceDependency,
    locale: LocaleCode = "en",
) -> QuestionSubmissionResult:
    return await service.submit_answer(
        question_id,
        request,
        user_id=principal.user.id,
        locale=locale,
    )


@saved_router.put("/{question_id}", status_code=status.HTTP_204_NO_CONTENT)
async def save_question(
    question_id: UUID, principal: PrincipalDependency, service: QuestionServiceDependency
) -> Response:
    await service.save_question(user_id=principal.user.id, question_id=question_id)
    return Response(status_code=status.HTTP_204_NO_CONTENT)


@saved_router.delete("/{question_id}", status_code=status.HTTP_204_NO_CONTENT)
async def remove_saved_question(
    question_id: UUID, principal: PrincipalDependency, service: QuestionServiceDependency
) -> Response:
    await service.remove_saved_question(user_id=principal.user.id, question_id=question_id)
    return Response(status_code=status.HTTP_204_NO_CONTENT)


@saved_router.get("", response_model=QuestionPage)
async def list_saved_questions(
    principal: PrincipalDependency,
    service: QuestionServiceDependency,
    locale: LocaleCode = "en",
    q: Annotated[str | None, Query(min_length=1, max_length=200)] = None,
    cursor: Annotated[str | None, Query(max_length=100)] = None,
    limit: Annotated[int, Query(ge=1, le=100)] = 25,
) -> QuestionPage:
    return await service.list_saved_questions(
        user_id=principal.user.id,
        locale=locale,
        cursor=cursor,
        limit=limit,
        query=q,
    )
