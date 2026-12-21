"""Add PDF OCR status, extracted pages, and background OCR jobs.

Revision ID: 20261202_21
Revises: 20261202_20
"""

from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op
from sqlalchemy.dialects.postgresql import UUID as PostgreSQLUUID

revision: str = "20261202_21"
down_revision: str | None = "20261202_20"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def upgrade() -> None:
    op.add_column(
        "stored_files",
        sa.Column(
            "ocr_status",
            sa.String(length=24),
            nullable=False,
            server_default="not_needed",
        ),
    )
    op.add_column(
        "stored_files",
        sa.Column("ocr_error_detail", sa.String(length=500), nullable=True),
    )
    op.create_check_constraint(
        "ocr_status_allowed",
        "stored_files",
        "ocr_status IN "
        "('not_needed', 'not_requested', 'queued', 'processing', 'completed', 'failed')",
    )
    op.execute("UPDATE stored_files SET ocr_status = 'not_requested' WHERE text_available = false")

    op.create_table(
        "stored_file_ocr_pages",
        sa.Column("id", PostgreSQLUUID(as_uuid=True), primary_key=True),
        sa.Column(
            "stored_file_id",
            PostgreSQLUUID(as_uuid=True),
            sa.ForeignKey("stored_files.id", ondelete="CASCADE"),
            nullable=False,
        ),
        sa.Column("page_number", sa.Integer(), nullable=False),
        sa.Column("text", sa.Text(), nullable=False),
        sa.Column("ocr_version", sa.String(length=64), nullable=False),
        sa.Column(
            "created_at",
            sa.DateTime(timezone=True),
            nullable=False,
            server_default=sa.func.now(),
        ),
        sa.CheckConstraint("page_number > 0", name="page_number_positive"),
        sa.CheckConstraint("length(trim(text)) > 0", name="text_nonempty"),
        sa.UniqueConstraint(
            "stored_file_id",
            "page_number",
            name="uq_stored_file_ocr_pages_file_page",
        ),
    )
    op.create_index(
        "ix_stored_file_ocr_pages_file_page",
        "stored_file_ocr_pages",
        ["stored_file_id", "page_number"],
    )

    op.create_table(
        "ocr_jobs",
        sa.Column("id", PostgreSQLUUID(as_uuid=True), primary_key=True),
        sa.Column(
            "stored_file_id",
            PostgreSQLUUID(as_uuid=True),
            sa.ForeignKey("stored_files.id", ondelete="CASCADE"),
            nullable=False,
        ),
        sa.Column(
            "requested_by_user_id",
            PostgreSQLUUID(as_uuid=True),
            sa.ForeignKey("users.id", ondelete="SET NULL"),
            nullable=True,
        ),
        sa.Column(
            "status",
            sa.String(length=16),
            nullable=False,
            server_default="queued",
        ),
        sa.Column("attempts", sa.Integer(), nullable=False, server_default="0"),
        sa.Column("max_attempts", sa.Integer(), nullable=False, server_default="3"),
        sa.Column(
            "available_at",
            sa.DateTime(timezone=True),
            nullable=False,
            server_default=sa.func.now(),
        ),
        sa.Column("leased_until", sa.DateTime(timezone=True), nullable=True),
        sa.Column("lease_owner", sa.String(length=160), nullable=True),
        sa.Column("last_error_code", sa.String(length=64), nullable=True),
        sa.Column("last_error_detail", sa.String(length=500), nullable=True),
        sa.Column(
            "created_at",
            sa.DateTime(timezone=True),
            nullable=False,
            server_default=sa.func.now(),
        ),
        sa.Column(
            "updated_at",
            sa.DateTime(timezone=True),
            nullable=False,
            server_default=sa.func.now(),
        ),
        sa.CheckConstraint(
            "status IN ('queued', 'processing', 'completed', 'failed')",
            name="status_allowed",
        ),
        sa.CheckConstraint("attempts >= 0 AND max_attempts > 0", name="attempts_valid"),
    )
    op.create_index(
        "ix_ocr_jobs_claim",
        "ocr_jobs",
        ["status", "available_at", "created_at", "id"],
    )
    op.create_index(
        "uq_ocr_jobs_active_file",
        "ocr_jobs",
        ["stored_file_id"],
        unique=True,
        postgresql_where=sa.text("status IN ('queued', 'processing')"),
    )


def downgrade() -> None:
    op.drop_index("uq_ocr_jobs_active_file", table_name="ocr_jobs")
    op.drop_index("ix_ocr_jobs_claim", table_name="ocr_jobs")
    op.drop_table("ocr_jobs")
    op.drop_index("ix_stored_file_ocr_pages_file_page", table_name="stored_file_ocr_pages")
    op.drop_table("stored_file_ocr_pages")
    op.drop_constraint("ocr_status_allowed", "stored_files", type_="check")
    op.drop_column("stored_files", "ocr_error_detail")
    op.drop_column("stored_files", "ocr_status")
