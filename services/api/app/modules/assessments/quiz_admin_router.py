from typing import Annotated
from uuid import UUID

from fastapi import APIRouter, Depends, Query, Response, status

from app.api.dependencies import get_quiz_service, require_admin
from app.modules.assessments.quiz_schemas import (
    AssessmentKind,
    QuizAdmin,
    QuizAdminPage,
    QuizBlueprintRequest,
    QuizBlueprintResponse,
    QuizCreate,
    QuizPublicationUpdate,
    QuizQuestionSetUpdate,
    QuizUpdate,
)
from app.modules.assessments.quiz_service import QuizService
from app.modules.assessments.schemas import PublicationStatus
from app.modules.auth.entities import Principal
from app.modules.catalog.schemas import AcademicStream, AcademicTerm, EducationTrack

router = APIRouter(prefix="/admin/quizzes", tags=["admin quizzes"])
AdminPrincipal = Annotated[Principal, Depends(require_admin)]
QuizServiceDependency = Annotated[QuizService, Depends(get_quiz_service)]


@router.get("", response_model=QuizAdminPage)
async def list_quizzes(
    _principal: AdminPrincipal,
    service: QuizServiceDependency,
    subject_id: UUID | None = None,
    chapter_id: UUID | None = None,
    assessment_kind: AssessmentKind | None = None,
    term: AcademicTerm | None = None,
    academic_year: Annotated[str | None, Query(max_length=16)] = None,
    grade_level_id: UUID | None = None,
    education_track: EducationTrack | None = None,
    stream: AcademicStream | None = None,
    publication_status: PublicationStatus | None = None,
    q: Annotated[str | None, Query(min_length=1, max_length=200)] = None,
    cursor: Annotated[str | None, Query(max_length=100)] = None,
    limit: Annotated[int, Query(ge=1, le=100)] = 50,
) -> QuizAdminPage:
    return await service.admin_list_quizzes(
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
        status=publication_status,
        query=q,
    )


@router.post("", response_model=QuizAdmin, status_code=status.HTTP_201_CREATED)
async def create_quiz(
    request: QuizCreate,
    principal: AdminPrincipal,
    service: QuizServiceDependency,
) -> QuizAdmin:
    return await service.create_quiz(request, created_by_user_id=principal.user.id)


@router.post("/blueprint", response_model=QuizBlueprintResponse)
async def build_quiz_blueprint(
    request: QuizBlueprintRequest,
    _principal: AdminPrincipal,
    service: QuizServiceDependency,
) -> QuizBlueprintResponse:
    return await service.build_blueprint(request)


@router.get("/{quiz_id}", response_model=QuizAdmin)
async def get_quiz(
    quiz_id: UUID,
    _principal: AdminPrincipal,
    service: QuizServiceDependency,
) -> QuizAdmin:
    return await service.admin_get_quiz(quiz_id)


@router.put("/{quiz_id}", response_model=QuizAdmin)
async def update_quiz(
    quiz_id: UUID,
    request: QuizUpdate,
    principal: AdminPrincipal,
    service: QuizServiceDependency,
) -> QuizAdmin:
    return await service.update_quiz(
        quiz_id,
        request,
        updated_by_user_id=principal.user.id,
    )


@router.put("/{quiz_id}/questions", response_model=QuizAdmin)
async def replace_quiz_questions(
    quiz_id: UUID,
    request: QuizQuestionSetUpdate,
    principal: AdminPrincipal,
    service: QuizServiceDependency,
) -> QuizAdmin:
    return await service.replace_questions(
        quiz_id,
        request,
        updated_by_user_id=principal.user.id,
    )


@router.put("/{quiz_id}/publication", response_model=QuizAdmin)
async def update_quiz_publication(
    quiz_id: UUID,
    request: QuizPublicationUpdate,
    principal: AdminPrincipal,
    service: QuizServiceDependency,
) -> QuizAdmin:
    return await service.update_publication(
        quiz_id,
        request,
        updated_by_user_id=principal.user.id,
    )


@router.delete("/{quiz_id}", status_code=status.HTTP_204_NO_CONTENT)
async def delete_quiz(
    quiz_id: UUID,
    _principal: AdminPrincipal,
    service: QuizServiceDependency,
) -> Response:
    await service.delete_quiz(quiz_id)
    return Response(status_code=status.HTTP_204_NO_CONTENT)
