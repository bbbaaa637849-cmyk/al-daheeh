from __future__ import annotations

from datetime import datetime
from uuid import UUID

from sqlalchemy import (
    CheckConstraint,
    DateTime,
    ForeignKey,
    Index,
    Integer,
    String,
    Text,
    UniqueConstraint,
    func,
)
from sqlalchemy.dialects.postgresql import UUID as PostgreSQLUUID
from sqlalchemy.orm import Mapped, mapped_column

from app.db.base import Base


class ReadingProgress(Base):
    __tablename__ = "reading_progress"
    __table_args__ = (
        CheckConstraint("last_page > 0", name="last_page_positive"),
        CheckConstraint("furthest_page > 0", name="furthest_page_positive"),
        UniqueConstraint("user_id", "content_file_id", name="uq_reading_progress_user_file"),
        Index("ix_reading_progress_user_updated", "user_id", "updated_at"),
        Index("ix_reading_progress_updated", "updated_at"),
    )

    id: Mapped[UUID] = mapped_column(PostgreSQLUUID(as_uuid=True), primary_key=True)
    user_id: Mapped[UUID] = mapped_column(
        PostgreSQLUUID(as_uuid=True), ForeignKey("users.id", ondelete="CASCADE")
    )
    content_file_id: Mapped[UUID] = mapped_column(
        PostgreSQLUUID(as_uuid=True), ForeignKey("content_files.id", ondelete="CASCADE")
    )
    last_page: Mapped[int] = mapped_column(Integer)
    furthest_page: Mapped[int] = mapped_column(Integer)
    updated_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), server_default=func.now(), onupdate=func.now()
    )


class PageBookmark(Base):
    __tablename__ = "page_bookmarks"
    __table_args__ = (
        CheckConstraint("page_number > 0", name="page_number_positive"),
        UniqueConstraint(
            "user_id",
            "content_file_id",
            "page_number",
            name="uq_page_bookmarks_user_file_page",
        ),
        Index(
            "ix_page_bookmarks_user_file_page",
            "user_id",
            "content_file_id",
            "page_number",
        ),
    )

    id: Mapped[UUID] = mapped_column(PostgreSQLUUID(as_uuid=True), primary_key=True)
    user_id: Mapped[UUID] = mapped_column(
        PostgreSQLUUID(as_uuid=True), ForeignKey("users.id", ondelete="CASCADE")
    )
    content_file_id: Mapped[UUID] = mapped_column(
        PostgreSQLUUID(as_uuid=True), ForeignKey("content_files.id", ondelete="CASCADE")
    )
    page_number: Mapped[int] = mapped_column(Integer)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), server_default=func.now())


class PersonalNote(Base):
    __tablename__ = "personal_notes"
    __table_args__ = (
        CheckConstraint("length(trim(title)) > 0", name="title_nonempty"),
        CheckConstraint("length(trim(body)) > 0", name="body_nonempty"),
        CheckConstraint(
            "(content_file_id IS NULL AND page_number IS NULL) OR "
            "(content_file_id IS NOT NULL AND page_number > 0 AND content_id IS NOT NULL)",
            name="valid_page_attachment",
        ),
        Index("ix_personal_notes_user_created", "user_id", "created_at", "id"),
        Index("ix_personal_notes_user_content", "user_id", "content_id"),
    )

    id: Mapped[UUID] = mapped_column(PostgreSQLUUID(as_uuid=True), primary_key=True)
    user_id: Mapped[UUID] = mapped_column(
        PostgreSQLUUID(as_uuid=True), ForeignKey("users.id", ondelete="CASCADE"), nullable=False
    )
    content_id: Mapped[UUID | None] = mapped_column(
        PostgreSQLUUID(as_uuid=True), ForeignKey("content_items.id", ondelete="SET NULL")
    )
    content_file_id: Mapped[UUID | None] = mapped_column(
        PostgreSQLUUID(as_uuid=True), ForeignKey("content_files.id", ondelete="CASCADE")
    )
    page_number: Mapped[int | None] = mapped_column(Integer)
    title: Mapped[str] = mapped_column(String(160), nullable=False)
    body: Mapped[str] = mapped_column(Text, nullable=False)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), server_default=func.now())
    updated_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), server_default=func.now())


class ReadingSyncMutation(Base):
    __tablename__ = "reading_sync_mutations"
    __table_args__ = (
        UniqueConstraint(
            "user_id",
            "client_mutation_id",
            name="uq_reading_sync_mutations_user_client",
        ),
        Index("ix_reading_sync_mutations_user_applied", "user_id", "applied_at"),
    )

    id: Mapped[UUID] = mapped_column(PostgreSQLUUID(as_uuid=True), primary_key=True)
    user_id: Mapped[UUID] = mapped_column(
        PostgreSQLUUID(as_uuid=True), ForeignKey("users.id", ondelete="CASCADE"), nullable=False
    )
    content_file_id: Mapped[UUID] = mapped_column(
        PostgreSQLUUID(as_uuid=True),
        ForeignKey("content_files.id", ondelete="CASCADE"),
        nullable=False,
    )
    client_mutation_id: Mapped[UUID] = mapped_column(PostgreSQLUUID(as_uuid=True), nullable=False)
    applied_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), server_default=func.now())
