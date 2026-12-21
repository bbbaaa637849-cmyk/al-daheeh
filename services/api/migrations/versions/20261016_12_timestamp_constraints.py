"""Align pre-existing activity timestamp nullability with the ORM.

Revision ID: 20261016_12
Revises: 20261016_11
"""

from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op

revision: str = "20261016_12"
down_revision: str | None = "20261016_11"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None

_COLUMNS = (
    ("personal_notes", "created_at"),
    ("personal_notes", "updated_at"),
    ("saved_questions", "created_at"),
    ("study_tasks", "created_at"),
    ("study_tasks", "updated_at"),
)


def upgrade() -> None:
    # These columns already receive server-generated timestamps. If legacy rows
    # contain NULL, fail rather than inventing an activity time during migration.
    for table, column in _COLUMNS:
        op.alter_column(table, column, existing_type=sa.DateTime(timezone=True), nullable=False)


def downgrade() -> None:
    for table, column in reversed(_COLUMNS):
        op.alter_column(table, column, existing_type=sa.DateTime(timezone=True), nullable=True)
