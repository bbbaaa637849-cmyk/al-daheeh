from collections.abc import AsyncIterator
from typing import Annotated
from uuid import UUID

from fastapi import APIRouter, Depends, File, Form, Header, Query, Response, UploadFile, status
from fastapi.responses import StreamingResponse

from app.api.dependencies import (
    get_current_principal,
    get_file_ocr_service,
    get_file_service,
    require_admin,
)
from app.core.upload_limit import LimitedUploadRoute
from app.modules.auth.entities import Principal
from app.modules.catalog.schemas import FilePurpose, FileSummary, LocaleCode
from app.modules.files.ocr_service import FileOcrService
from app.modules.files.schemas import (
    ContentFileLinkCreate,
    ContentFileUpdate,
    FileOcrRequest,
    FileOcrSearchResult,
    FileOcrStatusView,
    OcrCapabilityView,
)
from app.modules.files.service import FileService

router = APIRouter(tags=["educational files"], route_class=LimitedUploadRoute)


@router.get("/files/{file_id}/content")
async def download_file(
    file_id: UUID,
    principal: Annotated[Principal, Depends(get_current_principal)],
    service: Annotated[FileService, Depends(get_file_service)],
    range_header: Annotated[str | None, Header(alias="Range")] = None,
) -> StreamingResponse:
    download = await service.prepare_download(
        file_id=file_id, roles=principal.user.roles, range_header=range_header
    )
    return StreamingResponse(
        service.stream(download),
        status_code=download.status_code,
        media_type=download.stored.mime_type,
        headers=download.headers,
    )


@router.post(
    "/admin/content/{content_id}/files",
    response_model=FileSummary,
    status_code=status.HTTP_201_CREATED,
)
async def upload_file(
    content_id: UUID,
    principal: Annotated[Principal, Depends(require_admin)],
    service: Annotated[FileService, Depends(get_file_service)],
    file: Annotated[UploadFile, File()],
    locale: Annotated[LocaleCode, Form()] = "en",
    purpose: Annotated[FilePurpose, Form()] = "primary_pdf",
    sort_order: Annotated[int, Form(ge=0, le=100_000)] = 0,
    start_page: Annotated[int | None, Form(ge=1)] = None,
    end_page: Annotated[int | None, Form(ge=1)] = None,
    label: Annotated[str | None, Form(max_length=160)] = None,
) -> FileSummary:
    try:
        return await service.upload_pdf(
            content_id=content_id,
            user_id=principal.user.id,
            filename=file.filename or "",
            content_type=file.content_type,
            locale=locale,
            purpose=purpose,
            sort_order=sort_order,
            start_page=start_page,
            end_page=end_page,
            label=label,
            chunks=_upload_chunks(file),
        )
    finally:
        await file.close()


@router.post(
    "/admin/content/{content_id}/files/link",
    response_model=FileSummary,
    status_code=status.HTTP_201_CREATED,
)
async def link_existing_file(
    content_id: UUID,
    request: ContentFileLinkCreate,
    _principal: Annotated[Principal, Depends(require_admin)],
    service: Annotated[FileService, Depends(get_file_service)],
) -> FileSummary:
    return await service.link_existing_pdf(
        content_id=content_id,
        file_id=request.file_id,
        locale=request.locale,
        purpose=request.purpose,
        sort_order=request.sort_order,
        start_page=request.start_page,
        end_page=request.end_page,
        label=request.label,
    )


@router.patch("/admin/content/{content_id}/files/{association_id}", response_model=FileSummary)
async def update_file_association(
    content_id: UUID,
    association_id: UUID,
    request: ContentFileUpdate,
    _principal: Annotated[Principal, Depends(require_admin)],
    service: Annotated[FileService, Depends(get_file_service)],
) -> FileSummary:
    return await service.update_association(
        content_id=content_id,
        association_id=association_id,
        locale=request.locale,
        purpose=request.purpose,
        sort_order=request.sort_order,
        start_page=request.start_page,
        end_page=request.end_page,
        clear_page_range=request.clear_page_range,
        label=request.label,
        clear_label=request.clear_label,
    )


@router.put("/admin/content/{content_id}/files/{association_id}", response_model=FileSummary)
async def replace_file(
    content_id: UUID,
    association_id: UUID,
    principal: Annotated[Principal, Depends(require_admin)],
    service: Annotated[FileService, Depends(get_file_service)],
    file: Annotated[UploadFile, File()],
    start_page: Annotated[int | None, Form(ge=1)] = None,
    end_page: Annotated[int | None, Form(ge=1)] = None,
    label: Annotated[str | None, Form(max_length=160)] = None,
) -> FileSummary:
    try:
        return await service.replace_pdf(
            content_id=content_id,
            association_id=association_id,
            user_id=principal.user.id,
            filename=file.filename or "",
            content_type=file.content_type,
            start_page=start_page,
            end_page=end_page,
            label=label,
            chunks=_upload_chunks(file),
        )
    finally:
        await file.close()


@router.delete(
    "/admin/content/{content_id}/files/{association_id}",
    status_code=status.HTTP_204_NO_CONTENT,
)
async def delete_file(
    content_id: UUID,
    association_id: UUID,
    _principal: Annotated[Principal, Depends(require_admin)],
    service: Annotated[FileService, Depends(get_file_service)],
) -> Response:
    await service.delete_association(content_id=content_id, association_id=association_id)
    return Response(status_code=status.HTTP_204_NO_CONTENT)


@router.get("/admin/files/ocr/capability", response_model=OcrCapabilityView)
async def get_ocr_capability(
    _principal: Annotated[Principal, Depends(require_admin)],
    service: Annotated[FileOcrService, Depends(get_file_ocr_service)],
) -> OcrCapabilityView:
    return await service.capability()


@router.get("/admin/files/{file_id}/ocr", response_model=FileOcrStatusView)
async def get_file_ocr_status(
    file_id: UUID,
    _principal: Annotated[Principal, Depends(require_admin)],
    service: Annotated[FileOcrService, Depends(get_file_ocr_service)],
) -> FileOcrStatusView:
    return await service.get_status(file_id=file_id)


@router.post(
    "/admin/files/{file_id}/ocr",
    response_model=FileOcrStatusView,
    status_code=status.HTTP_202_ACCEPTED,
)
async def trigger_file_ocr(
    file_id: UUID,
    principal: Annotated[Principal, Depends(require_admin)],
    service: Annotated[FileOcrService, Depends(get_file_ocr_service)],
    body: FileOcrRequest | None = None,
) -> FileOcrStatusView:
    return await service.enqueue_ocr(
        file_id=file_id,
        requested_by_user_id=principal.user.id,
        force=body.force if body is not None else False,
    )


@router.get("/files/{file_id}/ocr-search", response_model=FileOcrSearchResult)
async def search_file_ocr(
    file_id: UUID,
    principal: Annotated[Principal, Depends(get_current_principal)],
    service: Annotated[FileOcrService, Depends(get_file_ocr_service)],
    q: Annotated[str, Query(min_length=1, max_length=200)],
    limit: Annotated[int, Query(ge=1, le=50)] = 25,
) -> FileOcrSearchResult:
    return await service.search_ocr(
        file_id=file_id,
        roles=principal.user.roles,
        query=q,
        limit=limit,
    )


async def _upload_chunks(upload: UploadFile) -> AsyncIterator[bytes]:
    while chunk := await upload.read(64 * 1024):
        yield chunk
