"""Internal notification inbox and scheduled campaigns.

Revision ID: 20261030_14
Revises: 20261023_13
"""

from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op
from sqlalchemy.dialects import postgresql

revision: str = "20261030_14"
down_revision: str | None = "20261023_13"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def upgrade() -> None:
    op.create_table(
        "notification_groups",
        sa.Column("id", postgresql.UUID(as_uuid=True), primary_key=True),
        sa.Column("name", sa.String(120), nullable=False, unique=True),
        sa.Column(
            "created_by",
            postgresql.UUID(as_uuid=True),
            sa.ForeignKey("users.id", ondelete="SET NULL"),
        ),
        sa.Column(
            "created_at", sa.DateTime(timezone=True), server_default=sa.func.now(), nullable=False
        ),
    )
    op.create_table(
        "notification_group_members",
        sa.Column(
            "group_id",
            postgresql.UUID(as_uuid=True),
            sa.ForeignKey("notification_groups.id", ondelete="CASCADE"),
            primary_key=True,
        ),
        sa.Column(
            "user_id",
            postgresql.UUID(as_uuid=True),
            sa.ForeignKey("users.id", ondelete="CASCADE"),
            primary_key=True,
        ),
    )
    op.create_table(
        "notification_campaigns",
        sa.Column("id", postgresql.UUID(as_uuid=True), primary_key=True),
        sa.Column("type", sa.String(32), nullable=False),
        sa.Column("audience", sa.String(8), nullable=False),
        sa.Column(
            "group_id",
            postgresql.UUID(as_uuid=True),
            sa.ForeignKey("notification_groups.id", ondelete="RESTRICT"),
        ),
        sa.Column("source_key", sa.String(120), unique=True),
        sa.Column("title_en", sa.String(160), nullable=False),
        sa.Column("title_ar", sa.String(160)),
        sa.Column("body_en", sa.Text(), nullable=False),
        sa.Column("body_ar", sa.Text()),
        sa.Column("scheduled_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("cancelled_at", sa.DateTime(timezone=True)),
        sa.Column(
            "created_by",
            postgresql.UUID(as_uuid=True),
            sa.ForeignKey("users.id", ondelete="SET NULL"),
        ),
        sa.Column(
            "created_at", sa.DateTime(timezone=True), server_default=sa.func.now(), nullable=False
        ),
        sa.CheckConstraint(
            "type IN ('quiz_reminder', 'new_content', 'system', 'admin_announcement')",
            name=op.f("ck_notification_campaigns_type_allowed"),
        ),
        sa.CheckConstraint(
            "audience IN ('all', 'group')", name=op.f("ck_notification_campaigns_audience_allowed")
        ),
        sa.CheckConstraint(
            "(audience = 'all' AND group_id IS NULL) OR "
            "(audience = 'group' AND group_id IS NOT NULL)",
            name=op.f("ck_notification_campaigns_audience_group_consistent"),
        ),
    )
    op.create_index(
        "ix_notification_campaigns_due", "notification_campaigns", ["scheduled_at", "id"]
    )
    op.create_table(
        "user_notifications",
        sa.Column("id", postgresql.UUID(as_uuid=True), primary_key=True),
        sa.Column(
            "user_id",
            postgresql.UUID(as_uuid=True),
            sa.ForeignKey("users.id", ondelete="CASCADE"),
            nullable=False,
        ),
        sa.Column(
            "campaign_id",
            postgresql.UUID(as_uuid=True),
            sa.ForeignKey("notification_campaigns.id", ondelete="SET NULL"),
        ),
        sa.Column("source_key", sa.String(120)),
        sa.Column("type", sa.String(32), nullable=False),
        sa.Column("title_en", sa.String(160), nullable=False),
        sa.Column("title_ar", sa.String(160)),
        sa.Column("body_en", sa.Text(), nullable=False),
        sa.Column("body_ar", sa.Text()),
        sa.Column("created_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("read_at", sa.DateTime(timezone=True)),
        sa.Column("deleted_at", sa.DateTime(timezone=True)),
        sa.CheckConstraint(
            "type IN ('study_reminder', 'quiz_reminder', 'new_content', "
            "'system', 'admin_announcement')",
            name=op.f("ck_user_notifications_type_allowed"),
        ),
        sa.UniqueConstraint("user_id", "campaign_id", name="uq_user_notifications_campaign"),
        sa.UniqueConstraint("user_id", "source_key", name="uq_user_notifications_source"),
    )
    op.create_index(
        "ix_user_notifications_inbox",
        "user_notifications",
        ["user_id", "deleted_at", "created_at", "id"],
    )
    op.create_index(
        "ix_user_notifications_unread", "user_notifications", ["user_id", "read_at", "deleted_at"]
    )


def downgrade() -> None:
    op.drop_table("user_notifications")
    op.drop_table("notification_campaigns")
    op.drop_table("notification_group_members")
    op.drop_table("notification_groups")
