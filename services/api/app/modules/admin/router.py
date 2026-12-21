from typing import Annotated

from fastapi import APIRouter, Depends

from app.api.dependencies import get_admin_dashboard_service, require_admin
from app.modules.admin.schemas import AdminDashboard
from app.modules.admin.service import AdminDashboardService
from app.modules.auth.entities import Principal

router = APIRouter(prefix="/admin", tags=["admin dashboard"])


@router.get("/dashboard", response_model=AdminDashboard)
async def dashboard(
    _principal: Annotated[Principal, Depends(require_admin)],
    service: Annotated[AdminDashboardService, Depends(get_admin_dashboard_service)],
) -> AdminDashboard:
    return await service.dashboard()
