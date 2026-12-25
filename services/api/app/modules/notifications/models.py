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
        CheckConstraint("audience IN ('all', 'group', 'segment')", name="audience_allowed"),
        CheckConstraint(
            "target_education_track IS NULL OR target_education_track IN "
            "('general', 'languages', 'azhar', 'technical')",
            name="target_education_track_allowed",
        ),
        CheckConstraint(
            "target_stage IS NULL OR target_stage IN ('primary', 'preparatory', 'secondary')",
            name="target_stage_allowed",
        ),
        CheckConstraint(
            "target_stream IS NULL OR target_stream IN "
            "('none', 'scientific', 'literary', 'sci_science', 'sci_math')",
            name="target_stream_allowed",
        ),
        CheckConstraint(
            "("
            "audience = 'all' AND group_id IS NULL "
            "AND target_education_track IS NULL AND target_stage IS NULL "
            "AND target_grade_level_id IS NULL AND target_stream IS NULL "
            "AND target_academic_year IS NULL"
            ") OR ("
            "audience = 'group' AND group_id IS NOT NULL "
            "AND target_education_track IS NULL AND target_stage IS NULL "
            "AND target_grade_level_id IS NULL AND target_stream IS NULL "
            "AND target_academic_year IS NULL"
            ") OR ("
            "audience = 'segment' AND group_id IS NULL AND ("
            "target_education_track IS NOT NULL OR target_stage IS NOT NULL "
            "OR target_grade_level_id IS NOT NULL OR target_stream IS NOT NULL "
            "OR target_academic_year IS NOT NULL"
            ")"
            ")",
            name="audience_group_consistent",
        ),
        Index("ix_notification_campaigns_due", "scheduled_at", "id"),
        Index(
            "ix_notification_campaigns_segment",
            "target_stage",
            "target_grade_level_id",
            "target_education_track",
            "target_stream",
        ),
    )

    id: Mapped[UUID] = mapped_column(PostgreSQLUUID(as_uuid=True), primary_key=True)
    type: Mapped[str] = mapped_column(String(32), nullable=False)
    audience: Mapped[str] = mapped_column(String(16), nullable=False)
    group_id: Mapped[UUID | None] = mapped_column(
        PostgreSQLUUID(as_uuid=True), ForeignKey("notification_groups.id", ondelete="RESTRICT")
    )
    target_education_track: Mapped[str | None] = mapped_column(String(24))
    target_stage: Mapped[str | None] = mapped_column(String(24))
    target_grade_level_id: Mapped[UUID | None] = mapped_column(
        PostgreSQLUUID(as_uuid=True), ForeignKey("grade_levels.id", ondelete="SET NULL")
    )
    target_stream: Mapped[str | None] = mapped_column(String(24))
    target_academic_year: Mapped[str | None] = mapped_column(String(16))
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
