"""Add admin audit events and recent-activity indexes.

Revision ID: 20261023_13
Revises: 20261016_12
"""

from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op
from sqlalchemy.dialects import postgresql

revision: str = "20261023_13"
down_revision: str | None = "20261016_12"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def upgrade() -> None:
    op.create_table(
        "admin_audit_events",
        sa.Column("id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("actor_id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("action", sa.String(length=6), nullable=False),
        sa.Column("route", sa.String(length=200), nullable=False),
        sa.Column("target_id", postgresql.UUID(as_uuid=True), nullable=True),
        sa.Column("request_id", sa.String(length=100), nullable=False),
        sa.Column(
            "occurred_at", sa.DateTime(timezone=True), server_default=sa.func.now(), nullable=False
        ),
        sa.CheckConstraint(
            "action IN ('POST', 'PUT', 'PATCH', 'DELETE')",
            name=op.f("ck_admin_audit_events_action_allowed"),
        ),
        sa.PrimaryKeyConstraint("id", name="pk_admin_audit_events"),
    )
    op.create_index("ix_admin_audit_events_occurred", "admin_audit_events", ["occurred_at", "id"])
    op.create_index(
        "ix_admin_audit_events_actor_occurred", "admin_audit_events", ["actor_id", "occurred_at"]
    )
    op.create_index("ix_auth_sessions_created_at", "auth_sessions", ["created_at"])
    op.create_index("ix_recent_content_views_last", "recent_content_views", ["last_viewed_at"])
    op.create_index("ix_reading_progress_updated", "reading_progress", ["updated_at"])
    op.create_index(
        "ix_practice_question_attempts_submitted", "practice_question_attempts", ["submitted_at"]
    )
    op.create_index(
        "ix_quiz_attempts_submitted_global",
        "quiz_attempts",
        ["submitted_at"],
        postgresql_where=sa.text("status = 'submitted'"),
    )
    op.create_index("ix_study_sessions_started", "study_sessions", ["started_at"])
    op.create_index(
        "ix_ai_messages_assistant_created",
        "ai_messages",
        ["created_at"],
        postgresql_where=sa.text("role = 'assistant'"),
    )


def downgrade() -> None:
    op.drop_index("ix_ai_messages_assistant_created", table_name="ai_messages")
    op.drop_index("ix_study_sessions_started", table_name="study_sessions")
    op.drop_index("ix_quiz_attempts_submitted_global", table_name="quiz_attempts")
    op.drop_index(
        "ix_practice_question_attempts_submitted", table_name="practice_question_attempts"
    )
    op.drop_index("ix_reading_progress_updated", table_name="reading_progress")
    op.drop_index("ix_recent_content_views_last", table_name="recent_content_views")
    op.drop_index("ix_auth_sessions_created_at", table_name="auth_sessions")
    op.drop_index("ix_admin_audit_events_actor_occurred", table_name="admin_audit_events")
    op.drop_index("ix_admin_audit_events_occurred", table_name="admin_audit_events")
    op.drop_table("admin_audit_events")
