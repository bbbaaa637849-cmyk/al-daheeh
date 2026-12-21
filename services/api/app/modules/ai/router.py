from typing import Annotated
from uuid import UUID

from fastapi import APIRouter, Depends, Query, Response, status

from app.api.dependencies import get_ai_service, get_current_principal
from app.modules.ai.schemas import (
    AICapabilityView,
    AIConversationCreate,
    AIConversationDetail,
    AIConversationPage,
    AIMessageCreate,
    AIMessageExchange,
)
from app.modules.ai.service import AIService
from app.modules.auth.entities import Principal

router = APIRouter(prefix="/ai", tags=["AI assistant"])


@router.get("/capabilities", response_model=AICapabilityView)
async def get_capabilities(
    _principal: Annotated[Principal, Depends(get_current_principal)],
    service: Annotated[AIService, Depends(get_ai_service)],
) -> AICapabilityView:
    return await service.capabilities()


@router.post(
    "/conversations",
    response_model=AIConversationDetail,
    status_code=status.HTTP_201_CREATED,
)
async def create_conversation(
    body: AIConversationCreate,
    principal: Annotated[Principal, Depends(get_current_principal)],
    service: Annotated[AIService, Depends(get_ai_service)],
) -> AIConversationDetail:
    return await service.create_conversation(
        user_id=principal.user.id,
        preferred_locale=principal.user.preferred_ui_locale,
        body=body,
    )


@router.get("/conversations", response_model=AIConversationPage)
async def list_conversations(
    principal: Annotated[Principal, Depends(get_current_principal)],
    service: Annotated[AIService, Depends(get_ai_service)],
    cursor: Annotated[str | None, Query(max_length=100)] = None,
    limit: Annotated[int, Query(ge=1, le=50)] = 20,
) -> AIConversationPage:
    return await service.list_conversations(
        user_id=principal.user.id,
        cursor=cursor,
        limit=limit,
    )


@router.get("/conversations/{conversation_id}", response_model=AIConversationDetail)
async def get_conversation(
    conversation_id: UUID,
    principal: Annotated[Principal, Depends(get_current_principal)],
    service: Annotated[AIService, Depends(get_ai_service)],
) -> AIConversationDetail:
    return await service.get_conversation(
        user_id=principal.user.id,
        conversation_id=conversation_id,
    )


@router.post(
    "/conversations/{conversation_id}/messages",
    response_model=AIMessageExchange,
    status_code=status.HTTP_201_CREATED,
)
async def send_message(
    conversation_id: UUID,
    body: AIMessageCreate,
    principal: Annotated[Principal, Depends(get_current_principal)],
    service: Annotated[AIService, Depends(get_ai_service)],
) -> AIMessageExchange:
    return await service.send_message(
        user_id=principal.user.id,
        conversation_id=conversation_id,
        preferred_locale=principal.user.preferred_ui_locale,
        body=body,
    )


@router.delete(
    "/conversations/{conversation_id}/messages",
    status_code=status.HTTP_204_NO_CONTENT,
)
async def clear_conversation(
    conversation_id: UUID,
    principal: Annotated[Principal, Depends(get_current_principal)],
    service: Annotated[AIService, Depends(get_ai_service)],
) -> Response:
    await service.clear_conversation(
        user_id=principal.user.id,
        conversation_id=conversation_id,
    )
    return Response(status_code=status.HTTP_204_NO_CONTENT)
