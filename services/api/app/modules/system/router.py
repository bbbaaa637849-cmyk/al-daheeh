from typing import Annotated

from fastapi import APIRouter, Depends

from app.api.dependencies import get_system_service
from app.modules.system.schemas import HealthResponse, ReadinessResponse
from app.modules.system.service import SystemService

router = APIRouter(prefix="/health", tags=["system"])


@router.get("/live", response_model=HealthResponse)
async def liveness(
    service: Annotated[SystemService, Depends(get_system_service)],
) -> HealthResponse:
    return service.liveness()


@router.get(
    "/ready",
    response_model=ReadinessResponse,
    responses={503: {"description": "Database is unavailable"}},
)
async def readiness(
    service: Annotated[SystemService, Depends(get_system_service)],
) -> ReadinessResponse:
    return await service.readiness()
