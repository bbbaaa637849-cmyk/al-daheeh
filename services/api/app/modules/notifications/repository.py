from __future__ import annotations

from datetime import datetime
from uuid import UUID, uuid4

from sqlalchemy import delete, func, select, text, update
from sqlalchemy.dialects.postgresql import insert as pg_insert
from sqlalchemy.ext.asyncio import AsyncSession

from app.modules.notifications.models import (
    NotificationCampaign,
    NotificationGroup,
    NotificationGroupMember,
    UserNotification,
)
from app.modules.catalog.models import GradeLevel
from app.modules.users.models import STUDENT_ROLE_ID, User, UserRole


class NotificationRepository:
    def __init__(self, session: AsyncSession) -> None:
        self._session = session

    async def materialize_due(self, user_id: UUID, *, now: datetime) -> None:
        # Inbox materialization is idempotent under concurrent reads and does not need
        # an always-running scheduler. A future push channel can consume these rows.
        await self._session.execute(
            text(
                """
INSERT INTO user_notifications
 (id, user_id, campaign_id, type, title_en, title_ar, body_en, body_ar, created_at)
SELECT gen_random_uuid(), :user_id, c.id, c.type, c.title_en, c.title_ar,
       c.body_en, c.body_ar, c.scheduled_at
FROM notification_campaigns c
WHERE c.scheduled_at <= :now AND c.cancelled_at IS NULL
  AND EXISTS (
    SELECT 1 FROM users u JOIN user_roles r ON r.user_id = u.id
    WHERE u.id = :user_id AND u.status = 'active' AND r.role_id = :student_role
      AND u.created_at <= c.scheduled_at
  )
  AND (
    c.audience = 'all'
    OR (
      c.audience = 'group'
      AND EXISTS (
        SELECT 1 FROM notification_group_members m
        WHERE m.group_id = c.group_id AND m.user_id = :user_id
      )
    )
    OR (
      c.audience = 'segment'
      AND EXISTS (
        SELECT 1 FROM users su
        WHERE su.id = :user_id
          AND (c.target_education_track IS NULL OR su.education_track = c.target_education_track)
          AND (c.target_stage IS NULL OR su.stage = c.target_stage)
          AND (c.target_grade_level_id IS NULL OR su.grade_level_id = c.target_grade_level_id)
          AND (c.target_stream IS NULL OR su.stream = c.target_stream)
          AND (c.target_academic_year IS NULL OR su.academic_year = c.target_academic_year)
      )
    )
  )
ON CONFLICT (user_id, campaign_id) DO NOTHING
"""
            ),
            {"user_id": user_id, "now": now, "student_role": STUDENT_ROLE_ID},
        )
        await self._session.execute(
            text(
                """
INSERT INTO user_notifications
 (id, user_id, source_key, type, title_en, title_ar, body_en, body_ar, created_at)
SELECT gen_random_uuid(), t.user_id, 'study:' || t.id::text, 'study_reminder',
       'Study reminder', 'تذكير بالمذاكرة',
       'Study task due: ' || t.title, 'مهمة مذاكرة مستحقة: ' || t.title, :now
FROM study_tasks t
WHERE t.user_id = :user_id AND t.status = 'pending'
  AND t.due_date <= CAST(:today AS date)
ON CONFLICT (user_id, source_key) DO NOTHING
"""
            ),
            {"user_id": user_id, "today": now.date(), "now": now},
        )
        await self._session.flush()

    async def list_for_user(
        self, user_id: UUID, *, limit: int, offset: int
    ) -> tuple[list[UserNotification], int]:
        criterion = (UserNotification.user_id == user_id, UserNotification.deleted_at.is_(None))
        total = await self._session.scalar(
            select(func.count(UserNotification.id)).where(*criterion)
        )
        rows = (
            await self._session.scalars(
                select(UserNotification)
                .where(*criterion)
                .order_by(UserNotification.created_at.desc(), UserNotification.id.desc())
                .offset(offset)
                .limit(limit)
            )
        ).all()
        return list(rows), int(total or 0)

    async def unread_count(self, user_id: UUID) -> int:
        count = await self._session.scalar(
            select(func.count(UserNotification.id)).where(
                UserNotification.user_id == user_id,
                UserNotification.deleted_at.is_(None),
                UserNotification.read_at.is_(None),
            )
        )
        return int(count or 0)

    async def mark_read(self, user_id: UUID, notification_id: UUID, *, now: datetime) -> bool:
        result = await self._session.execute(
            update(UserNotification)
            .where(
                UserNotification.id == notification_id,
                UserNotification.user_id == user_id,
                UserNotification.deleted_at.is_(None),
            )
            .values(read_at=func.coalesce(UserNotification.read_at, now))
            .returning(UserNotification.id)
        )
        return result.scalar_one_or_none() is not None

    async def mark_all_read(self, user_id: UUID, *, now: datetime) -> None:
        await self._session.execute(
            update(UserNotification)
            .where(
                UserNotification.user_id == user_id,
                UserNotification.deleted_at.is_(None),
                UserNotification.read_at.is_(None),
            )
            .values(read_at=now)
        )

    async def delete_for_user(self, user_id: UUID, notification_id: UUID, *, now: datetime) -> bool:
        result = await self._session.execute(
            update(UserNotification)
            .where(
                UserNotification.id == notification_id,
                UserNotification.user_id == user_id,
                UserNotification.deleted_at.is_(None),
            )
            .values(deleted_at=now)
            .returning(UserNotification.id)
        )
        return result.scalar_one_or_none() is not None

    async def active_student_count(self, ids: list[UUID]) -> int:
        count = await self._session.scalar(
            select(func.count(User.id))
            .join(UserRole, UserRole.user_id == User.id)
            .where(User.id.in_(ids), User.status == "active", UserRole.role_id == STUDENT_ROLE_ID)
        )
        return int(count or 0)

    async def group(self, group_id: UUID, *, lock: bool = False) -> NotificationGroup | None:
        query = select(NotificationGroup).where(NotificationGroup.id == group_id)
        if lock:
            query = query.with_for_update()
        return (await self._session.scalars(query)).one_or_none()

    async def group_view_members(self, group_id: UUID) -> list[UUID]:
        return list(
            (
                await self._session.scalars(
                    select(NotificationGroupMember.user_id)
                    .where(NotificationGroupMember.group_id == group_id)
                    .order_by(NotificationGroupMember.user_id)
                )
            ).all()
        )

    async def save_group_members(self, group_id: UUID, ids: list[UUID]) -> None:
        await self._session.execute(
            delete(NotificationGroupMember).where(NotificationGroupMember.group_id == group_id)
        )
        self._session.add_all(NotificationGroupMember(group_id=group_id, user_id=id) for id in ids)
        await self._session.flush()

    async def groups(self, *, limit: int, offset: int) -> tuple[list[NotificationGroup], int]:
        total = await self._session.scalar(select(func.count(NotificationGroup.id)))
        rows = (
            await self._session.scalars(
                select(NotificationGroup)
                .order_by(NotificationGroup.created_at.desc(), NotificationGroup.id.desc())
                .offset(offset)
                .limit(limit)
            )
        ).all()
        return list(rows), int(total or 0)

    async def campaigns(self, *, limit: int, offset: int) -> tuple[list[NotificationCampaign], int]:
        total = await self._session.scalar(select(func.count(NotificationCampaign.id)))
        rows = (
            await self._session.scalars(
                select(NotificationCampaign)
                .order_by(NotificationCampaign.created_at.desc(), NotificationCampaign.id.desc())
                .offset(offset)
                .limit(limit)
            )
        ).all()
        return list(rows), int(total or 0)

    async def campaign(
        self, campaign_id: UUID, *, lock: bool = False
    ) -> NotificationCampaign | None:
        query = select(NotificationCampaign).where(NotificationCampaign.id == campaign_id)
        if lock:
            query = query.with_for_update()
        return (await self._session.scalars(query)).one_or_none()

    async def grade_level_exists(self, grade_level_id: UUID) -> bool:
        found = await self._session.scalar(
            select(GradeLevel.id).where(GradeLevel.id == grade_level_id)
        )
        return found is not None

    async def queue_publication(
        self,
        *,
        source_key: str,
        type: str,
        title_en: str,
        title_ar: str | None,
        body_en: str,
        body_ar: str | None,
        now: datetime,
        audience: str = "all",
        target_education_track: str | None = None,
        target_stage: str | None = None,
        target_grade_level_id: UUID | None = None,
        target_stream: str | None = None,
        target_academic_year: str | None = None,
    ) -> None:
        has_segment = any(
            value is not None
            for value in (
                target_education_track,
                target_stage,
                target_grade_level_id,
                target_stream,
                target_academic_year,
            )
        )
        resolved_audience = "segment" if (audience == "segment" and has_segment) else "all"
        await self._session.execute(
            pg_insert(NotificationCampaign)
            .values(
                id=uuid4(),
                source_key=source_key,
                type=type,
                audience=resolved_audience,
                target_education_track=(
                    target_education_track if resolved_audience == "segment" else None
                ),
                target_stage=target_stage if resolved_audience == "segment" else None,
                target_grade_level_id=(
                    target_grade_level_id if resolved_audience == "segment" else None
                ),
                target_stream=target_stream if resolved_audience == "segment" else None,
                target_academic_year=(
                    target_academic_year if resolved_audience == "segment" else None
                ),
                title_en=title_en,
                title_ar=title_ar,
                body_en=body_en,
                body_ar=body_ar,
                scheduled_at=now,
            )
            .on_conflict_do_nothing(index_elements=[NotificationCampaign.source_key])
        )
