"""Add Egyptian question bank upgrades: passages, media, question types, metadata, decimal marks.

Revision ID: 20261225_25
Revises: 20261225_24
"""

from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op
from sqlalchemy.dialects import postgresql

revision: str = "20261225_25"
down_revision: str | None = "20261225_24"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def upgrade() -> None:
    op.create_table(
        "assessment_media",
        sa.Column("id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("storage_key", sa.String(length=255), nullable=False),
        sa.Column("original_filename", sa.String(length=255), nullable=False),
        sa.Column("mime_type", sa.String(length=64), nullable=False),
        sa.Column("size_bytes", sa.Integer(), nullable=False),
        sa.Column("sha256", sa.String(length=64), nullable=False),
        sa.Column("width", sa.Integer(), nullable=False),
        sa.Column("height", sa.Integer(), nullable=False),
        sa.Column("created_by_user_id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column(
            "created_at",
            sa.DateTime(timezone=True),
            server_default=sa.func.now(),
            nullable=False,
        ),
        sa.CheckConstraint(
            "mime_type IN ('image/png', 'image/jpeg', 'image/webp')",
            name="ck_assessment_media_mime_type_allowed",
        ),
        sa.CheckConstraint("size_bytes > 0", name="ck_assessment_media_size_positive"),
        sa.CheckConstraint("width > 0 AND height > 0", name="ck_assessment_media_dims_positive"),
        sa.ForeignKeyConstraint(
            ["created_by_user_id"],
            ["users.id"],
            name="fk_assessment_media_created_by_user_id_users",
            ondelete="RESTRICT",
        ),
        sa.PrimaryKeyConstraint("id", name="pk_assessment_media"),
    )
    op.create_index("ix_assessment_media_storage_key", "assessment_media", ["storage_key"])

    op.create_table(
        "question_groups",
        sa.Column("id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("subject_id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("chapter_id", postgresql.UUID(as_uuid=True), nullable=True),
        sa.Column("lesson_id", postgresql.UUID(as_uuid=True), nullable=True),
        sa.Column("status", sa.String(length=16), server_default="draft", nullable=False),
        sa.Column("image_media_id", postgresql.UUID(as_uuid=True), nullable=True),
        sa.Column("created_by_user_id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column(
            "created_at",
            sa.DateTime(timezone=True),
            server_default=sa.func.now(),
            nullable=False,
        ),
        sa.Column(
            "updated_at",
            sa.DateTime(timezone=True),
            server_default=sa.func.now(),
            nullable=False,
        ),
        sa.CheckConstraint(
            "status IN ('draft', 'published', 'archived')",
            name="ck_question_groups_status_allowed",
        ),
        sa.ForeignKeyConstraint(
            ["subject_id"],
            ["subjects.id"],
            name="fk_question_groups_subject_id_subjects",
            ondelete="RESTRICT",
        ),
        sa.ForeignKeyConstraint(
            ["chapter_id"],
            ["chapters.id"],
            name="fk_question_groups_chapter_id_chapters",
            ondelete="RESTRICT",
        ),
        sa.ForeignKeyConstraint(
            ["lesson_id"],
            ["content_items.id"],
            name="fk_question_groups_lesson_id_content_items",
            ondelete="RESTRICT",
        ),
        sa.ForeignKeyConstraint(
            ["image_media_id"],
            ["assessment_media.id"],
            name="fk_question_groups_image_media_id_assessment_media",
            ondelete="SET NULL",
        ),
        sa.ForeignKeyConstraint(
            ["created_by_user_id"],
            ["users.id"],
            name="fk_question_groups_created_by_user_id_users",
            ondelete="RESTRICT",
        ),
        sa.PrimaryKeyConstraint("id", name="pk_question_groups"),
    )
    op.create_index(
        "ix_question_groups_subject_status",
        "question_groups",
        ["subject_id", "status"],
    )
    op.create_index(
        "ix_question_groups_chapter_status",
        "question_groups",
        ["chapter_id", "status"],
    )
    op.create_index(
        "ix_question_groups_lesson_status",
        "question_groups",
        ["lesson_id", "status"],
    )

    op.create_table(
        "question_group_translations",
        sa.Column("id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("group_id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("locale", sa.String(length=2), nullable=False),
        sa.Column("title", sa.String(length=240), nullable=False),
        sa.Column("passage_text", sa.Text(), nullable=False),
        sa.CheckConstraint(
            "locale IN ('en', 'ar')",
            name="ck_question_group_translations_locale_allowed",
        ),
        sa.ForeignKeyConstraint(
            ["group_id"],
            ["question_groups.id"],
            name="fk_question_group_translations_group_id_question_groups",
            ondelete="CASCADE",
        ),
        sa.PrimaryKeyConstraint("id", name="pk_question_group_translations"),
        sa.UniqueConstraint(
            "group_id",
            "locale",
            name="uq_question_group_translations_parent_locale",
        ),
    )

    op.add_column(
        "questions",
        sa.Column("group_id", postgresql.UUID(as_uuid=True), nullable=True),
    )
    op.create_foreign_key(
        "fk_questions_group_id_question_groups",
        "questions",
        "question_groups",
        ["group_id"],
        ["id"],
        ondelete="SET NULL",
    )
    op.create_index("ix_questions_group_status", "questions", ["group_id", "status"])

    op.execute(
        "ALTER TABLE question_revisions DROP CONSTRAINT IF EXISTS question_type_allowed"
    )
    op.execute(
        "ALTER TABLE question_revisions "
        "DROP CONSTRAINT IF EXISTS ck_question_revisions_question_type_allowed"
    )
    op.create_check_constraint(
        "ck_question_revisions_question_type_allowed",
        "question_revisions",
        "question_type IN ("
        "'multiple_choice', 'multi_select', 'true_false', 'numerical', 'short_answer', 'essay'"
        ")",
    )

    op.add_column(
        "question_revisions",
        sa.Column("cognitive_level", sa.String(length=24), nullable=True),
    )
    op.add_column(
        "question_revisions",
        sa.Column("source_tag", sa.String(length=160), nullable=True),
    )
    op.add_column(
        "question_revisions",
        sa.Column("exam_year", sa.Integer(), nullable=True),
    )
    op.add_column(
        "question_revisions",
        sa.Column("term", sa.String(length=16), nullable=True),
    )
    op.add_column(
        "question_revisions",
        sa.Column("numeric_tolerance", sa.Numeric(precision=12, scale=6), nullable=True),
    )
    op.add_column(
        "question_revisions",
        sa.Column("image_media_id", postgresql.UUID(as_uuid=True), nullable=True),
    )
    op.create_foreign_key(
        "fk_question_revisions_image_media_id_assessment_media",
        "question_revisions",
        "assessment_media",
        ["image_media_id"],
        ["id"],
        ondelete="SET NULL",
    )
    op.create_check_constraint(
        "ck_question_revisions_cognitive_level_allowed",
        "question_revisions",
        "cognitive_level IS NULL OR cognitive_level IN ("
        "'recall', 'comprehension', 'application', 'higher_order'"
        ")",
    )
    op.create_check_constraint(
        "ck_question_revisions_exam_year_range",
        "question_revisions",
        "exam_year IS NULL OR (exam_year >= 1950 AND exam_year <= 2100)",
    )
    op.create_check_constraint(
        "ck_question_revisions_term_allowed",
        "question_revisions",
        "term IS NULL OR term IN ('term_1', 'term_2', 'full_year')",
    )
    op.create_check_constraint(
        "ck_question_revisions_numeric_tolerance_nonnegative",
        "question_revisions",
        "numeric_tolerance IS NULL OR numeric_tolerance >= 0",
    )
    op.create_index(
        "ix_question_revisions_cognitive_level",
        "question_revisions",
        ["cognitive_level"],
    )
    op.create_index("ix_question_revisions_term", "question_revisions", ["term"])
    op.create_index("ix_question_revisions_exam_year", "question_revisions", ["exam_year"])

    op.alter_column(
        "question_revisions",
        "marks",
        existing_type=sa.Integer(),
        type_=sa.Numeric(precision=5, scale=2),
        existing_nullable=False,
        postgresql_using="marks::numeric(5,2)",
    )
    op.alter_column(
        "practice_question_attempts",
        "awarded_marks",
        existing_type=sa.Integer(),
        type_=sa.Numeric(precision=5, scale=2),
        existing_nullable=False,
        postgresql_using="awarded_marks::numeric(5,2)",
    )
    op.alter_column(
        "quiz_attempts",
        "awarded_marks",
        existing_type=sa.Integer(),
        type_=sa.Numeric(precision=8, scale=2),
        existing_nullable=True,
        postgresql_using="awarded_marks::numeric(8,2)",
    )
    op.alter_column(
        "quiz_attempts",
        "max_marks",
        existing_type=sa.Integer(),
        type_=sa.Numeric(precision=8, scale=2),
        existing_nullable=True,
        postgresql_using="max_marks::numeric(8,2)",
    )
    op.alter_column(
        "quiz_attempt_answers",
        "awarded_marks",
        existing_type=sa.Integer(),
        type_=sa.Numeric(precision=5, scale=2),
        existing_nullable=True,
        postgresql_using="awarded_marks::numeric(5,2)",
    )


def downgrade() -> None:
    op.alter_column(
        "quiz_attempt_answers",
        "awarded_marks",
        existing_type=sa.Numeric(precision=5, scale=2),
        type_=sa.Integer(),
        existing_nullable=True,
        postgresql_using="ROUND(awarded_marks)::integer",
    )
    op.alter_column(
        "quiz_attempts",
        "max_marks",
        existing_type=sa.Numeric(precision=8, scale=2),
        type_=sa.Integer(),
        existing_nullable=True,
        postgresql_using="GREATEST(1, ROUND(max_marks))::integer",
    )
    op.alter_column(
        "quiz_attempts",
        "awarded_marks",
        existing_type=sa.Numeric(precision=8, scale=2),
        type_=sa.Integer(),
        existing_nullable=True,
        postgresql_using="ROUND(awarded_marks)::integer",
    )
    op.alter_column(
        "practice_question_attempts",
        "awarded_marks",
        existing_type=sa.Numeric(precision=5, scale=2),
        type_=sa.Integer(),
        existing_nullable=False,
        postgresql_using="ROUND(awarded_marks)::integer",
    )
    op.alter_column(
        "question_revisions",
        "marks",
        existing_type=sa.Numeric(precision=5, scale=2),
        type_=sa.Integer(),
        existing_nullable=False,
        postgresql_using="GREATEST(1, ROUND(marks))::integer",
    )

    op.drop_index("ix_question_revisions_exam_year", table_name="question_revisions")
    op.drop_index("ix_question_revisions_term", table_name="question_revisions")
    op.drop_index("ix_question_revisions_cognitive_level", table_name="question_revisions")
    op.drop_constraint(
        "ck_question_revisions_numeric_tolerance_nonnegative",
        "question_revisions",
        type_="check",
    )
    op.drop_constraint(
        "ck_question_revisions_term_allowed",
        "question_revisions",
        type_="check",
    )
    op.drop_constraint(
        "ck_question_revisions_exam_year_range",
        "question_revisions",
        type_="check",
    )
    op.drop_constraint(
        "ck_question_revisions_cognitive_level_allowed",
        "question_revisions",
        type_="check",
    )
    op.drop_constraint(
        "fk_question_revisions_image_media_id_assessment_media",
        "question_revisions",
        type_="foreignkey",
    )
    op.drop_column("question_revisions", "image_media_id")
    op.drop_column("question_revisions", "numeric_tolerance")
    op.drop_column("question_revisions", "term")
    op.drop_column("question_revisions", "exam_year")
    op.drop_column("question_revisions", "source_tag")
    op.drop_column("question_revisions", "cognitive_level")

    op.drop_constraint(
        "ck_question_revisions_question_type_allowed",
        "question_revisions",
        type_="check",
    )
    op.create_check_constraint(
        "question_type_allowed",
        "question_revisions",
        "question_type IN ('multiple_choice', 'true_false', 'numerical', 'short_answer')",
    )

    op.drop_index("ix_questions_group_status", table_name="questions")
    op.drop_constraint("fk_questions_group_id_question_groups", "questions", type_="foreignkey")
    op.drop_column("questions", "group_id")

    op.drop_table("question_group_translations")
    op.drop_index("ix_question_groups_lesson_status", table_name="question_groups")
    op.drop_index("ix_question_groups_chapter_status", table_name="question_groups")
    op.drop_index("ix_question_groups_subject_status", table_name="question_groups")
    op.drop_table("question_groups")

    op.drop_index("ix_assessment_media_storage_key", table_name="assessment_media")
    op.drop_table("assessment_media")
