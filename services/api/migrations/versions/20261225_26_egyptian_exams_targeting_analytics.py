"""Add Egyptian exam metadata, scheduling/review policies, and notification segment targeting.

Revision ID: 20261225_26
Revises: 20261225_25
"""

from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op
from sqlalchemy.dialects import postgresql

revision: str = "20261225_26"
down_revision: str | None = "20261225_25"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def upgrade() -> None:
    # 1. Egyptian exam metadata & academic targeting on quizzes
    op.add_column(
        "quizzes",
        sa.Column(
            "assessment_kind",
            sa.String(length=24),
            server_default="lesson_quiz",
            nullable=False,
        ),
    )
    op.add_column("quizzes", sa.Column("term", sa.String(length=16), nullable=True))
    op.add_column("quizzes", sa.Column("academic_year", sa.String(length=16), nullable=True))
    op.add_column(
        "quizzes",
        sa.Column("grade_level_id", postgresql.UUID(as_uuid=True), nullable=True),
    )
    op.add_column("quizzes", sa.Column("education_track", sa.String(length=24), nullable=True))
    op.add_column("quizzes", sa.Column("stream", sa.String(length=24), nullable=True))

    op.create_foreign_key(
        "fk_quizzes_grade_level_id_grade_levels",
        "quizzes",
        "grade_levels",
        ["grade_level_id"],
        ["id"],
        ondelete="SET NULL",
    )
    op.create_check_constraint(
        "ck_quizzes_assessment_kind_allowed",
        "quizzes",
        "assessment_kind IN ("
        "'lesson_quiz', 'unit_exam', 'monthly_exam', "
        "'midterm_exam', 'final_exam', 'comprehensive_mock'"
        ")",
    )
    op.create_check_constraint(
        "ck_quizzes_term_allowed",
        "quizzes",
        "term IS NULL OR term IN ('term_1', 'term_2', 'full_year')",
    )
    op.create_check_constraint(
        "ck_quizzes_education_track_allowed",
        "quizzes",
        "education_track IS NULL OR education_track IN "
        "('general', 'languages', 'azhar', 'technical')",
    )
    op.create_check_constraint(
        "ck_quizzes_stream_allowed",
        "quizzes",
        "stream IS NULL OR stream IN "
        "('none', 'scientific', 'literary', 'sci_science', 'sci_math')",
    )
    op.create_index("ix_quizzes_assessment_kind", "quizzes", ["assessment_kind"])
    op.create_index(
        "ix_quizzes_academic_scope",
        "quizzes",
        ["grade_level_id", "education_track", "stream", "term"],
    )

    # 2. Exam window closing time, attempt limit, and answer review policy on quiz_revisions
    op.add_column(
        "quiz_revisions",
        sa.Column("ends_at", sa.DateTime(timezone=True), nullable=True),
    )
    op.add_column(
        "quiz_revisions",
        sa.Column("max_attempts", sa.Integer(), nullable=True),
    )
    op.add_column(
        "quiz_revisions",
        sa.Column(
            "review_policy",
            sa.String(length=16),
            server_default="immediate",
            nullable=False,
        ),
    )
    op.create_check_constraint(
        "ck_quiz_revisions_ends_after_start",
        "quiz_revisions",
        "ends_at IS NULL OR starts_at IS NULL OR ends_at > starts_at",
    )
    op.create_check_constraint(
        "ck_quiz_revisions_max_attempts_positive",
        "quiz_revisions",
        "max_attempts IS NULL OR max_attempts >= 1",
    )
    op.create_check_constraint(
        "ck_quiz_revisions_review_policy_allowed",
        "quiz_revisions",
        "review_policy IN ('immediate', 'after_close', 'score_only')",
    )

    # 3. Egyptian academic segment targeting on notification_campaigns
    op.alter_column(
        "notification_campaigns",
        "audience",
        existing_type=sa.String(length=8),
        type_=sa.String(length=16),
        existing_nullable=False,
    )
    op.add_column(
        "notification_campaigns",
        sa.Column("target_education_track", sa.String(length=24), nullable=True),
    )
    op.add_column(
        "notification_campaigns",
        sa.Column("target_stage", sa.String(length=24), nullable=True),
    )
    op.add_column(
        "notification_campaigns",
        sa.Column("target_grade_level_id", postgresql.UUID(as_uuid=True), nullable=True),
    )
    op.add_column(
        "notification_campaigns",
        sa.Column("target_stream", sa.String(length=24), nullable=True),
    )
    op.add_column(
        "notification_campaigns",
        sa.Column("target_academic_year", sa.String(length=16), nullable=True),
    )
    op.create_foreign_key(
        "fk_notification_campaigns_target_grade_level_id_grade_levels",
        "notification_campaigns",
        "grade_levels",
        ["target_grade_level_id"],
        ["id"],
        ondelete="SET NULL",
    )

    op.execute(
        "ALTER TABLE notification_campaigns DROP CONSTRAINT IF EXISTS audience_allowed"
    )
    op.execute(
        "ALTER TABLE notification_campaigns "
        "DROP CONSTRAINT IF EXISTS ck_notification_campaigns_audience_allowed"
    )
    op.execute(
        "ALTER TABLE notification_campaigns DROP CONSTRAINT IF EXISTS audience_group_consistent"
    )
    op.execute(
        "ALTER TABLE notification_campaigns "
        "DROP CONSTRAINT IF EXISTS ck_notification_campaigns_audience_group_consistent"
    )

    op.create_check_constraint(
        "ck_notification_campaigns_audience_allowed",
        "notification_campaigns",
        "audience IN ('all', 'group', 'segment')",
    )
    op.create_check_constraint(
        "ck_notification_campaigns_target_education_track_allowed",
        "notification_campaigns",
        "target_education_track IS NULL OR target_education_track IN "
        "('general', 'languages', 'azhar', 'technical')",
    )
    op.create_check_constraint(
        "ck_notification_campaigns_target_stage_allowed",
        "notification_campaigns",
        "target_stage IS NULL OR target_stage IN ('primary', 'preparatory', 'secondary')",
    )
    op.create_check_constraint(
        "ck_notification_campaigns_target_stream_allowed",
        "notification_campaigns",
        "target_stream IS NULL OR target_stream IN "
        "('none', 'scientific', 'literary', 'sci_science', 'sci_math')",
    )
    op.create_check_constraint(
        "ck_notification_campaigns_audience_group_consistent",
        "notification_campaigns",
        "("
        "audience = 'all' AND group_id IS NULL "
        "AND target_education_track IS NULL AND target_stage IS NULL "
        "AND target_grade_level_id IS NULL AND target_stream IS NULL "
        "AND target_academic_year IS NULL"
        ") OR ("
        "audience = 'group' AND group_id IS NOT NULL "
        "AND target_education_track IS NULL AND target_stage IS NULL "
        "AND target_grade_level_id IS NULL AND target_stream IS NULL "
        "AND target_academic_year IS NULL"
        ") OR ("
        "audience = 'segment' AND group_id IS NULL AND ("
        "target_education_track IS NOT NULL OR target_stage IS NOT NULL "
        "OR target_grade_level_id IS NOT NULL OR target_stream IS NOT NULL "
        "OR target_academic_year IS NOT NULL"
        ")"
        ")",
    )
    op.create_index(
        "ix_notification_campaigns_segment",
        "notification_campaigns",
        ["target_stage", "target_grade_level_id", "target_education_track", "target_stream"],
    )


def downgrade() -> None:
    op.drop_index("ix_notification_campaigns_segment", table_name="notification_campaigns")
    op.drop_constraint(
        "ck_notification_campaigns_audience_group_consistent",
        "notification_campaigns",
        type_="check",
    )
    op.drop_constraint(
        "ck_notification_campaigns_target_stream_allowed",
        "notification_campaigns",
        type_="check",
    )
    op.drop_constraint(
        "ck_notification_campaigns_target_stage_allowed",
        "notification_campaigns",
        type_="check",
    )
    op.drop_constraint(
        "ck_notification_campaigns_target_education_track_allowed",
        "notification_campaigns",
        type_="check",
    )
    op.drop_constraint(
        "ck_notification_campaigns_audience_allowed",
        "notification_campaigns",
        type_="check",
    )
    op.drop_constraint(
        "fk_notification_campaigns_target_grade_level_id_grade_levels",
        "notification_campaigns",
        type_="foreignkey",
    )
    op.execute("DELETE FROM notification_campaigns WHERE audience = 'segment'")
    op.drop_column("notification_campaigns", "target_academic_year")
    op.drop_column("notification_campaigns", "target_stream")
    op.drop_column("notification_campaigns", "target_grade_level_id")
    op.drop_column("notification_campaigns", "target_stage")
    op.drop_column("notification_campaigns", "target_education_track")
    op.alter_column(
        "notification_campaigns",
        "audience",
        existing_type=sa.String(length=16),
        type_=sa.String(length=8),
        existing_nullable=False,
    )
    op.create_check_constraint(
        "ck_notification_campaigns_audience_allowed",
        "notification_campaigns",
        "audience IN ('all', 'group')",
    )
    op.create_check_constraint(
        "ck_notification_campaigns_audience_group_consistent",
        "notification_campaigns",
        "(audience = 'all' AND group_id IS NULL) OR (audience = 'group' AND group_id IS NOT NULL)",
    )

    op.drop_constraint(
        "ck_quiz_revisions_review_policy_allowed",
        "quiz_revisions",
        type_="check",
    )
    op.drop_constraint(
        "ck_quiz_revisions_max_attempts_positive",
        "quiz_revisions",
        type_="check",
    )
    op.drop_constraint(
        "ck_quiz_revisions_ends_after_start",
        "quiz_revisions",
        type_="check",
    )
    op.drop_column("quiz_revisions", "review_policy")
    op.drop_column("quiz_revisions", "max_attempts")
    op.drop_column("quiz_revisions", "ends_at")

    op.drop_index("ix_quizzes_academic_scope", table_name="quizzes")
    op.drop_index("ix_quizzes_assessment_kind", table_name="quizzes")
    op.drop_constraint("ck_quizzes_stream_allowed", "quizzes", type_="check")
    op.drop_constraint("ck_quizzes_education_track_allowed", "quizzes", type_="check")
    op.drop_constraint("ck_quizzes_term_allowed", "quizzes", type_="check")
    op.drop_constraint("ck_quizzes_assessment_kind_allowed", "quizzes", type_="check")
    op.drop_constraint("fk_quizzes_grade_level_id_grade_levels", "quizzes", type_="foreignkey")
    op.drop_column("quizzes", "stream")
    op.drop_column("quizzes", "education_track")
    op.drop_column("quizzes", "grade_level_id")
    op.drop_column("quizzes", "academic_year")
    op.drop_column("quizzes", "term")
    op.drop_column("quizzes", "assessment_kind")
