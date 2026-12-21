"""Add versioned quizzes and server-scored timed attempts.

Revision ID: 20260914_07
Revises: 20260913_06
Create Date: 2026-09-14
"""

from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op
from sqlalchemy.dialects import postgresql

revision: str = "20260914_07"
down_revision: str | None = "20260913_06"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def upgrade() -> None:
    op.create_table(
        "quizzes",
        sa.Column("id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("subject_id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("chapter_id", postgresql.UUID(as_uuid=True), nullable=True),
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
            name="fk_quizzes_subject_id_subjects",
            ondelete="RESTRICT",
        ),
        sa.ForeignKeyConstraint(
            ["chapter_id"],
            ["chapters.id"],
            name="fk_quizzes_chapter_id_chapters",
            ondelete="RESTRICT",
        ),
        sa.ForeignKeyConstraint(
            ["created_by_user_id"],
            ["users.id"],
            name="fk_quizzes_created_by_user_id_users",
            ondelete="RESTRICT",
        ),
        sa.PrimaryKeyConstraint("id", name="pk_quizzes"),
    )
    op.create_index("ix_quizzes_subject_status", "quizzes", ["subject_id", "status"])
    op.create_index("ix_quizzes_chapter_status", "quizzes", ["chapter_id", "status"])

    op.create_table(
        "quiz_revisions",
        sa.Column("id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("quiz_id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("version", sa.Integer(), nullable=False),
        sa.Column("time_limit_minutes", sa.Integer(), nullable=False),
        sa.Column("number_of_questions", sa.Integer(), nullable=False),
        sa.Column("randomize_questions", sa.Boolean(), nullable=False),
        sa.Column("randomize_options", sa.Boolean(), nullable=False),
        sa.Column("passing_score_percentage", sa.Integer(), nullable=False),
        sa.Column("created_by_user_id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column(
            "created_at", sa.DateTime(timezone=True), server_default=sa.func.now(), nullable=False
        ),
        sa.Column("published_at", sa.DateTime(timezone=True), nullable=True),
        sa.CheckConstraint("version > 0", name="version_positive"),
        sa.CheckConstraint(
            "time_limit_minutes > 0 AND time_limit_minutes <= 480",
            name="time_limit_allowed",
        ),
        sa.CheckConstraint(
            "number_of_questions > 0 AND number_of_questions <= 200",
            name="question_count_allowed",
        ),
        sa.CheckConstraint(
            "passing_score_percentage >= 0 AND passing_score_percentage <= 100",
            name="passing_score_allowed",
        ),
        sa.ForeignKeyConstraint(
            ["quiz_id"],
            ["quizzes.id"],
            name="fk_quiz_revisions_quiz_id_quizzes",
            ondelete="CASCADE",
        ),
        sa.ForeignKeyConstraint(
            ["created_by_user_id"],
            ["users.id"],
            name="fk_quiz_revisions_created_by_user_id_users",
            ondelete="RESTRICT",
        ),
        sa.PrimaryKeyConstraint("id", name="pk_quiz_revisions"),
        sa.UniqueConstraint("quiz_id", "version", name="uq_quiz_revisions_quiz_version"),
    )
    op.create_foreign_key(
        "fk_quizzes_current_revision_id_quiz_revisions",
        "quizzes",
        "quiz_revisions",
        ["current_revision_id"],
        ["id"],
        ondelete="SET NULL",
    )

    op.create_table(
        "quiz_revision_translations",
        sa.Column("id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("revision_id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("locale", sa.String(length=2), nullable=False),
        sa.Column("title", sa.String(length=240), nullable=False),
        sa.Column("description", sa.Text(), nullable=False),
        sa.CheckConstraint("locale IN ('en', 'ar')", name="locale_allowed"),
        sa.ForeignKeyConstraint(
            ["revision_id"],
            ["quiz_revisions.id"],
            name="fk_quiz_revision_translations_revision",
            ondelete="CASCADE",
        ),
        sa.PrimaryKeyConstraint("id", name="pk_quiz_revision_translations"),
        sa.UniqueConstraint(
            "revision_id", "locale", name="uq_quiz_revision_translations_parent_locale"
        ),
    )

    op.create_table(
        "quiz_revision_questions",
        sa.Column("id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("quiz_revision_id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("question_id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("question_revision_id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("position", sa.Integer(), nullable=False),
        sa.CheckConstraint("position >= 0 AND position < 200", name="position_allowed"),
        sa.ForeignKeyConstraint(
            ["quiz_revision_id"],
            ["quiz_revisions.id"],
            name="fk_quiz_revision_questions_revision",
            ondelete="CASCADE",
        ),
        sa.ForeignKeyConstraint(
            ["question_id"],
            ["questions.id"],
            name="fk_quiz_revision_questions_question",
            ondelete="RESTRICT",
        ),
        sa.ForeignKeyConstraint(
            ["question_revision_id"],
            ["question_revisions.id"],
            name="fk_quiz_revision_questions_question_revision",
            ondelete="RESTRICT",
        ),
        sa.PrimaryKeyConstraint("id", name="pk_quiz_revision_questions"),
        sa.UniqueConstraint(
            "quiz_revision_id", "question_id", name="uq_quiz_revision_questions_question"
        ),
        sa.UniqueConstraint(
            "quiz_revision_id", "position", name="uq_quiz_revision_questions_position"
        ),
    )

    op.create_table(
        "quiz_attempts",
        sa.Column("id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("quiz_id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("quiz_revision_id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("user_id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("status", sa.String(length=16), nullable=False),
        sa.Column("started_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("deadline_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("submitted_at", sa.DateTime(timezone=True), nullable=True),
        sa.Column("awarded_marks", sa.Integer(), nullable=True),
        sa.Column("max_marks", sa.Integer(), nullable=True),
        sa.Column("percentage", sa.Numeric(precision=5, scale=2), nullable=True),
        sa.Column("passed", sa.Boolean(), nullable=True),
        sa.Column("time_spent_seconds", sa.Integer(), nullable=True),
        sa.Column("correct_answers", sa.Integer(), nullable=True),
        sa.Column("wrong_answers", sa.Integer(), nullable=True),
        sa.Column("unanswered_questions", sa.Integer(), nullable=True),
        sa.CheckConstraint("status IN ('active', 'submitted')", name="status_allowed"),
        sa.CheckConstraint("deadline_at > started_at", name="deadline_after_start"),
        sa.CheckConstraint(
            "awarded_marks IS NULL OR awarded_marks >= 0", name="awarded_nonnegative"
        ),
        sa.CheckConstraint("max_marks IS NULL OR max_marks > 0", name="max_positive"),
        sa.CheckConstraint(
            "percentage IS NULL OR (percentage >= 0 AND percentage <= 100)",
            name="percentage_allowed",
        ),
        sa.CheckConstraint(
            "time_spent_seconds IS NULL OR time_spent_seconds >= 0",
            name="time_spent_nonnegative",
        ),
        sa.ForeignKeyConstraint(
            ["quiz_id"],
            ["quizzes.id"],
            name="fk_quiz_attempts_quiz_id_quizzes",
            ondelete="RESTRICT",
        ),
        sa.ForeignKeyConstraint(
            ["quiz_revision_id"],
            ["quiz_revisions.id"],
            name="fk_quiz_attempts_quiz_revision_id_quiz_revisions",
            ondelete="RESTRICT",
        ),
        sa.ForeignKeyConstraint(
            ["user_id"], ["users.id"], name="fk_quiz_attempts_user_id_users", ondelete="CASCADE"
        ),
        sa.PrimaryKeyConstraint("id", name="pk_quiz_attempts"),
    )
    op.create_index("ix_quiz_attempts_user_started", "quiz_attempts", ["user_id", "started_at"])
    op.create_index("ix_quiz_attempts_quiz_status", "quiz_attempts", ["quiz_id", "status"])
    op.create_index(
        "uq_quiz_attempts_active_user_quiz",
        "quiz_attempts",
        ["user_id", "quiz_id"],
        unique=True,
        postgresql_where=sa.text("status = 'active'"),
    )

    op.create_table(
        "quiz_attempt_questions",
        sa.Column("id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("attempt_id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("quiz_revision_question_id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("question_id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("question_revision_id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("position", sa.Integer(), nullable=False),
        sa.Column("option_order", postgresql.JSONB(astext_type=sa.Text()), nullable=False),
        sa.CheckConstraint("position >= 0 AND position < 200", name="position_allowed"),
        sa.ForeignKeyConstraint(
            ["attempt_id"],
            ["quiz_attempts.id"],
            name="fk_quiz_attempt_questions_attempt",
            ondelete="CASCADE",
        ),
        sa.ForeignKeyConstraint(
            ["quiz_revision_question_id"],
            ["quiz_revision_questions.id"],
            name="fk_quiz_attempt_questions_revision_question",
            ondelete="RESTRICT",
        ),
        sa.ForeignKeyConstraint(
            ["question_id"],
            ["questions.id"],
            name="fk_quiz_attempt_questions_question",
            ondelete="RESTRICT",
        ),
        sa.ForeignKeyConstraint(
            ["question_revision_id"],
            ["question_revisions.id"],
            name="fk_quiz_attempt_questions_question_revision",
            ondelete="RESTRICT",
        ),
        sa.PrimaryKeyConstraint("id", name="pk_quiz_attempt_questions"),
        sa.UniqueConstraint("attempt_id", "question_id", name="uq_quiz_attempt_questions_question"),
        sa.UniqueConstraint("attempt_id", "position", name="uq_quiz_attempt_questions_position"),
    )

    op.create_table(
        "quiz_attempt_answers",
        sa.Column("id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("attempt_question_id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("submitted_answer", postgresql.JSONB(astext_type=sa.Text()), nullable=False),
        sa.Column("saved_at", sa.DateTime(timezone=True), nullable=False),
        sa.Column("is_correct", sa.Boolean(), nullable=True),
        sa.Column("awarded_marks", sa.Integer(), nullable=True),
        sa.CheckConstraint(
            "awarded_marks IS NULL OR awarded_marks >= 0",
            name="awarded_marks_nonnegative",
        ),
        sa.ForeignKeyConstraint(
            ["attempt_question_id"],
            ["quiz_attempt_questions.id"],
            name="fk_quiz_attempt_answers_attempt_question",
            ondelete="CASCADE",
        ),
        sa.PrimaryKeyConstraint("id", name="pk_quiz_attempt_answers"),
        sa.UniqueConstraint("attempt_question_id", name="uq_quiz_attempt_answers_question"),
    )


def downgrade() -> None:
    op.drop_table("quiz_attempt_answers")
    op.drop_table("quiz_attempt_questions")
    op.drop_index("uq_quiz_attempts_active_user_quiz", table_name="quiz_attempts")
    op.drop_index("ix_quiz_attempts_quiz_status", table_name="quiz_attempts")
    op.drop_index("ix_quiz_attempts_user_started", table_name="quiz_attempts")
    op.drop_table("quiz_attempts")
    op.drop_table("quiz_revision_questions")
    op.drop_table("quiz_revision_translations")
    op.drop_constraint(
        "fk_quizzes_current_revision_id_quiz_revisions",
        "quizzes",
        type_="foreignkey",
    )
    op.drop_table("quiz_revisions")
    op.drop_index("ix_quizzes_chapter_status", table_name="quizzes")
    op.drop_index("ix_quizzes_subject_status", table_name="quizzes")
    op.drop_table("quizzes")
