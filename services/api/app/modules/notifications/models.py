from __future__ import annotations

from datetime import datetime
from uuid import UUID

from sqlalchemy import (
    CheckConstraint,
    DateTime,
    ForeignKey,
    Index,
    String,
    Text,
    UniqueConstraint,
    func,
)
from sqlalchemy.dialects.postgresql import UUID as PostgreSQLUUID
from sqlalchemy.orm import Mapped, mapped_column

from app.db.base import Base


class NotificationGroup(Base):
    __tablename__ = "notification_groups"

    id: Mapped[UUID] = mapped_column(PostgreSQLUUID(as_uuid=True), primary_key=True)
    name: Mapped[str] = mapped_column(String(120), nullable=False, unique=True)
    created_by: Mapped[UUID | None] = mapped_column(
        PostgreSQLUUID(as_uuid=True), ForeignKey("users.id", ondelete="SET NULL")
    )
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), server_default=func.now(), nullable=False
    )


class NotificationGroupMember(Base):
    __tablename__ = "notification_group_members"

    group_id: Mapped[UUID] = mapped_column(
        PostgreSQLUUID(as_uuid=True),
        ForeignKey("notification_groups.id", ondelete="CASCADE"),
        primary_key=True,
    )
    user_id: Mapped[UUID] = mapped_column(
        PostgreSQLUUID(as_uuid=True), ForeignKey("users.id", ondelete="CASCADE"), primary_key=True
    )


class NotificationCampaign(Base):
    __tablename__ = "notification_campaigns"
    __table_args__ = (
        CheckConstraint(
            "type IN ('quiz_reminder', 'new_content', 'system', 'admin_announcement')",
            name="type_allowed",
        ),
        CheckConstraint("audience IN ('all', 'group')", name="audience_allowed"),
        CheckConstraint(
            "(audience = 'all' AND group_id IS NULL) OR "
            "(audience = 'group' AND group_id IS NOT NULL)",
            name="audience_group_consistent",
        ),
        Index("ix_notification_campaigns_due", "scheduled_at", "id"),
    )

    id: Mapped[UUID] = mapped_column(PostgreSQLUUID(as_uuid=True), primary_key=True)
    type: Mapped[str] = mapped_column(String(32), nullable=False)
    audience: Mapped[str] = mapped_column(String(8), nullable=False)
    group_id: Mapped[UUID | None] = mapped_column(
        PostgreSQLUUID(as_uuid=True), ForeignKey("notification_groups.id", ondelete="RESTRICT")
    )
    source_key: Mapped[str | None] = mapped_column(String(120), unique=True)
    title_en: Mapped[str] = mapped_column(String(160), nullable=False)
    title_ar: Mapped[str | None] = mapped_column(String(160))
    body_en: Mapped[str] = mapped_column(Text, nullable=False)
    body_ar: Mapped[str | None] = mapped_column(Text)
    scheduled_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), nullable=False)
    cancelled_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True))
    created_by: Mapped[UUID | None] = mapped_column(
        PostgreSQLUUID(as_uuid=True), ForeignKey("users.id", ondelete="SET NULL")
    )
    created_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), server_default=func.now(), nullable=False
    )


class UserNotification(Base):
    __tablename__ = "user_notifications"
    __table_args__ = (
        CheckConstraint(
            "type IN ('study_reminder', 'quiz_reminder', 'new_content', "
            "'system', 'admin_announcement')",
            name="type_allowed",
        ),
        UniqueConstraint("user_id", "campaign_id", name="uq_user_notifications_campaign"),
        UniqueConstraint("user_id", "source_key", name="uq_user_notifications_source"),
        Index("ix_user_notifications_inbox", "user_id", "deleted_at", "created_at", "id"),
        Index("ix_user_notifications_unread", "user_id", "read_at", "deleted_at"),
    )

    id: Mapped[UUID] = mapped_column(PostgreSQLUUID(as_uuid=True), primary_key=True)
    user_id: Mapped[UUID] = mapped_column(
        PostgreSQLUUID(as_uuid=True), ForeignKey("users.id", ondelete="CASCADE"), nullable=False
    )
    campaign_id: Mapped[UUID | None] = mapped_column(
        PostgreSQLUUID(as_uuid=True), ForeignKey("notification_campaigns.id", ondelete="SET NULL")
    )
    source_key: Mapped[str | None] = mapped_column(String(120))
    type: Mapped[str] = mapped_column(String(32), nullable=False)
    title_en: Mapped[str] = mapped_column(String(160), nullable=False)
    title_ar: Mapped[str | None] = mapped_column(String(160))
    body_en: Mapped[str] = mapped_column(Text, nullable=False)
    body_ar: Mapped[str | None] = mapped_column(Text)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), nullable=False)
    read_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True))
    deleted_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True))
