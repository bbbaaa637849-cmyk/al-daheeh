"""Add optional units to numerical question revisions.

Revision ID: 20261127_19
Revises: 20261127_18
"""

from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op
from sqlalchemy.dialects.postgresql import JSONB

revision: str = "20261127_19"
down_revision: str | None = "20261127_18"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def upgrade() -> None:
    op.add_column("question_revisions", sa.Column("unit", sa.String(length=32)))
    op.add_column(
        "question_revisions",
        sa.Column(
            "partial_credit_keywords",
            JSONB(),
            nullable=False,
            server_default=sa.text("'[]'::jsonb"),
        ),
    )


def downgrade() -> None:
    op.drop_column("question_revisions", "partial_credit_keywords")
    op.drop_column("question_revisions", "unit")
