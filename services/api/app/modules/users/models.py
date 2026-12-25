from __future__ import annotations

from datetime import datetime
from uuid import UUID

from sqlalchemy import (
    BigInteger,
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

STUDENT_ROLE_ID = UUID("00000000-0000-0000-0000-000000000001")
ADMIN_ROLE_ID = UUID("00000000-0000-0000-0000-000000000002")


class User(Base):
    __tablename__ = "users"
    __table_args__ = (
        CheckConstraint("status IN ('active', 'disabled')", name="status_allowed"),
        CheckConstraint("preferred_ui_locale IN ('en', 'ar')", name="ui_locale_allowed"),
        CheckConstraint(
            "preferred_content_locale IN ('en', 'ar')",
            name="content_locale_allowed",
        ),
        CheckConstraint(
            "(avatar_storage_key IS NULL AND avatar_mime_type IS NULL "
            "AND avatar_size_bytes IS NULL AND avatar_sha256 IS NULL "
            "AND avatar_updated_at IS NULL) OR "
            "(avatar_storage_key IS NOT NULL AND avatar_mime_type IS NOT NULL "
            "AND avatar_size_bytes > 0 AND avatar_sha256 IS NOT NULL "
            "AND avatar_updated_at IS NOT NULL)",
            name="avatar_metadata_complete",
        ),
        CheckConstraint(
            "education_track IS NULL OR education_track IN "
            "('general', 'languages', 'azhar', 'technical')",
            name="education_track_allowed",
        ),
        CheckConstraint(
            "stage IS NULL OR stage IN ('primary', 'preparatory', 'secondary')",
            name="stage_allowed",
        ),
        CheckConstraint(
            "stream IS NULL OR stream IN "
            "('none', 'scientific', 'literary', 'sci_science', 'sci_math')",
            name="stream_allowed",
        ),
        UniqueConstraint("email", name="uq_users_email"),
        Index("ix_users_email", "email"),
        Index("ix_users_academic_scope", "grade_level_id", "education_track", "stream"),
        Index("ix_users_stage", "stage"),
    )

    id: Mapped[UUID] = mapped_column(PostgreSQLUUID(as_uuid=True), primary_key=True)
    email: Mapped[str] = mapped_column(String(320))
    display_name: Mapped[str] = mapped_column(String(120))
    password_hash: Mapped[str] = mapped_column(Text)
    status: Mapped[str] = mapped_column(String(16), server_default="active")
    preferred_ui_locale: Mapped[str] = mapped_column(String(2), server_default="en")
    preferred_content_locale: Mapped[str] = mapped_column(String(2), server_default="en")
    avatar_storage_key: Mapped[str | None] = mapped_column(Text, nullable=True)
    avatar_mime_type: Mapped[str | None] = mapped_column(String(32), nullable=True)
    avatar_size_bytes: Mapped[int | None] = mapped_column(BigInteger, nullable=True)
    avatar_sha256: Mapped[str | None] = mapped_column(String(64), nullable=True)
    avatar_updated_at: Mapped[datetime | None] = mapped_column(
        DateTime(timezone=True), nullable=True
    )
    education_track: Mapped[str | None] = mapped_column(String(24), nullable=True)
    stage: Mapped[str | None] = mapped_column(String(24), nullable=True)
    grade_level_id: Mapped[UUID | None] = mapped_column(
        PostgreSQLUUID(as_uuid=True),
        ForeignKey("grade_levels.id", ondelete="SET NULL"),
        nullable=True,
    )
    stream: Mapped[str | None] = mapped_column(String(24), nullable=True)
    academic_year: Mapped[str | None] = mapped_column(String(16), nullable=True)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), server_default=func.now())
    updated_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), server_default=func.now())


class Role(Base):
    __tablename__ = "roles"
    __table_args__ = (CheckConstraint("name IN ('student', 'admin')", name="name_allowed"),)

    id: Mapped[UUID] = mapped_column(PostgreSQLUUID(as_uuid=True), primary_key=True)
    name: Mapped[str] = mapped_column(String(32), unique=True)


class UserRole(Base):
    __tablename__ = "user_roles"

    user_id: Mapped[UUID] = mapped_column(
        PostgreSQLUUID(as_uuid=True),
        ForeignKey("users.id", ondelete="CASCADE"),
        primary_key=True,
    )
    role_id: Mapped[UUID] = mapped_column(
        PostgreSQLUUID(as_uuid=True),
        ForeignKey("roles.id", ondelete="RESTRICT"),
        primary_key=True,
    )
    assigned_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), server_default=func.now()
    )


class PrivacyDeletionAudit(Base):
    __tablename__ = "privacy_deletion_audits"
    __table_args__ = (
        CheckConstraint("actor_role IN ('student', 'admin')", name="actor_role_allowed"),
        Index("ix_privacy_deletion_audits_deleted_at", "deleted_at"),
    )

    id: Mapped[UUID] = mapped_column(PostgreSQLUUID(as_uuid=True), primary_key=True)
    user_id_sha256: Mapped[str] = mapped_column(String(64), nullable=False)
    actor_role: Mapped[str] = mapped_column(String(16), nullable=False)
    reason: Mapped[str | None] = mapped_column(String(240))
    deleted_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), server_default=func.now())
