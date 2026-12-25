from collections.abc import AsyncIterator
from typing import Annotated
from uuid import UUID

from fastapi import APIRouter, Depends, File, Query, Response, UploadFile, status

from app.api.dependencies import get_question_service, require_admin
from app.core.upload_limit import LimitedUploadRoute
from app.modules.assessments.schemas import (
    AssessmentMediaView,
    CognitiveLevel,
    PublicationStatus,
    QuestionAdmin,
    QuestionAdminPage,
    QuestionCreate,
    QuestionDifficulty,
    QuestionGroupAdmin,
    QuestionGroupAdminPage,
    QuestionGroupCreate,
    QuestionGroupUpdate,
    QuestionImportRequest,
    QuestionImportResult,
    QuestionType,
    QuestionUpdate,
    TermCode,
)
from app.modules.assessments.service import QuestionService
from app.modules.auth.entities import Principal

router = APIRouter(
    prefix="/admin/questions",
    tags=["admin question bank"],
    route_class=LimitedUploadRoute,
)
AdminPrincipal = Annotated[Principal, Depends(require_admin)]
QuestionServiceDependency = Annotated[QuestionService, Depends(get_question_service)]


@router.get("", response_model=QuestionAdminPage)
async def list_questions(
    _principal: AdminPrincipal,
    service: QuestionServiceDependency,
    grade_level_id: UUID | None = None,
    subject_id: UUID | None = None,
    chapter_id: UUID | None = None,
    lesson_id: UUID | None = None,
    group_id: UUID | None = None,
    difficulty: QuestionDifficulty | None = None,
    question_type: QuestionType | None = None,
    cognitive_level: CognitiveLevel | None = None,
    term: TermCode | None = None,
    exam_year: Annotated[int | None, Query(ge=1950, le=2100)] = None,
    source_tag: Annotated[str | None, Query(min_length=1, max_length=160)] = None,
    publication_status: PublicationStatus | None = None,
    q: Annotated[str | None, Query(min_length=1, max_length=200)] = None,
    cursor: Annotated[str | None, Query(max_length=100)] = None,
    limit: Annotated[int, Query(ge=1, le=100)] = 50,
) -> QuestionAdminPage:
    return await service.admin_list_questions(
        cursor=cursor,
        limit=limit,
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


@router.post(
    "/media",
    response_model=AssessmentMediaView,
    status_code=status.HTTP_201_CREATED,
)
async def upload_question_media(
    principal: AdminPrincipal,
    service: QuestionServiceDependency,
    file: Annotated[UploadFile, File()],
) -> AssessmentMediaView:
    try:
        return await service.upload_media(
            filename=file.filename or "",
            content_type=file.content_type,
            chunks=_upload_chunks(file),
            created_by_user_id=principal.user.id,
        )
    finally:
        await file.close()


@router.get("/groups", response_model=QuestionGroupAdminPage)
async def list_question_groups(
    _principal: AdminPrincipal,
    service: QuestionServiceDependency,
    subject_id: UUID | None = None,
    chapter_id: UUID | None = None,
    lesson_id: UUID | None = None,
    publication_status: PublicationStatus | None = None,
    q: Annotated[str | None, Query(min_length=1, max_length=200)] = None,
    cursor: Annotated[str | None, Query(max_length=100)] = None,
    limit: Annotated[int, Query(ge=1, le=100)] = 50,
) -> QuestionGroupAdminPage:
    return await service.admin_list_groups(
        cursor=cursor,
        limit=limit,
        subject_id=subject_id,
        chapter_id=chapter_id,
        lesson_id=lesson_id,
        status=publication_status,
        query=q,
    )


@router.post(
    "/groups",
    response_model=QuestionGroupAdmin,
    status_code=status.HTTP_201_CREATED,
)
async def create_question_group(
    request: QuestionGroupCreate,
    principal: AdminPrincipal,
    service: QuestionServiceDependency,
) -> QuestionGroupAdmin:
    return await service.create_group(request, created_by_user_id=principal.user.id)


@router.get("/groups/{group_id}", response_model=QuestionGroupAdmin)
async def get_question_group(
    group_id: UUID,
    _principal: AdminPrincipal,
    service: QuestionServiceDependency,
) -> QuestionGroupAdmin:
    return await service.admin_get_group(group_id)


@router.put("/groups/{group_id}", response_model=QuestionGroupAdmin)
async def update_question_group(
    group_id: UUID,
    request: QuestionGroupUpdate,
    _principal: AdminPrincipal,
    service: QuestionServiceDependency,
) -> QuestionGroupAdmin:
    return await service.update_group(group_id, request)


@router.delete("/groups/{group_id}", status_code=status.HTTP_204_NO_CONTENT)
async def delete_question_group(
    group_id: UUID,
    _principal: AdminPrincipal,
    service: QuestionServiceDependency,
) -> Response:
    await service.delete_group(group_id)
    return Response(status_code=status.HTTP_204_NO_CONTENT)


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


async def _upload_chunks(upload: UploadFile) -> AsyncIterator[bytes]:
    while True:
        chunk = await upload.read(64 * 1024)
        if not chunk:
            break
        yield chunk
