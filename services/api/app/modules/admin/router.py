from typing import Annotated
from uuid import UUID

from fastapi import APIRouter, Depends

from app.api.dependencies import get_admin_dashboard_service, require_admin
from app.modules.admin.schemas import AdminDashboard
from app.modules.admin.service import AdminDashboardService
from app.modules.auth.entities import Principal
from app.modules.catalog.schemas import (
    AcademicStream,
    AcademicTerm,
    EducationStage,
    EducationTrack,
)

router = APIRouter(prefix="/admin", tags=["admin dashboard"])


@router.get("/dashboard", response_model=AdminDashboard)
async def dashboard(
    _principal: Annotated[Principal, Depends(require_admin)],
    service: Annotated[AdminDashboardService, Depends(get_admin_dashboard_service)],
    stage: EducationStage | None = None,
    grade_level_id: UUID | None = None,
    education_track: EducationTrack | None = None,
    stream: AcademicStream | None = None,
    term: AcademicTerm | None = None,
) -> AdminDashboard:
    return await service.dashboard(
        stage=stage,
        grade_level_id=grade_level_id,
        education_track=education_track,
        stream=stream,
        term=term,
    )
