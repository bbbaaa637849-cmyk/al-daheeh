from typing import Annotated
from uuid import UUID

from fastapi import APIRouter, Depends, Response, status

from app.api.dependencies import get_rag_service, require_admin
from app.modules.ai.rag_service import RAGService
from app.modules.ai.schemas import RAGContentStatusView, RAGProcessRequest, RAGProcessResult
from app.modules.auth.entities import Principal

router = APIRouter(prefix="/admin/rag", tags=["admin educational RAG"])
AdminPrincipal = Annotated[Principal, Depends(require_admin)]
RAGDependency = Annotated[RAGService, Depends(get_rag_service)]


@router.get("/content/{content_id}", response_model=RAGContentStatusView)
async def content_status(
    content_id: UUID,
    _principal: AdminPrincipal,
    service: RAGDependency,
) -> RAGContentStatusView:
    return await service.content_status(content_id=content_id)


@router.post(
    "/content/{content_id}/ingestions",
    response_model=RAGProcessResult,
    status_code=status.HTTP_202_ACCEPTED,
)
async def process_content(
    content_id: UUID,
    request: RAGProcessRequest,
    principal: AdminPrincipal,
    service: RAGDependency,
) -> RAGProcessResult:
    return await service.process_content(
        content_id=content_id,
        requested_by_user_id=principal.user.id,
        request=request,
    )


@router.delete("/content/{content_id}", status_code=status.HTTP_204_NO_CONTENT)
async def remove_content_embeddings(
    content_id: UUID,
    _principal: AdminPrincipal,
    service: RAGDependency,
) -> Response:
    await service.remove_content(content_id=content_id)
    return Response(status_code=status.HTTP_204_NO_CONTENT)
