"""Add shared auth rate limit events and privacy deletion audit tables.

Revision ID: 20261202_22
Revises: 20261202_21
"""

from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op
from sqlalchemy.dialects.postgresql import UUID as PostgreSQLUUID

revision: str = "20261202_22"
down_revision: str | None = "20261202_21"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def upgrade() -> None:
    op.create_table(
        "auth_rate_limit_events",
        sa.Column("id", PostgreSQLUUID(as_uuid=True), primary_key=True),
        sa.Column("client_key", sa.String(length=128), nullable=False),
        sa.Column("route_bucket", sa.String(length=160), nullable=False),
        sa.Column(
            "created_at",
            sa.DateTime(timezone=True),
            nullable=False,
            server_default=sa.func.now(),
        ),
        sa.CheckConstraint("length(trim(client_key)) > 0", name="client_key_nonempty"),
        sa.CheckConstraint("length(trim(route_bucket)) > 0", name="route_bucket_nonempty"),
    )
    op.create_index(
        "ix_auth_rate_limit_events_lookup",
        "auth_rate_limit_events",
        ["client_key", "route_bucket", "created_at"],
    )
    op.create_index(
        "ix_auth_rate_limit_events_created",
        "auth_rate_limit_events",
        ["created_at"],
    )

    op.create_table(
        "privacy_deletion_audits",
        sa.Column("id", PostgreSQLUUID(as_uuid=True), primary_key=True),
        sa.Column("user_id_sha256", sa.String(length=64), nullable=False),
        sa.Column("actor_role", sa.String(length=16), nullable=False),
        sa.Column("reason", sa.String(length=240), nullable=True),
        sa.Column(
            "deleted_at",
            sa.DateTime(timezone=True),
            nullable=False,
            server_default=sa.func.now(),
        ),
        sa.CheckConstraint("actor_role IN ('student', 'admin')", name="actor_role_allowed"),
    )
    op.create_index(
        "ix_privacy_deletion_audits_deleted_at",
        "privacy_deletion_audits",
        ["deleted_at"],
    )


def downgrade() -> None:
    op.drop_index("ix_privacy_deletion_audits_deleted_at", table_name="privacy_deletion_audits")
    op.drop_table("privacy_deletion_audits")
    op.drop_index("ix_auth_rate_limit_events_created", table_name="auth_rate_limit_events")
    op.drop_index("ix_auth_rate_limit_events_lookup", table_name="auth_rate_limit_events")
    op.drop_table("auth_rate_limit_events")
