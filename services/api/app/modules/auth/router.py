from typing import Annotated

from fastapi import APIRouter, BackgroundTasks, Depends, Response, status

from app.api.dependencies import get_authentication_service, get_current_principal
from app.core.rate_limit import limit_auth_requests
from app.modules.auth.entities import Principal
from app.modules.auth.schemas import (
    AuthenticationResponse,
    LoginRequest,
    PasswordResetConfirmRequest,
    PasswordResetRequest,
    RefreshRequest,
    RegistrationRequest,
)
from app.modules.auth.service import AuthenticationService

router = APIRouter(prefix="/auth", tags=["authentication"])


@router.post(
    "/register",
    response_model=AuthenticationResponse,
    status_code=status.HTTP_201_CREATED,
    dependencies=[Depends(limit_auth_requests)],
)
async def register(
    request: RegistrationRequest,
    service: Annotated[AuthenticationService, Depends(get_authentication_service)],
) -> AuthenticationResponse:
    return await service.register(request)


@router.post(
    "/login", response_model=AuthenticationResponse, dependencies=[Depends(limit_auth_requests)]
)
async def login(
    request: LoginRequest,
    service: Annotated[AuthenticationService, Depends(get_authentication_service)],
) -> AuthenticationResponse:
    return await service.login(request)


@router.post(
    "/password-reset/request",
    status_code=status.HTTP_202_ACCEPTED,
    dependencies=[Depends(limit_auth_requests)],
)
async def request_password_reset(
    request: PasswordResetRequest,
    background_tasks: BackgroundTasks,
    service: Annotated[AuthenticationService, Depends(get_authentication_service)],
) -> None:
    dispatch = await service.request_password_reset(request)
    if dispatch is not None:
        background_tasks.add_task(service.send_password_reset, dispatch)


@router.post(
    "/password-reset/confirm",
    status_code=status.HTTP_204_NO_CONTENT,
    dependencies=[Depends(limit_auth_requests)],
)
async def confirm_password_reset(
    request: PasswordResetConfirmRequest,
    service: Annotated[AuthenticationService, Depends(get_authentication_service)],
) -> Response:
    await service.confirm_password_reset(request)
    return Response(status_code=status.HTTP_204_NO_CONTENT)


@router.post(
    "/refresh", response_model=AuthenticationResponse, dependencies=[Depends(limit_auth_requests)]
)
async def refresh(
    request: RefreshRequest,
    service: Annotated[AuthenticationService, Depends(get_authentication_service)],
) -> AuthenticationResponse:
    return await service.refresh(request.refresh_token.get_secret_value(), device=request)


@router.post("/logout", status_code=status.HTTP_204_NO_CONTENT)
async def logout(
    principal: Annotated[Principal, Depends(get_current_principal)],
    service: Annotated[AuthenticationService, Depends(get_authentication_service)],
) -> Response:
    await service.logout(principal)
    return Response(status_code=status.HTTP_204_NO_CONTENT)
