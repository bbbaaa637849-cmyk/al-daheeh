"""Add private notes and saved questions.

Revision ID: 20261016_10
Revises: 20261016_09
"""

from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op
from sqlalchemy.dialects import postgresql

revision: str = "20261016_10"
down_revision: str | None = "20261016_09"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def upgrade() -> None:
    op.create_table(
        "personal_notes",
        sa.Column("id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("user_id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("content_id", postgresql.UUID(as_uuid=True), nullable=True),
        sa.Column("content_file_id", postgresql.UUID(as_uuid=True), nullable=True),
        sa.Column("page_number", sa.Integer(), nullable=True),
        sa.Column("title", sa.String(length=160), nullable=False),
        sa.Column("body", sa.Text(), nullable=False),
        sa.Column("created_at", sa.DateTime(timezone=True), server_default=sa.text("now()")),
        sa.Column("updated_at", sa.DateTime(timezone=True), server_default=sa.text("now()")),
        sa.CheckConstraint("length(trim(title)) > 0", name="title_nonempty"),
        sa.CheckConstraint("length(trim(body)) > 0", name="body_nonempty"),
        sa.CheckConstraint(
            "(content_file_id IS NULL AND page_number IS NULL) OR "
            "(content_file_id IS NOT NULL AND page_number > 0 AND content_id IS NOT NULL)",
            name="valid_page_attachment",
        ),
        sa.ForeignKeyConstraint(["user_id"], ["users.id"], ondelete="CASCADE"),
        sa.ForeignKeyConstraint(["content_id"], ["content_items.id"], ondelete="SET NULL"),
        sa.ForeignKeyConstraint(["content_file_id"], ["content_files.id"], ondelete="CASCADE"),
        sa.PrimaryKeyConstraint("id"),
    )
    op.create_index(
        "ix_personal_notes_user_created", "personal_notes", ["user_id", "created_at", "id"]
    )
    op.create_index("ix_personal_notes_user_content", "personal_notes", ["user_id", "content_id"])
    op.create_table(
        "saved_questions",
        sa.Column("id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("user_id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("question_id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("created_at", sa.DateTime(timezone=True), server_default=sa.text("now()")),
        sa.ForeignKeyConstraint(["user_id"], ["users.id"], ondelete="CASCADE"),
        sa.ForeignKeyConstraint(["question_id"], ["questions.id"], ondelete="CASCADE"),
        sa.PrimaryKeyConstraint("id"),
        sa.UniqueConstraint("user_id", "question_id", name="uq_saved_questions_user_question"),
    )
    op.create_index(
        "ix_saved_questions_user_question", "saved_questions", ["user_id", "question_id"]
    )


def downgrade() -> None:
    op.drop_index("ix_saved_questions_user_question", table_name="saved_questions")
    op.drop_table("saved_questions")
    op.drop_index("ix_personal_notes_user_content", table_name="personal_notes")
    op.drop_index("ix_personal_notes_user_created", table_name="personal_notes")
    op.drop_table("personal_notes")
