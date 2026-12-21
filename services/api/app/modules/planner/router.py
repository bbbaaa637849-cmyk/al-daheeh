from datetime import date
from typing import Annotated
from uuid import UUID

from fastapi import APIRouter, Depends, Query, Response, status

from app.api.dependencies import get_current_principal, get_planner_service
from app.modules.auth.entities import Principal
from app.modules.planner.schemas import (
    CompletionInput,
    PlannerDashboard,
    StartSessionInput,
    StudySessionView,
    TaskBucket,
    TaskInput,
    TaskPage,
    TaskView,
)
from app.modules.planner.service import PlannerService

router = APIRouter(prefix="/me", tags=["study planner"])


@router.get("/study-tasks", response_model=TaskPage)
async def list_tasks(
    principal: Annotated[Principal, Depends(get_current_principal)],
    service: Annotated[PlannerService, Depends(get_planner_service)],
    today: date,
    from_date: date,
    to_date: date,
    bucket: TaskBucket = "range",
    limit: Annotated[int, Query(ge=1, le=100)] = 50,
    offset: Annotated[int, Query(ge=0, le=10000)] = 0,
) -> TaskPage:
    return await service.list_tasks(
        principal.user.id,
        bucket=bucket,
        from_date=from_date,
        to_date=to_date,
        today=today,
        limit=limit,
        offset=offset,
    )


@router.get("/study-planner/dashboard", response_model=PlannerDashboard)
async def dashboard(
    principal: Annotated[Principal, Depends(get_current_principal)],
    service: Annotated[PlannerService, Depends(get_planner_service)],
    today: date,
    utc_offset_minutes: Annotated[int, Query(ge=-840, le=840)] = 0,
) -> PlannerDashboard:
    return await service.dashboard(
        principal.user.id, today=today, utc_offset_minutes=utc_offset_minutes
    )


@router.post("/study-tasks", response_model=TaskView, status_code=status.HTTP_201_CREATED)
async def create_task(
    payload: TaskInput,
    principal: Annotated[Principal, Depends(get_current_principal)],
    service: Annotated[PlannerService, Depends(get_planner_service)],
) -> TaskView:
    return await service.create_task(principal.user.id, payload)


@router.get("/study-tasks/{task_id}", response_model=TaskView)
async def get_task(
    task_id: UUID,
    principal: Annotated[Principal, Depends(get_current_principal)],
    service: Annotated[PlannerService, Depends(get_planner_service)],
) -> TaskView:
    return await service.get_task(principal.user.id, task_id)


@router.put("/study-tasks/{task_id}", response_model=TaskView)
async def update_task(
    task_id: UUID,
    payload: TaskInput,
    principal: Annotated[Principal, Depends(get_current_principal)],
    service: Annotated[PlannerService, Depends(get_planner_service)],
) -> TaskView:
    return await service.update_task(principal.user.id, task_id, payload)


@router.patch("/study-tasks/{task_id}/completion", response_model=TaskView)
async def set_completion(
    task_id: UUID,
    payload: CompletionInput,
    principal: Annotated[Principal, Depends(get_current_principal)],
    service: Annotated[PlannerService, Depends(get_planner_service)],
) -> TaskView:
    return await service.set_completion(principal.user.id, task_id, completed=payload.completed)


@router.delete("/study-tasks/{task_id}", status_code=status.HTTP_204_NO_CONTENT)
async def delete_task(
    task_id: UUID,
    principal: Annotated[Principal, Depends(get_current_principal)],
    service: Annotated[PlannerService, Depends(get_planner_service)],
) -> Response:
    await service.delete_task(principal.user.id, task_id)
    return Response(status_code=status.HTTP_204_NO_CONTENT)


@router.post(
    "/study-sessions", response_model=StudySessionView, status_code=status.HTTP_201_CREATED
)
async def start_session(
    payload: StartSessionInput,
    principal: Annotated[Principal, Depends(get_current_principal)],
    service: Annotated[PlannerService, Depends(get_planner_service)],
) -> StudySessionView:
    return await service.start_session(principal.user.id, payload.task_id)


@router.post("/study-sessions/{session_id}/stop", response_model=StudySessionView)
async def stop_session(
    session_id: UUID,
    principal: Annotated[Principal, Depends(get_current_principal)],
    service: Annotated[PlannerService, Depends(get_planner_service)],
) -> StudySessionView:
    return await service.stop_session(principal.user.id, session_id)
