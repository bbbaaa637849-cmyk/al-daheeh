from typing import Annotated
from uuid import UUID

from fastapi import APIRouter, Depends, Query, Response, status

from app.api.dependencies import get_current_principal, get_library_service
from app.modules.auth.entities import Principal
from app.modules.catalog.schemas import LocaleCode
from app.modules.library.schemas import (
    NoteInput,
    NotePage,
    NoteView,
    PageBookmarkList,
    PageBookmarkView,
    ReadingProgressUpdate,
    ReadingProgressView,
    ReadingStateSyncRequest,
    ReadingStateSyncResult,
    WorkspaceBookmarkPage,
)
from app.modules.library.service import LibraryService

router = APIRouter(prefix="/me/reading", tags=["reading"])
workspace_router = APIRouter(prefix="/me", tags=["personal workspace"])


@router.get("/{content_file_id}/progress", response_model=ReadingProgressView)
async def get_progress(
    content_file_id: UUID,
    principal: Annotated[Principal, Depends(get_current_principal)],
    service: Annotated[LibraryService, Depends(get_library_service)],
) -> ReadingProgressView:
    return await service.get_progress(
        user_id=principal.user.id,
        roles=principal.user.roles,
        content_file_id=content_file_id,
    )


@router.put("/{content_file_id}/progress", response_model=ReadingProgressView)
async def save_progress(
    content_file_id: UUID,
    body: ReadingProgressUpdate,
    principal: Annotated[Principal, Depends(get_current_principal)],
    service: Annotated[LibraryService, Depends(get_library_service)],
) -> ReadingProgressView:
    return await service.save_progress(
        user_id=principal.user.id,
        roles=principal.user.roles,
        content_file_id=content_file_id,
        current_page=body.current_page,
    )


@router.get("/{content_file_id}/bookmarks", response_model=PageBookmarkList)
async def get_bookmarks(
    content_file_id: UUID,
    principal: Annotated[Principal, Depends(get_current_principal)],
    service: Annotated[LibraryService, Depends(get_library_service)],
) -> PageBookmarkList:
    return await service.get_bookmarks(
        user_id=principal.user.id,
        roles=principal.user.roles,
        content_file_id=content_file_id,
    )


@router.put(
    "/{content_file_id}/bookmarks/{page_number}",
    response_model=PageBookmarkView,
    status_code=status.HTTP_201_CREATED,
)
async def add_bookmark(
    content_file_id: UUID,
    page_number: int,
    principal: Annotated[Principal, Depends(get_current_principal)],
    service: Annotated[LibraryService, Depends(get_library_service)],
) -> PageBookmarkView:
    return await service.add_bookmark(
        user_id=principal.user.id,
        roles=principal.user.roles,
        content_file_id=content_file_id,
        page_number=page_number,
    )


@router.delete(
    "/{content_file_id}/bookmarks/{page_number}",
    status_code=status.HTTP_204_NO_CONTENT,
)
async def remove_bookmark(
    content_file_id: UUID,
    page_number: int,
    principal: Annotated[Principal, Depends(get_current_principal)],
    service: Annotated[LibraryService, Depends(get_library_service)],
) -> Response:
    await service.remove_bookmark(
        user_id=principal.user.id,
        roles=principal.user.roles,
        content_file_id=content_file_id,
        page_number=page_number,
    )
    return Response(status_code=status.HTTP_204_NO_CONTENT)


@router.post("/{content_file_id}/sync", response_model=ReadingStateSyncResult)
async def sync_reading_state(
    content_file_id: UUID,
    body: ReadingStateSyncRequest,
    principal: Annotated[Principal, Depends(get_current_principal)],
    service: Annotated[LibraryService, Depends(get_library_service)],
) -> ReadingStateSyncResult:
    return await service.sync_reading_state(
        user_id=principal.user.id,
        roles=principal.user.roles,
        content_file_id=content_file_id,
        request=body,
    )


@workspace_router.get("/bookmarks", response_model=WorkspaceBookmarkPage)
async def list_workspace_bookmarks(
    principal: Annotated[Principal, Depends(get_current_principal)],
    service: Annotated[LibraryService, Depends(get_library_service)],
    locale: LocaleCode = "en",
    cursor: Annotated[str | None, Query(max_length=100)] = None,
    limit: Annotated[int, Query(ge=1, le=100)] = 25,
) -> WorkspaceBookmarkPage:
    return await service.list_workspace_bookmarks(
        user_id=principal.user.id,
        roles=principal.user.roles,
        locale=locale,
        cursor=cursor,
        limit=limit,
    )


@workspace_router.post("/notes", response_model=NoteView, status_code=status.HTTP_201_CREATED)
async def create_note(
    request: NoteInput,
    principal: Annotated[Principal, Depends(get_current_principal)],
    service: Annotated[LibraryService, Depends(get_library_service)],
) -> NoteView:
    return await service.create_note(
        user_id=principal.user.id, roles=principal.user.roles, request=request
    )


@workspace_router.get("/notes", response_model=NotePage)
async def list_notes(
    principal: Annotated[Principal, Depends(get_current_principal)],
    service: Annotated[LibraryService, Depends(get_library_service)],
    q: Annotated[str | None, Query(min_length=1, max_length=200)] = None,
    content_id: UUID | None = None,
    cursor: Annotated[str | None, Query(max_length=100)] = None,
    limit: Annotated[int, Query(ge=1, le=100)] = 25,
) -> NotePage:
    return await service.list_notes(
        user_id=principal.user.id,
        query=q,
        content_id=content_id,
        cursor=cursor,
        limit=limit,
    )


@workspace_router.get("/notes/{note_id}", response_model=NoteView)
async def get_note(
    note_id: UUID,
    principal: Annotated[Principal, Depends(get_current_principal)],
    service: Annotated[LibraryService, Depends(get_library_service)],
) -> NoteView:
    return await service.get_note(user_id=principal.user.id, note_id=note_id)


@workspace_router.put("/notes/{note_id}", response_model=NoteView)
async def update_note(
    note_id: UUID,
    request: NoteInput,
    principal: Annotated[Principal, Depends(get_current_principal)],
    service: Annotated[LibraryService, Depends(get_library_service)],
) -> NoteView:
    return await service.update_note(
        user_id=principal.user.id,
        roles=principal.user.roles,
        note_id=note_id,
        request=request,
    )


@workspace_router.delete("/notes/{note_id}", status_code=status.HTTP_204_NO_CONTENT)
async def delete_note(
    note_id: UUID,
    principal: Annotated[Principal, Depends(get_current_principal)],
    service: Annotated[LibraryService, Depends(get_library_service)],
) -> Response:
    await service.delete_note(user_id=principal.user.id, note_id=note_id)
    return Response(status_code=status.HTTP_204_NO_CONTENT)
