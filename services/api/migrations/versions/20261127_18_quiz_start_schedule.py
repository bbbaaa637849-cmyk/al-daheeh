"""Add an optional, revisioned quiz start time.

Revision ID: 20261127_18
Revises: 20261114_17
"""

from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op

revision: str = "20261127_18"
down_revision: str | None = "20261114_17"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def upgrade() -> None:
    op.add_column(
        "quiz_revisions",
        sa.Column("starts_at", sa.DateTime(timezone=True), nullable=True),
    )


def downgrade() -> None:
    op.drop_column("quiz_revisions", "starts_at")
