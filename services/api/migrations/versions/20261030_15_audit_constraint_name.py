"""Align the admin audit action constraint with the model naming convention.

Revision ID: 20261030_15
Revises: 20261030_14
"""

from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op

revision: str = "20261030_15"
down_revision: str | None = "20261030_14"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def upgrade() -> None:
    old_name = "ck_admin_audit_events_ck_admin_audit_events_action_allowed"
    current_name = "ck_admin_audit_events_action_allowed"
    names = set(
        op.get_bind()
        .execute(
            sa.text(
                "SELECT conname FROM pg_constraint "
                "WHERE conrelid = 'admin_audit_events'::regclass "
                "AND conname IN (:old_name, :current_name)"
            ),
            {"old_name": old_name, "current_name": current_name},
        )
        .scalars()
    )
    if names == {old_name}:
        op.execute(
            "ALTER TABLE admin_audit_events "
            "RENAME CONSTRAINT ck_admin_audit_events_ck_admin_audit_events_action_allowed "
            "TO ck_admin_audit_events_action_allowed"
        )
    elif names != {current_name}:
        raise RuntimeError("The admin audit action constraint has an unexpected state.")


def downgrade() -> None:
    # Revision 14 produced either name depending on the Alembic naming-convention path.
    # Keep the valid canonical constraint instead of inventing a different prior state.
    pass
