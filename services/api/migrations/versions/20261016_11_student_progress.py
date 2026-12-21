"""Student lesson completions and progress query indexes.

Revision ID: 20261016_11
Revises: 20261016_10
"""

from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op
from sqlalchemy.dialects import postgresql

revision: str = "20261016_11"
down_revision: str | None = "20261016_10"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def upgrade() -> None:
    op.create_table(
        "lesson_completions",
        sa.Column("id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("user_id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("content_id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column(
            "completed_at",
            sa.DateTime(timezone=True),
            nullable=False,
            server_default=sa.text("now()"),
        ),
        sa.ForeignKeyConstraint(["user_id"], ["users.id"], ondelete="CASCADE"),
        sa.ForeignKeyConstraint(["content_id"], ["content_items.id"], ondelete="CASCADE"),
        sa.PrimaryKeyConstraint("id"),
        sa.UniqueConstraint("user_id", "content_id", name="uq_lesson_completions_user_content"),
    )
    op.create_index(
        "ix_lesson_completions_user_completed", "lesson_completions", ["user_id", "completed_at"]
    )
    op.create_index(
        "ix_quiz_attempts_user_submitted",
        "quiz_attempts",
        ["user_id", "submitted_at"],
        postgresql_where=sa.text("status = 'submitted'"),
    )
    op.create_index(
        "ix_study_sessions_user_ended",
        "study_sessions",
        ["user_id", "ended_at"],
        postgresql_where=sa.text("ended_at IS NOT NULL"),
    )
    op.create_index(
        "ix_ai_messages_assistant_conversation",
        "ai_messages",
        ["conversation_id"],
        postgresql_where=sa.text("role = 'assistant'"),
    )


def downgrade() -> None:
    op.drop_index("ix_ai_messages_assistant_conversation", table_name="ai_messages")
    op.drop_index("ix_study_sessions_user_ended", table_name="study_sessions")
    op.drop_index("ix_quiz_attempts_user_submitted", table_name="quiz_attempts")
    op.drop_index("ix_lesson_completions_user_completed", table_name="lesson_completions")
    op.drop_table("lesson_completions")
