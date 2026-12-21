from typing import Annotated
from uuid import UUID

from fastapi import APIRouter, Depends, Query

from app.api.dependencies import get_current_principal, get_progress_service
from app.modules.auth.entities import Principal
from app.modules.catalog.schemas import LocaleCode
from app.modules.progress.schemas import LessonCompletionView, ProgressDashboard
from app.modules.progress.service import ProgressService

router = APIRouter(prefix="/me", tags=["student progress"])


@router.get("/progress/dashboard", response_model=ProgressDashboard)
async def dashboard(
    principal: Annotated[Principal, Depends(get_current_principal)],
    service: Annotated[ProgressService, Depends(get_progress_service)],
    locale: LocaleCode = "en",
    subject_limit: Annotated[int, Query(ge=1, le=100)] = 25,
    subject_offset: Annotated[int, Query(ge=0, le=10000)] = 0,
) -> ProgressDashboard:
    return await service.dashboard(
        user_id=principal.user.id,
        locale=locale,
        subject_limit=subject_limit,
        subject_offset=subject_offset,
    )


@router.get("/lessons/{content_id}/completion", response_model=LessonCompletionView)
async def lesson_completion(
    content_id: UUID,
    principal: Annotated[Principal, Depends(get_current_principal)],
    service: Annotated[ProgressService, Depends(get_progress_service)],
) -> LessonCompletionView:
    return await service.lesson_completion(user_id=principal.user.id, content_id=content_id)


@router.put("/lessons/{content_id}/completion", response_model=LessonCompletionView)
async def complete_lesson(
    content_id: UUID,
    principal: Annotated[Principal, Depends(get_current_principal)],
    service: Annotated[ProgressService, Depends(get_progress_service)],
) -> LessonCompletionView:
    return await service.set_lesson_completion(
        user_id=principal.user.id, content_id=content_id, completed=True
    )


@router.delete("/lessons/{content_id}/completion", response_model=LessonCompletionView)
async def reopen_lesson(
    content_id: UUID,
    principal: Annotated[Principal, Depends(get_current_principal)],
    service: Annotated[ProgressService, Depends(get_progress_service)],
) -> LessonCompletionView:
    return await service.set_lesson_completion(
        user_id=principal.user.id, content_id=content_id, completed=False
    )
