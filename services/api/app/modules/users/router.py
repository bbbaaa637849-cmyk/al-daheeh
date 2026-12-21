from collections.abc import AsyncIterator
from typing import Annotated

from fastapi import APIRouter, Depends, File, Query, Response, UploadFile, status
from fastapi.responses import StreamingResponse

from app.api.dependencies import get_current_principal, get_user_service, require_admin
from app.core.upload_limit import LimitedAvatarUploadRoute
from app.modules.auth.entities import Principal
from app.modules.users.schemas import (
    AccountDeletionRequest,
    UserPage,
    UserProfile,
    UserProfileUpdate,
)
from app.modules.users.service import UserService, profile_from_account

router = APIRouter(prefix="/users", tags=["users"], route_class=LimitedAvatarUploadRoute)


@router.get("/me", response_model=UserProfile)
async def get_my_profile(
    principal: Annotated[Principal, Depends(get_current_principal)],
) -> UserProfile:
    return profile_from_account(principal.user)


@router.patch("/me", response_model=UserProfile)
async def update_my_profile(
    update: UserProfileUpdate,
    principal: Annotated[Principal, Depends(get_current_principal)],
    service: Annotated[UserService, Depends(get_user_service)],
) -> UserProfile:
    return await service.update_profile(principal.user.id, update)


@router.post("/me/delete", status_code=status.HTTP_204_NO_CONTENT)
async def delete_my_account(
    body: AccountDeletionRequest,
    principal: Annotated[Principal, Depends(get_current_principal)],
    service: Annotated[UserService, Depends(get_user_service)],
) -> Response:
    await service.delete_my_account(user_id=principal.user.id, request=body)
    return Response(status_code=status.HTTP_204_NO_CONTENT)


@router.put("/me/avatar", response_model=UserProfile)
async def upload_my_avatar(
    principal: Annotated[Principal, Depends(get_current_principal)],
    service: Annotated[UserService, Depends(get_user_service)],
    file: Annotated[UploadFile, File()],
) -> UserProfile:
    try:
        return await service.upload_avatar(
            user_id=principal.user.id,
            filename=file.filename or "",
            content_type=file.content_type,
            chunks=_upload_chunks(file),
        )
    finally:
        await file.close()


@router.get("/me/avatar")
async def download_my_avatar(
    principal: Annotated[Principal, Depends(get_current_principal)],
    service: Annotated[UserService, Depends(get_user_service)],
) -> StreamingResponse:
    avatar = await service.prepare_avatar_download(principal.user.id)
    return StreamingResponse(
        service.stream_avatar(avatar),
        media_type=avatar.mime_type,
        headers={
            "Cache-Control": "private, max-age=300",
            "Content-Length": str(avatar.size_bytes),
            "ETag": f'"{avatar.sha256}"',
        },
    )


@router.get("", response_model=UserPage)
async def list_users(
    _principal: Annotated[Principal, Depends(require_admin)],
    service: Annotated[UserService, Depends(get_user_service)],
    cursor: Annotated[str | None, Query(max_length=100)] = None,
    limit: Annotated[int, Query(ge=1, le=100)] = 25,
) -> UserPage:
    return await service.list_users(cursor=cursor, limit=limit)


async def _upload_chunks(upload: UploadFile) -> AsyncIterator[bytes]:
    while chunk := await upload.read(64 * 1024):
        yield chunk
