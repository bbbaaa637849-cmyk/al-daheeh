"""Add idempotent offline reading sync mutations table.

Revision ID: 20261202_20
Revises: 20261127_19
"""

from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op
from sqlalchemy.dialects.postgresql import UUID as PostgreSQLUUID

revision: str = "20261202_20"
down_revision: str | None = "20261127_19"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def upgrade() -> None:
    op.create_table(
        "reading_sync_mutations",
        sa.Column("id", PostgreSQLUUID(as_uuid=True), primary_key=True),
        sa.Column(
            "user_id",
            PostgreSQLUUID(as_uuid=True),
            sa.ForeignKey("users.id", ondelete="CASCADE"),
            nullable=False,
        ),
        sa.Column(
            "content_file_id",
            PostgreSQLUUID(as_uuid=True),
            sa.ForeignKey("content_files.id", ondelete="CASCADE"),
            nullable=False,
        ),
        sa.Column("client_mutation_id", PostgreSQLUUID(as_uuid=True), nullable=False),
        sa.Column(
            "applied_at",
            sa.DateTime(timezone=True),
            nullable=False,
            server_default=sa.func.now(),
        ),
        sa.UniqueConstraint(
            "user_id",
            "client_mutation_id",
            name="uq_reading_sync_mutations_user_client",
        ),
    )
    op.create_index(
        "ix_reading_sync_mutations_user_applied",
        "reading_sync_mutations",
        ["user_id", "applied_at"],
    )


def downgrade() -> None:
    op.drop_index("ix_reading_sync_mutations_user_applied", table_name="reading_sync_mutations")
    op.drop_table("reading_sync_mutations")
