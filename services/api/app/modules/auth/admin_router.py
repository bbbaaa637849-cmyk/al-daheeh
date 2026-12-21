from __future__ import annotations

from typing import Annotated

from fastapi import APIRouter, Cookie, Depends, Request, Response, status

from app.api.dependencies import get_authentication_service, require_admin
from app.core.config import Settings
from app.core.errors import ForbiddenError, UnauthorizedError
from app.core.rate_limit import limit_auth_requests
from app.modules.auth.entities import Principal
from app.modules.auth.schemas import (
    AdminAuthenticationResponse,
    AuthenticationResponse,
    LoginRequest,
)
from app.modules.auth.service import AuthenticationService

router = APIRouter(prefix="/admin/auth", tags=["admin authentication"])


@router.post(
    "/login",
    response_model=AdminAuthenticationResponse,
    dependencies=[Depends(limit_auth_requests)],
)
async def login_admin(
    request_body: LoginRequest,
    request: Request,
    response: Response,
    service: Annotated[AuthenticationService, Depends(get_authentication_service)],
) -> AdminAuthenticationResponse:
    settings: Settings = request.app.state.settings
    _validate_origin(request, settings)
    authentication = await service.login_admin(request_body)
    _set_refresh_cookie(response, settings, authentication.tokens.refresh_token)
    return _admin_response(authentication)


@router.post(
    "/refresh",
    response_model=AdminAuthenticationResponse,
    dependencies=[Depends(limit_auth_requests)],
)
async def refresh_admin(
    request: Request,
    response: Response,
    service: Annotated[AuthenticationService, Depends(get_authentication_service)],
    refresh_token: Annotated[str | None, Cookie(alias="student_admin_refresh")] = None,
) -> AdminAuthenticationResponse:
    settings: Settings = request.app.state.settings
    _validate_origin(request, settings)
    if settings.admin_refresh_cookie_name != "student_admin_refresh":
        refresh_token = request.cookies.get(settings.admin_refresh_cookie_name)
    if refresh_token is None:
        raise UnauthorizedError("The admin session cookie is missing.")
    authentication = await service.refresh_admin(refresh_token)
    _set_refresh_cookie(response, settings, authentication.tokens.refresh_token)
    return _admin_response(authentication)


@router.post("/logout", status_code=status.HTTP_204_NO_CONTENT)
async def logout_admin(
    request: Request,
    response: Response,
    principal: Annotated[Principal, Depends(require_admin)],
    service: Annotated[AuthenticationService, Depends(get_authentication_service)],
) -> Response:
    settings: Settings = request.app.state.settings
    _validate_origin(request, settings)
    await service.logout(principal)
    response.delete_cookie(
        settings.admin_refresh_cookie_name,
        path="/api/v1/admin/auth",
        secure=settings.admin_cookie_secure,
        httponly=True,
        samesite="strict",
    )
    response.status_code = status.HTTP_204_NO_CONTENT
    return response


def _validate_origin(request: Request, settings: Settings) -> None:
    origin = request.headers.get("Origin")
    allowed = {item.unicode_string().rstrip("/") for item in settings.cors_origins}
    if origin is None or origin.rstrip("/") not in allowed:
        raise ForbiddenError("The admin request origin is not allowed.")


def _set_refresh_cookie(response: Response, settings: Settings, refresh_token: str) -> None:
    response.set_cookie(
        key=settings.admin_refresh_cookie_name,
        value=refresh_token,
        max_age=settings.refresh_token_ttl_days * 24 * 60 * 60,
        path="/api/v1/admin/auth",
        secure=settings.admin_cookie_secure,
        httponly=True,
        samesite="strict",
    )


def _admin_response(result: AuthenticationResponse) -> AdminAuthenticationResponse:
    return AdminAuthenticationResponse(
        user=result.user,
        access_token=result.tokens.access_token,
        expires_in=result.tokens.expires_in,
    )
