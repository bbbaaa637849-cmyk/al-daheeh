"""Add private study tasks and measured study sessions.

Revision ID: 20261016_09
Revises: 20261016_08
Create Date: 2026-10-16
"""

from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op
from sqlalchemy.dialects import postgresql

revision: str = "20261016_09"
down_revision: str | None = "20261016_08"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def upgrade() -> None:
    op.create_table(
        "study_tasks",
        sa.Column("id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("user_id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("title", sa.String(length=160), nullable=False),
        sa.Column("notes", sa.Text(), nullable=True),
        sa.Column("subject_id", postgresql.UUID(as_uuid=True), nullable=True),
        sa.Column("chapter_id", postgresql.UUID(as_uuid=True), nullable=True),
        sa.Column("priority", sa.String(length=12), nullable=False),
        sa.Column("estimated_minutes", sa.Integer(), nullable=False),
        sa.Column("due_date", sa.Date(), nullable=False),
        sa.Column("status", sa.String(length=12), nullable=False),
        sa.Column("completed_at", sa.DateTime(timezone=True), nullable=True),
        sa.Column("created_at", sa.DateTime(timezone=True), server_default=sa.text("now()")),
        sa.Column("updated_at", sa.DateTime(timezone=True), server_default=sa.text("now()")),
        sa.CheckConstraint("priority IN ('low', 'normal', 'high')", name="priority_allowed"),
        sa.CheckConstraint("status IN ('pending', 'completed')", name="status_allowed"),
        sa.CheckConstraint("estimated_minutes BETWEEN 5 AND 480", name="estimate_range"),
        sa.CheckConstraint(
            "chapter_id IS NULL OR subject_id IS NOT NULL", name="chapter_needs_subject"
        ),
        sa.ForeignKeyConstraint(["user_id"], ["users.id"], ondelete="CASCADE"),
        sa.ForeignKeyConstraint(["subject_id"], ["subjects.id"], ondelete="RESTRICT"),
        sa.ForeignKeyConstraint(["chapter_id"], ["chapters.id"], ondelete="RESTRICT"),
        sa.PrimaryKeyConstraint("id"),
    )
    op.create_index("ix_study_tasks_user_due", "study_tasks", ["user_id", "due_date", "id"])
    op.create_index(
        "ix_study_tasks_user_status_due", "study_tasks", ["user_id", "status", "due_date"]
    )
    op.create_table(
        "study_sessions",
        sa.Column("id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("user_id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("task_id", postgresql.UUID(as_uuid=True), nullable=True),
        sa.Column("started_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("ended_at", sa.DateTime(timezone=True), nullable=True),
        sa.CheckConstraint("ended_at IS NULL OR ended_at >= started_at", name="valid_interval"),
        sa.ForeignKeyConstraint(["user_id"], ["users.id"], ondelete="CASCADE"),
        sa.ForeignKeyConstraint(["task_id"], ["study_tasks.id"], ondelete="SET NULL"),
        sa.PrimaryKeyConstraint("id"),
    )
    op.create_index("ix_study_sessions_user_started", "study_sessions", ["user_id", "started_at"])
    op.create_index(
        "uq_study_sessions_one_active",
        "study_sessions",
        ["user_id"],
        unique=True,
        postgresql_where=sa.text("ended_at IS NULL"),
    )


def downgrade() -> None:
    op.drop_index("uq_study_sessions_one_active", table_name="study_sessions")
    op.drop_index("ix_study_sessions_user_started", table_name="study_sessions")
    op.drop_table("study_sessions")
    op.drop_index("ix_study_tasks_user_status_due", table_name="study_tasks")
    op.drop_index("ix_study_tasks_user_due", table_name="study_tasks")
    op.drop_table("study_tasks")
