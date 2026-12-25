from __future__ import annotations

from datetime import UTC, datetime, timedelta
from uuid import UUID, uuid4

from sqlalchemy.exc import IntegrityError
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.errors import ConflictError, InvalidRequestError, NotFoundError
from app.modules.notifications.models import (
    NotificationCampaign,
    NotificationGroup,
    UserNotification,
)
from app.modules.notifications.repository import NotificationRepository
from app.modules.notifications.schemas import (
    NotificationCampaignInput,
    NotificationCampaignPage,
    NotificationCampaignView,
    NotificationGroupInput,
    NotificationGroupPage,
    NotificationGroupView,
    NotificationPage,
    NotificationView,
    UnreadCount,
)


class NotificationService:
    def __init__(self, session: AsyncSession) -> None:
        self._session = session
        self._repository = NotificationRepository(session)

    async def list_for_user(
        self, user_id: UUID, *, locale: str, limit: int, offset: int
    ) -> NotificationPage:
        await self._repository.materialize_due(user_id, now=datetime.now(UTC))
        items, total = await self._repository.list_for_user(user_id, limit=limit, offset=offset)
        unread = await self._repository.unread_count(user_id)
        await self._session.commit()
        return NotificationPage(
            items=[_notification_view(item, locale) for item in items],
            total=total,
            unread_count=unread,
            limit=limit,
            offset=offset,
        )

    async def unread_count(self, user_id: UUID) -> UnreadCount:
        await self._repository.materialize_due(user_id, now=datetime.now(UTC))
        count = await self._repository.unread_count(user_id)
        await self._session.commit()
        return UnreadCount(unread_count=count)

    async def mark_read(self, user_id: UUID, notification_id: UUID) -> None:
        if not await self._repository.mark_read(user_id, notification_id, now=datetime.now(UTC)):
            raise NotFoundError("Notification not found.")
        await self._session.commit()

    async def mark_all_read(self, user_id: UUID) -> UnreadCount:
        now = datetime.now(UTC)
        await self._repository.materialize_due(user_id, now=now)
        await self._repository.mark_all_read(user_id, now=now)
        await self._session.commit()
        return UnreadCount(unread_count=0)

    async def delete(self, user_id: UUID, notification_id: UUID) -> None:
        if not await self._repository.delete_for_user(
            user_id, notification_id, now=datetime.now(UTC)
        ):
            raise NotFoundError("Notification not found.")
        await self._session.commit()

    async def list_groups(self, *, limit: int, offset: int) -> NotificationGroupPage:
        rows, total = await self._repository.groups(limit=limit, offset=offset)
        return NotificationGroupPage(
            items=[await self._group_view(row) for row in rows],
            total=total,
            limit=limit,
            offset=offset,
        )

    async def create_group(
        self, payload: NotificationGroupInput, *, actor_id: UUID
    ) -> NotificationGroupView:
        await self._validate_members(payload.member_ids)
        group = NotificationGroup(id=uuid4(), name=payload.name, created_by=actor_id)
        try:
            self._session.add(group)
            await self._session.flush()
            await self._repository.save_group_members(group.id, payload.member_ids)
            await self._session.refresh(group)
            result = await self._group_view(group)
            await self._session.commit()
            return result
        except IntegrityError as error:
            await self._session.rollback()
            raise ConflictError(
                code="group_name_exists", detail="A group with this name exists."
            ) from error

    async def update_group(
        self, group_id: UUID, payload: NotificationGroupInput
    ) -> NotificationGroupView:
        group = await self._repository.group(group_id, lock=True)
        if group is None:
            raise NotFoundError("Notification group not found.")
        await self._validate_members(payload.member_ids)
        try:
            group.name = payload.name
            await self._repository.save_group_members(group.id, payload.member_ids)
            result = await self._group_view(group)
            await self._session.commit()
            return result
        except IntegrityError as error:
            await self._session.rollback()
            raise ConflictError(
                code="group_name_exists", detail="A group with this name exists."
            ) from error

    async def _validate_members(self, ids: list[UUID]) -> None:
        if await self._repository.active_student_count(ids) != len(ids):
            raise InvalidRequestError(
                code="invalid_group_members", detail="All group members must be active students."
            )

    async def _group_view(self, group: NotificationGroup) -> NotificationGroupView:
        return NotificationGroupView(
            id=group.id,
            name=group.name,
            member_ids=await self._repository.group_view_members(group.id),
            created_at=group.created_at,
        )

    async def list_campaigns(self, *, limit: int, offset: int) -> NotificationCampaignPage:
        rows, total = await self._repository.campaigns(limit=limit, offset=offset)
        return NotificationCampaignPage(
            items=[NotificationCampaignView.model_validate(row) for row in rows],
            total=total,
            limit=limit,
            offset=offset,
        )

    async def create_campaign(
        self, payload: NotificationCampaignInput, *, actor_id: UUID
    ) -> NotificationCampaignView:
        now = datetime.now(UTC)
        schedule = payload.scheduled_at.astimezone(UTC)
        if schedule < now - timedelta(minutes=5) or schedule > now + timedelta(days=365):
            raise InvalidRequestError(
                code="invalid_notification_schedule",
                detail="Schedule a notification now or within the next 365 days.",
            )
        if payload.group_id is not None and await self._repository.group(payload.group_id) is None:
            raise InvalidRequestError(
                code="invalid_group", detail="The target group does not exist."
            )
        if (
            payload.target_grade_level_id is not None
            and not await self._repository.grade_level_exists(payload.target_grade_level_id)
        ):
            raise InvalidRequestError(
                code="invalid_grade_level",
                detail="The target grade level does not exist.",
            )
        campaign = NotificationCampaign(
            id=uuid4(),
            type=payload.type,
            audience=payload.audience,
            group_id=payload.group_id,
            target_education_track=payload.target_education_track,
            target_stage=payload.target_stage,
            target_grade_level_id=payload.target_grade_level_id,
            target_stream=payload.target_stream,
            target_academic_year=payload.target_academic_year,
            title_en=payload.title_en or payload.title_ar or "",
            title_ar=payload.title_ar,
            body_en=payload.body_en or payload.body_ar or "",
            body_ar=payload.body_ar,
            scheduled_at=schedule,
            created_by=actor_id,
        )
        self._session.add(campaign)
        await self._session.flush()
        await self._session.refresh(campaign)
        result = NotificationCampaignView.model_validate(campaign)
        await self._session.commit()
        return result

    async def cancel_campaign(self, campaign_id: UUID) -> NotificationCampaignView:
        campaign = await self._repository.campaign(campaign_id, lock=True)
        if campaign is None:
            raise NotFoundError("Notification campaign not found.")
        if campaign.cancelled_at is None:
            if campaign.scheduled_at <= datetime.now(UTC):
                raise ConflictError(
                    code="notification_already_due",
                    detail="A due notification cannot be recalled from students' inboxes.",
                )
            campaign.cancelled_at = datetime.now(UTC)
        await self._session.commit()
        return NotificationCampaignView.model_validate(campaign)


def _notification_view(item: UserNotification, locale: str) -> NotificationView:
    return NotificationView(
        id=item.id,
        type=item.type,
        title=(item.title_ar or item.title_en) if locale == "ar" else item.title_en,
        body=(item.body_ar or item.body_en) if locale == "ar" else item.body_en,
        created_at=item.created_at,
        read_at=item.read_at,
    )


async def queue_publication_notification(
    session: AsyncSession,
    *,
    source_key: str,
    type: str,
    title_en: str,
    title_ar: str | None,
    body_en: str,
    body_ar: str | None,
    audience: str = "all",
    target_education_track: str | None = None,
    target_stage: str | None = None,
    target_grade_level_id: UUID | None = None,
    target_stream: str | None = None,
    target_academic_year: str | None = None,
) -> None:
    """Transaction-bound internal delivery; a push adapter can consume the inbox later."""
    await NotificationRepository(session).queue_publication(
        source_key=source_key,
        type=type,
        title_en=title_en,
        title_ar=title_ar,
        body_en=body_en,
        body_ar=body_ar,
        now=datetime.now(UTC),
        audience=audience,
        target_education_track=target_education_track,
        target_stage=target_stage,
        target_grade_level_id=target_grade_level_id,
        target_stream=target_stream,
        target_academic_year=target_academic_year,
    )
