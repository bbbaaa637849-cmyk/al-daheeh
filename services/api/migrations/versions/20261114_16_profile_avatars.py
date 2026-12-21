"""Add protected student profile avatar metadata.

Revision ID: 20261114_16
Revises: 20261030_15
"""

from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op

revision: str = "20261114_16"
down_revision: str | None = "20261030_15"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def upgrade() -> None:
    op.add_column("users", sa.Column("avatar_storage_key", sa.Text(), nullable=True))
    op.add_column("users", sa.Column("avatar_mime_type", sa.String(length=32), nullable=True))
    op.add_column("users", sa.Column("avatar_size_bytes", sa.BigInteger(), nullable=True))
    op.add_column("users", sa.Column("avatar_sha256", sa.String(length=64), nullable=True))
    op.add_column(
        "users", sa.Column("avatar_updated_at", sa.DateTime(timezone=True), nullable=True)
    )
    op.create_check_constraint(
        "avatar_metadata_complete",
        "users",
        "(avatar_storage_key IS NULL AND avatar_mime_type IS NULL "
        "AND avatar_size_bytes IS NULL AND avatar_sha256 IS NULL "
        "AND avatar_updated_at IS NULL) OR "
        "(avatar_storage_key IS NOT NULL AND avatar_mime_type IS NOT NULL "
        "AND avatar_size_bytes > 0 AND avatar_sha256 IS NOT NULL "
        "AND avatar_updated_at IS NOT NULL)",
    )


def downgrade() -> None:
    op.drop_constraint("ck_users_avatar_metadata_complete", "users", type_="check")
    op.drop_column("users", "avatar_updated_at")
    op.drop_column("users", "avatar_sha256")
    op.drop_column("users", "avatar_size_bytes")
    op.drop_column("users", "avatar_mime_type")
    op.drop_column("users", "avatar_storage_key")
