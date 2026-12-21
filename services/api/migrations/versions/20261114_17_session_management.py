"""Add device sessions and quiz session-family lock metadata.

Revision ID: 20261114_17
Revises: 20261114_16
"""

from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op
from sqlalchemy.dialects import postgresql

revision: str = "20261114_17"
down_revision: str | None = "20261114_16"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def upgrade() -> None:
    op.add_column(
        "auth_sessions",
        sa.Column("installation_id", sa.String(length=128), nullable=True),
    )
    op.add_column("auth_sessions", sa.Column("device_name", sa.String(length=160), nullable=True))
    op.add_column("auth_sessions", sa.Column("platform", sa.String(length=16), nullable=True))
    op.add_column("auth_sessions", sa.Column("os_version", sa.String(length=120), nullable=True))
    op.add_column(
        "auth_sessions", sa.Column("approx_location", sa.String(length=120), nullable=True)
    )
    op.add_column(
        "auth_sessions",
        sa.Column("last_active_at", sa.DateTime(timezone=True), nullable=True),
    )
    op.execute(
        "UPDATE auth_sessions SET installation_id = 'legacy-' || id::text, "
        "device_name = 'Unknown device', platform = 'unknown', "
        "os_version = 'Unknown', last_active_at = created_at"
    )
    for column in (
        "installation_id",
        "device_name",
        "platform",
        "os_version",
        "last_active_at",
    ):
        op.alter_column("auth_sessions", column, nullable=False)
    op.create_check_constraint(
        "platform_allowed",
        "auth_sessions",
        "platform IN ('android', 'ios', 'web', 'windows', 'macos', 'linux', 'unknown')",
    )
    op.create_index(
        "ix_auth_sessions_user_last_active",
        "auth_sessions",
        ["user_id", "last_active_at"],
    )
    op.add_column(
        "quiz_attempts",
        sa.Column("session_family_id", postgresql.UUID(as_uuid=True), nullable=True),
    )


def downgrade() -> None:
    op.drop_column("quiz_attempts", "session_family_id")
    op.drop_index("ix_auth_sessions_user_last_active", table_name="auth_sessions")
    op.drop_constraint("ck_auth_sessions_platform_allowed", "auth_sessions", type_="check")
    op.drop_column("auth_sessions", "last_active_at")
    op.drop_column("auth_sessions", "approx_location")
    op.drop_column("auth_sessions", "os_version")
    op.drop_column("auth_sessions", "platform")
    op.drop_column("auth_sessions", "device_name")
    op.drop_column("auth_sessions", "installation_id")
