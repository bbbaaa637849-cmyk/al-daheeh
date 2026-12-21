"""Add per-user PDF reading progress and page bookmarks.

Revision ID: 20260827_03
Revises: 20260827_02
Create Date: 2026-08-27
"""

from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op
from sqlalchemy.dialects import postgresql

revision: str = "20260827_03"
down_revision: str | None = "20260827_02"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def upgrade() -> None:
    op.create_table(
        "reading_progress",
        sa.Column("id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("user_id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("content_file_id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("last_page", sa.Integer(), nullable=False),
        sa.Column("furthest_page", sa.Integer(), nullable=False),
        sa.Column(
            "updated_at", sa.DateTime(timezone=True), server_default=sa.func.now(), nullable=False
        ),
        sa.CheckConstraint("last_page > 0", name="last_page_positive"),
        sa.CheckConstraint("furthest_page > 0", name="furthest_page_positive"),
        sa.ForeignKeyConstraint(
            ["user_id"],
            ["users.id"],
            name="fk_reading_progress_user_id_users",
            ondelete="CASCADE",
        ),
        sa.ForeignKeyConstraint(
            ["content_file_id"],
            ["content_files.id"],
            name="fk_reading_progress_content_file_id_content_files",
            ondelete="CASCADE",
        ),
        sa.PrimaryKeyConstraint("id", name="pk_reading_progress"),
        sa.UniqueConstraint("user_id", "content_file_id", name="uq_reading_progress_user_file"),
    )
    op.create_index(
        "ix_reading_progress_user_updated",
        "reading_progress",
        ["user_id", "updated_at"],
        unique=False,
    )
    op.create_table(
        "page_bookmarks",
        sa.Column("id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("user_id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("content_file_id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("page_number", sa.Integer(), nullable=False),
        sa.Column(
            "created_at", sa.DateTime(timezone=True), server_default=sa.func.now(), nullable=False
        ),
        sa.CheckConstraint("page_number > 0", name="page_number_positive"),
        sa.ForeignKeyConstraint(
            ["user_id"],
            ["users.id"],
            name="fk_page_bookmarks_user_id_users",
            ondelete="CASCADE",
        ),
        sa.ForeignKeyConstraint(
            ["content_file_id"],
            ["content_files.id"],
            name="fk_page_bookmarks_content_file_id_content_files",
            ondelete="CASCADE",
        ),
        sa.PrimaryKeyConstraint("id", name="pk_page_bookmarks"),
        sa.UniqueConstraint(
            "user_id",
            "content_file_id",
            "page_number",
            name="uq_page_bookmarks_user_file_page",
        ),
    )
    op.create_index(
        "ix_page_bookmarks_user_file_page",
        "page_bookmarks",
        ["user_id", "content_file_id", "page_number"],
        unique=False,
    )


def downgrade() -> None:
    op.drop_index("ix_page_bookmarks_user_file_page", table_name="page_bookmarks")
    op.drop_table("page_bookmarks")
    op.drop_index("ix_reading_progress_user_updated", table_name="reading_progress")
    op.drop_table("reading_progress")
