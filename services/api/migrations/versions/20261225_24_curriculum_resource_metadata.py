"""Add Egyptian curriculum resource metadata and PDF page-range linking.

Revision ID: 20261225_24
Revises: 20261225_23
"""

from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op

revision: str = "20261225_24"
down_revision: str | None = "20261225_23"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def upgrade() -> None:
    op.add_column("content_items", sa.Column("resource_type", sa.String(length=32), nullable=True))
    op.add_column("content_items", sa.Column("term", sa.String(length=16), nullable=True))
    op.add_column("content_items", sa.Column("academic_year", sa.String(length=16), nullable=True))
    op.add_column(
        "content_items", sa.Column("author_or_source", sa.String(length=160), nullable=True)
    )
    op.create_check_constraint(
        "ck_content_items_resource_type_allowed",
        "content_items",
        "resource_type IS NULL OR resource_type IN ("
        "'ministry_book', 'external_book', 'teacher_notes', 'revision_summary', "
        "'question_bank_pdf', 'past_exam', 'answer_key'"
        ")",
    )
    op.create_check_constraint(
        "ck_content_items_term_allowed",
        "content_items",
        "term IS NULL OR term IN ('term_1', 'term_2', 'full_year')",
    )
    op.create_index(
        "ix_content_items_resource_type_status",
        "content_items",
        ["resource_type", "status"],
    )
    op.create_index("ix_content_items_term", "content_items", ["term"])
    op.create_index("ix_content_items_academic_year", "content_items", ["academic_year"])

    op.add_column("content_files", sa.Column("start_page", sa.Integer(), nullable=True))
    op.add_column("content_files", sa.Column("end_page", sa.Integer(), nullable=True))
    op.add_column("content_files", sa.Column("label", sa.String(length=160), nullable=True))
    op.create_check_constraint(
        "ck_content_files_start_page_positive",
        "content_files",
        "start_page IS NULL OR start_page >= 1",
    )
    op.create_check_constraint(
        "ck_content_files_end_page_positive",
        "content_files",
        "end_page IS NULL OR end_page >= 1",
    )
    op.create_check_constraint(
        "ck_content_files_page_range_valid",
        "content_files",
        "start_page IS NULL OR end_page IS NULL OR end_page >= start_page",
    )


def downgrade() -> None:
    op.drop_constraint("ck_content_files_page_range_valid", "content_files", type_="check")
    op.drop_constraint("ck_content_files_end_page_positive", "content_files", type_="check")
    op.drop_constraint("ck_content_files_start_page_positive", "content_files", type_="check")
    op.drop_column("content_files", "label")
    op.drop_column("content_files", "end_page")
    op.drop_column("content_files", "start_page")

    op.drop_index("ix_content_items_academic_year", table_name="content_items")
    op.drop_index("ix_content_items_term", table_name="content_items")
    op.drop_index("ix_content_items_resource_type_status", table_name="content_items")
    op.drop_constraint("ck_content_items_term_allowed", "content_items", type_="check")
    op.drop_constraint("ck_content_items_resource_type_allowed", "content_items", type_="check")
    op.drop_column("content_items", "author_or_source")
    op.drop_column("content_items", "academic_year")
    op.drop_column("content_items", "term")
    op.drop_column("content_items", "resource_type")
