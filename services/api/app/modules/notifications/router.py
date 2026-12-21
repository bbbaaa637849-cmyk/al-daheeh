from typing import Annotated
from uuid import UUID

from fastapi import APIRouter, Depends, Query, Response, status
from sqlalchemy.ext.asyncio import AsyncSession

from app.api.dependencies import get_current_principal, get_session, require_admin
from app.modules.auth.entities import Principal
from app.modules.notifications.schemas import (
    NotificationCampaignInput,
    NotificationCampaignPage,
    NotificationCampaignView,
    NotificationGroupInput,
    NotificationGroupPage,
    NotificationGroupView,
    NotificationPage,
    UnreadCount,
)
from app.modules.notifications.service import NotificationService

router = APIRouter(prefix="/me/notifications", tags=["notifications"])
admin_router = APIRouter(prefix="/admin/notifications", tags=["admin notifications"])
group_router = APIRouter(prefix="/admin/notification-groups", tags=["admin notification groups"])
CurrentUser = Annotated[Principal, Depends(get_current_principal)]
AdminUser = Annotated[Principal, Depends(require_admin)]


def get_service(session: Annotated[AsyncSession, Depends(get_session)]) -> NotificationService:
    return NotificationService(session)


Service = Annotated[NotificationService, Depends(get_service)]


@router.get("", response_model=NotificationPage)
async def list_notifications(
    principal: CurrentUser,
    service: Service,
    locale: Annotated[str, Query(pattern="^(en|ar)$")] = "en",
    limit: Annotated[int, Query(ge=1, le=100)] = 25,
    offset: Annotated[int, Query(ge=0, le=10000)] = 0,
) -> NotificationPage:
    return await service.list_for_user(principal.user.id, locale=locale, limit=limit, offset=offset)


@router.get("/unread-count", response_model=UnreadCount)
async def unread_count(principal: CurrentUser, service: Service) -> UnreadCount:
    return await service.unread_count(principal.user.id)


@router.post("/read-all", response_model=UnreadCount)
async def mark_all_read(principal: CurrentUser, service: Service) -> UnreadCount:
    return await service.mark_all_read(principal.user.id)


@router.patch("/{notification_id}/read", status_code=status.HTTP_204_NO_CONTENT)
async def mark_read(notification_id: UUID, principal: CurrentUser, service: Service) -> Response:
    await service.mark_read(principal.user.id, notification_id)
    return Response(status_code=status.HTTP_204_NO_CONTENT)


@router.delete("/{notification_id}", status_code=status.HTTP_204_NO_CONTENT)
async def delete_notification(
    notification_id: UUID, principal: CurrentUser, service: Service
) -> Response:
    await service.delete(principal.user.id, notification_id)
    return Response(status_code=status.HTTP_204_NO_CONTENT)


@group_router.get("", response_model=NotificationGroupPage)
async def list_groups(
    _principal: AdminUser,
    service: Service,
    limit: Annotated[int, Query(ge=1, le=100)] = 25,
    offset: Annotated[int, Query(ge=0, le=10000)] = 0,
) -> NotificationGroupPage:
    return await service.list_groups(limit=limit, offset=offset)


@group_router.post("", response_model=NotificationGroupView, status_code=status.HTTP_201_CREATED)
async def create_group(
    payload: NotificationGroupInput, principal: AdminUser, service: Service
) -> NotificationGroupView:
    return await service.create_group(payload, actor_id=principal.user.id)


@group_router.put("/{group_id}", response_model=NotificationGroupView)
async def update_group(
    group_id: UUID, payload: NotificationGroupInput, _principal: AdminUser, service: Service
) -> NotificationGroupView:
    return await service.update_group(group_id, payload)


@admin_router.get("", response_model=NotificationCampaignPage)
async def list_campaigns(
    _principal: AdminUser,
    service: Service,
    limit: Annotated[int, Query(ge=1, le=100)] = 25,
    offset: Annotated[int, Query(ge=0, le=10000)] = 0,
) -> NotificationCampaignPage:
    return await service.list_campaigns(limit=limit, offset=offset)


@admin_router.post("", response_model=NotificationCampaignView, status_code=status.HTTP_201_CREATED)
async def create_campaign(
    payload: NotificationCampaignInput, principal: AdminUser, service: Service
) -> NotificationCampaignView:
    return await service.create_campaign(payload, actor_id=principal.user.id)


@admin_router.post("/{campaign_id}/cancel", response_model=NotificationCampaignView)
async def cancel_campaign(
    campaign_id: UUID, _principal: AdminUser, service: Service
) -> NotificationCampaignView:
    return await service.cancel_campaign(campaign_id)
