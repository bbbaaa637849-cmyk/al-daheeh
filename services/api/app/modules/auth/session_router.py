from typing import Annotated
from uuid import UUID

from fastapi import APIRouter, Depends, Response, status

from app.api.dependencies import (
    get_authentication_service,
    get_current_principal,
    require_admin,
)
from app.modules.auth.entities import Principal
from app.modules.auth.schemas import SessionPage
from app.modules.auth.service import AuthenticationService

router = APIRouter(prefix="/me/sessions", tags=["active sessions"])
admin_router = APIRouter(prefix="/admin/students", tags=["admin active sessions"])


@router.get("", response_model=SessionPage)
async def list_my_sessions(
    principal: Annotated[Principal, Depends(get_current_principal)],
    service: Annotated[AuthenticationService, Depends(get_authentication_service)],
) -> SessionPage:
    return await service.list_sessions(
        user_id=principal.user.id,
        current_session_id=principal.session_id,
    )


@router.delete("/others", status_code=status.HTTP_204_NO_CONTENT)
async def revoke_my_other_sessions(
    principal: Annotated[Principal, Depends(get_current_principal)],
    service: Annotated[AuthenticationService, Depends(get_authentication_service)],
) -> Response:
    await service.revoke_other_sessions(principal)
    return Response(status_code=status.HTTP_204_NO_CONTENT)


@router.delete("/{session_id}", status_code=status.HTTP_204_NO_CONTENT)
async def revoke_my_session(
    session_id: UUID,
    principal: Annotated[Principal, Depends(get_current_principal)],
    service: Annotated[AuthenticationService, Depends(get_authentication_service)],
) -> Response:
    await service.revoke_session(principal=principal, session_id=session_id)
    return Response(status_code=status.HTTP_204_NO_CONTENT)


@admin_router.get("/{student_id}/sessions", response_model=SessionPage)
async def admin_list_student_sessions(
    student_id: UUID,
    _principal: Annotated[Principal, Depends(require_admin)],
    service: Annotated[AuthenticationService, Depends(get_authentication_service)],
) -> SessionPage:
    return await service.list_sessions(user_id=student_id, current_session_id=None)


@admin_router.delete("/{student_id}/sessions", status_code=status.HTTP_204_NO_CONTENT)
async def admin_revoke_student_sessions(
    student_id: UUID,
    _principal: Annotated[Principal, Depends(require_admin)],
    service: Annotated[AuthenticationService, Depends(get_authentication_service)],
) -> Response:
    await service.admin_revoke_user_sessions(student_id)
    return Response(status_code=status.HTTP_204_NO_CONTENT)
