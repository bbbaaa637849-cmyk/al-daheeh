"""Add the versioned question bank and practice attempts.

Revision ID: 20260913_06
Revises: 20260905_05
Create Date: 2026-09-13
"""

from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op
from sqlalchemy.dialects import postgresql

revision: str = "20260913_06"
down_revision: str | None = "20260905_05"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def upgrade() -> None:
    op.create_table(
        "questions",
        sa.Column("id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("subject_id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("chapter_id", postgresql.UUID(as_uuid=True), nullable=True),
        sa.Column("lesson_id", postgresql.UUID(as_uuid=True), nullable=True),
        sa.Column("status", sa.String(length=16), server_default="draft", nullable=False),
        sa.Column("current_revision_id", postgresql.UUID(as_uuid=True), nullable=True),
        sa.Column("created_by_user_id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column(
            "created_at", sa.DateTime(timezone=True), server_default=sa.func.now(), nullable=False
        ),
        sa.Column(
            "updated_at", sa.DateTime(timezone=True), server_default=sa.func.now(), nullable=False
        ),
        sa.CheckConstraint("status IN ('draft', 'published', 'archived')", name="status_allowed"),
        sa.ForeignKeyConstraint(
            ["subject_id"],
            ["subjects.id"],
            name="fk_questions_subject_id_subjects",
            ondelete="RESTRICT",
        ),
        sa.ForeignKeyConstraint(
            ["chapter_id"],
            ["chapters.id"],
            name="fk_questions_chapter_id_chapters",
            ondelete="RESTRICT",
        ),
        sa.ForeignKeyConstraint(
            ["lesson_id"],
            ["content_items.id"],
            name="fk_questions_lesson_id_content_items",
            ondelete="RESTRICT",
        ),
        sa.ForeignKeyConstraint(
            ["created_by_user_id"],
            ["users.id"],
            name="fk_questions_created_by_user_id_users",
            ondelete="RESTRICT",
        ),
        sa.PrimaryKeyConstraint("id", name="pk_questions"),
    )
    op.create_index("ix_questions_subject_status", "questions", ["subject_id", "status"])
    op.create_index("ix_questions_chapter_status", "questions", ["chapter_id", "status"])
    op.create_index("ix_questions_lesson_status", "questions", ["lesson_id", "status"])

    op.create_table(
        "question_revisions",
        sa.Column("id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("question_id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("version", sa.Integer(), nullable=False),
        sa.Column("difficulty", sa.String(length=16), nullable=False),
        sa.Column("question_type", sa.String(length=24), nullable=False),
        sa.Column("correct_answer", postgresql.JSONB(astext_type=sa.Text()), nullable=False),
        sa.Column("marks", sa.Integer(), nullable=False),
        sa.Column("created_by_user_id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column(
            "created_at", sa.DateTime(timezone=True), server_default=sa.func.now(), nullable=False
        ),
        sa.Column("published_at", sa.DateTime(timezone=True), nullable=True),
        sa.CheckConstraint("version > 0", name="version_positive"),
        sa.CheckConstraint("difficulty IN ('easy', 'medium', 'hard')", name="difficulty_allowed"),
        sa.CheckConstraint(
            "question_type IN ('multiple_choice', 'true_false', 'numerical', 'short_answer')",
            name="question_type_allowed",
        ),
        sa.CheckConstraint("marks > 0 AND marks <= 1000", name="marks_allowed"),
        sa.ForeignKeyConstraint(
            ["question_id"],
            ["questions.id"],
            name="fk_question_revisions_question_id_questions",
            ondelete="CASCADE",
        ),
        sa.ForeignKeyConstraint(
            ["created_by_user_id"],
            ["users.id"],
            name="fk_question_revisions_created_by_user_id_users",
            ondelete="RESTRICT",
        ),
        sa.PrimaryKeyConstraint("id", name="pk_question_revisions"),
        sa.UniqueConstraint(
            "question_id", "version", name="uq_question_revisions_question_version"
        ),
    )
    op.create_index("ix_question_revisions_difficulty", "question_revisions", ["difficulty"])
    op.create_index("ix_question_revisions_type", "question_revisions", ["question_type"])
    op.create_foreign_key(
        "fk_questions_current_revision_id_question_revisions",
        "questions",
        "question_revisions",
        ["current_revision_id"],
        ["id"],
        ondelete="SET NULL",
    )

    op.create_table(
        "question_revision_translations",
        sa.Column("id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("revision_id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("locale", sa.String(length=2), nullable=False),
        sa.Column("question_text", sa.Text(), nullable=False),
        sa.Column("explanation", sa.Text(), nullable=False),
        sa.CheckConstraint("locale IN ('en', 'ar')", name="locale_allowed"),
        sa.ForeignKeyConstraint(
            ["revision_id"],
            ["question_revisions.id"],
            name="fk_question_rev_translations_revision_id_revisions",
            ondelete="CASCADE",
        ),
        sa.PrimaryKeyConstraint("id", name="pk_question_revision_translations"),
        sa.UniqueConstraint(
            "revision_id", "locale", name="uq_question_revision_translations_parent_locale"
        ),
    )

    op.create_table(
        "question_options",
        sa.Column("id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("revision_id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("option_key", sa.String(length=32), nullable=False),
        sa.Column("position", sa.Integer(), nullable=False),
        sa.CheckConstraint("position >= 0 AND position < 10", name="position_allowed"),
        sa.ForeignKeyConstraint(
            ["revision_id"],
            ["question_revisions.id"],
            name="fk_question_options_revision_id_question_revisions",
            ondelete="CASCADE",
        ),
        sa.PrimaryKeyConstraint("id", name="pk_question_options"),
        sa.UniqueConstraint("revision_id", "option_key", name="uq_question_options_revision_key"),
        sa.UniqueConstraint(
            "revision_id", "position", name="uq_question_options_revision_position"
        ),
    )

    op.create_table(
        "question_option_translations",
        sa.Column("id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("option_id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("locale", sa.String(length=2), nullable=False),
        sa.Column("text", sa.Text(), nullable=False),
        sa.CheckConstraint("locale IN ('en', 'ar')", name="locale_allowed"),
        sa.ForeignKeyConstraint(
            ["option_id"],
            ["question_options.id"],
            name="fk_question_option_translations_option_id_question_options",
            ondelete="CASCADE",
        ),
        sa.PrimaryKeyConstraint("id", name="pk_question_option_translations"),
        sa.UniqueConstraint(
            "option_id", "locale", name="uq_question_option_translations_parent_locale"
        ),
    )

    op.create_table(
        "practice_question_attempts",
        sa.Column("id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("question_id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("revision_id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("user_id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("submitted_answer", postgresql.JSONB(astext_type=sa.Text()), nullable=False),
        sa.Column("is_correct", sa.Boolean(), nullable=False),
        sa.Column("awarded_marks", sa.Integer(), nullable=False),
        sa.Column(
            "submitted_at", sa.DateTime(timezone=True), server_default=sa.func.now(), nullable=False
        ),
        sa.CheckConstraint("awarded_marks >= 0", name="awarded_marks_nonnegative"),
        sa.ForeignKeyConstraint(
            ["question_id"],
            ["questions.id"],
            name="fk_practice_question_attempts_question_id_questions",
            ondelete="RESTRICT",
        ),
        sa.ForeignKeyConstraint(
            ["revision_id"],
            ["question_revisions.id"],
            name="fk_practice_question_attempts_revision_id_question_revisions",
            ondelete="RESTRICT",
        ),
        sa.ForeignKeyConstraint(
            ["user_id"],
            ["users.id"],
            name="fk_practice_question_attempts_user_id_users",
            ondelete="CASCADE",
        ),
        sa.PrimaryKeyConstraint("id", name="pk_practice_question_attempts"),
    )
    op.create_index(
        "ix_practice_question_attempts_user_submitted",
        "practice_question_attempts",
        ["user_id", "submitted_at"],
    )
    op.create_index(
        "ix_practice_question_attempts_question",
        "practice_question_attempts",
        ["question_id"],
    )


def downgrade() -> None:
    op.drop_index("ix_practice_question_attempts_question", table_name="practice_question_attempts")
    op.drop_index(
        "ix_practice_question_attempts_user_submitted",
        table_name="practice_question_attempts",
    )
    op.drop_table("practice_question_attempts")
    op.drop_table("question_option_translations")
    op.drop_table("question_options")
    op.drop_table("question_revision_translations")
    op.drop_constraint(
        "fk_questions_current_revision_id_question_revisions",
        "questions",
        type_="foreignkey",
    )
    op.drop_index("ix_question_revisions_type", table_name="question_revisions")
    op.drop_index("ix_question_revisions_difficulty", table_name="question_revisions")
    op.drop_table("question_revisions")
    op.drop_index("ix_questions_lesson_status", table_name="questions")
    op.drop_index("ix_questions_chapter_status", table_name="questions")
    op.drop_index("ix_questions_subject_status", table_name="questions")
    op.drop_table("questions")
