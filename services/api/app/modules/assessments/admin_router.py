from typing import Annotated
from uuid import UUID

from fastapi import APIRouter, Depends, Query, Response, status

from app.api.dependencies import get_question_service, require_admin
from app.modules.assessments.schemas import (
    PublicationStatus,
    QuestionAdmin,
    QuestionAdminPage,
    QuestionCreate,
    QuestionDifficulty,
    QuestionImportRequest,
    QuestionImportResult,
    QuestionType,
    QuestionUpdate,
)
from app.modules.assessments.service import QuestionService
from app.modules.auth.entities import Principal

router = APIRouter(prefix="/admin/questions", tags=["admin question bank"])
AdminPrincipal = Annotated[Principal, Depends(require_admin)]
QuestionServiceDependency = Annotated[QuestionService, Depends(get_question_service)]


@router.get("", response_model=QuestionAdminPage)
async def list_questions(
    _principal: AdminPrincipal,
    service: QuestionServiceDependency,
    subject_id: UUID | None = None,
    chapter_id: UUID | None = None,
    lesson_id: UUID | None = None,
    difficulty: QuestionDifficulty | None = None,
    question_type: QuestionType | None = None,
    publication_status: PublicationStatus | None = None,
    q: Annotated[str | None, Query(min_length=1, max_length=200)] = None,
    cursor: Annotated[str | None, Query(max_length=100)] = None,
    limit: Annotated[int, Query(ge=1, le=100)] = 50,
) -> QuestionAdminPage:
    return await service.admin_list_questions(
        cursor=cursor,
        limit=limit,
        subject_id=subject_id,
        chapter_id=chapter_id,
        lesson_id=lesson_id,
        difficulty=difficulty,
        question_type=question_type,
        status=publication_status,
        query=q,
    )


@router.post("", response_model=QuestionAdmin, status_code=status.HTTP_201_CREATED)
async def create_question(
    request: QuestionCreate,
    principal: AdminPrincipal,
    service: QuestionServiceDependency,
) -> QuestionAdmin:
    return await service.create_question(request, created_by_user_id=principal.user.id)


@router.post(
    "/import",
    response_model=QuestionImportResult,
    status_code=status.HTTP_201_CREATED,
)
async def import_questions(
    request: QuestionImportRequest,
    principal: AdminPrincipal,
    service: QuestionServiceDependency,
) -> QuestionImportResult:
    return await service.import_questions(request, created_by_user_id=principal.user.id)


@router.get("/{question_id}", response_model=QuestionAdmin)
async def get_question(
    question_id: UUID,
    _principal: AdminPrincipal,
    service: QuestionServiceDependency,
) -> QuestionAdmin:
    return await service.admin_get_question(question_id)


@router.put("/{question_id}", response_model=QuestionAdmin)
async def update_question(
    question_id: UUID,
    request: QuestionUpdate,
    principal: AdminPrincipal,
    service: QuestionServiceDependency,
) -> QuestionAdmin:
    return await service.update_question(
        question_id,
        request,
        updated_by_user_id=principal.user.id,
    )


@router.delete("/{question_id}", status_code=status.HTTP_204_NO_CONTENT)
async def delete_question(
    question_id: UUID,
    _principal: AdminPrincipal,
    service: QuestionServiceDependency,
) -> Response:
    await service.delete_question(question_id)
    return Response(status_code=status.HTTP_204_NO_CONTENT)
