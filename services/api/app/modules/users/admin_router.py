from typing import Annotated
from uuid import UUID

from fastapi import APIRouter, Depends, Query, Response, status

from app.api.dependencies import get_user_service, require_admin
from app.modules.auth.entities import Principal
from app.modules.users.entities import (
    AcademicStream,
    EducationStage,
    EducationTrack,
    RoleName,
    UserStatus,
)
from app.modules.users.schemas import AdminUserCreate, AdminUserUpdate, UserPage, UserProfile
from app.modules.users.service import UserService

router = APIRouter(prefix="/admin/users", tags=["admin accounts"])
AdminPrincipal = Annotated[Principal, Depends(require_admin)]
UserServiceDependency = Annotated[UserService, Depends(get_user_service)]


@router.get("", response_model=UserPage)
async def list_accounts(
    _principal: AdminPrincipal,
    service: UserServiceDependency,
    role: RoleName | None = None,
    account_status: UserStatus | None = None,
    stage: EducationStage | None = None,
    grade_level_id: UUID | None = None,
    education_track: EducationTrack | None = None,
    stream: AcademicStream | None = None,
    academic_year: Annotated[str | None, Query(max_length=16)] = None,
    q: Annotated[str | None, Query(min_length=1, max_length=160)] = None,
    cursor: Annotated[str | None, Query(max_length=100)] = None,
    limit: Annotated[int, Query(ge=1, le=100)] = 25,
) -> UserPage:
    return await service.admin_list_users(
        cursor=cursor,
        limit=limit,
        query=q,
        role=role,
        status=account_status,
        stage=stage,
        grade_level_id=grade_level_id,
        education_track=education_track,
        stream=stream,
        academic_year=academic_year,
    )


@router.post("", response_model=UserProfile, status_code=status.HTTP_201_CREATED)
async def create_account(
    request: AdminUserCreate, _principal: AdminPrincipal, service: UserServiceDependency
) -> UserProfile:
    return await service.admin_create_user(request)


@router.get("/{user_id}", response_model=UserProfile)
async def get_account(
    user_id: UUID, _principal: AdminPrincipal, service: UserServiceDependency
) -> UserProfile:
    return await service.admin_get_user(user_id)


@router.patch("/{user_id}", response_model=UserProfile)
async def update_account(
    user_id: UUID,
    request: AdminUserUpdate,
    principal: AdminPrincipal,
    service: UserServiceDependency,
) -> UserProfile:
    return await service.admin_update_user(
        user_id=user_id, actor_id=principal.user.id, update=request
    )


@router.delete("/{user_id}", status_code=status.HTTP_204_NO_CONTENT)
async def delete_account(
    user_id: UUID, principal: AdminPrincipal, service: UserServiceDependency
) -> Response:
    await service.admin_delete_user(user_id=user_id, actor_id=principal.user.id)
    return Response(status_code=status.HTTP_204_NO_CONTENT)
