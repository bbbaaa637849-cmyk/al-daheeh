"""Add Egyptian academic structure (grade_levels, grade_subjects, chapter term) and student academic profile.

Revision ID: 20261225_23
Revises: 20261202_22
"""

from collections.abc import Sequence
from uuid import UUID

import sqlalchemy as sa
from alembic import op
from sqlalchemy.dialects.postgresql import UUID as PostgreSQLUUID

revision: str = "20261225_23"
down_revision: str | None = "20261202_22"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None

_SEED_GRADE_LEVELS: tuple[dict[str, object], ...] = (
    {
        "id": UUID("00000000-0000-4000-8000-000000000101"),
        "code": "primary_1",
        "stage": "primary",
        "grade_number": 1,
        "name_en": "Primary 1",
        "name_ar": "الصف الأول الابتدائي",
        "status": "published",
        "sort_order": 10,
    },
    {
        "id": UUID("00000000-0000-4000-8000-000000000102"),
        "code": "primary_2",
        "stage": "primary",
        "grade_number": 2,
        "name_en": "Primary 2",
        "name_ar": "الصف الثاني الابتدائي",
        "status": "published",
        "sort_order": 20,
    },
    {
        "id": UUID("00000000-0000-4000-8000-000000000103"),
        "code": "primary_3",
        "stage": "primary",
        "grade_number": 3,
        "name_en": "Primary 3",
        "name_ar": "الصف الثالث الابتدائي",
        "status": "published",
        "sort_order": 30,
    },
    {
        "id": UUID("00000000-0000-4000-8000-000000000104"),
        "code": "primary_4",
        "stage": "primary",
        "grade_number": 4,
        "name_en": "Primary 4",
        "name_ar": "الصف الرابع الابتدائي",
        "status": "published",
        "sort_order": 40,
    },
    {
        "id": UUID("00000000-0000-4000-8000-000000000105"),
        "code": "primary_5",
        "stage": "primary",
        "grade_number": 5,
        "name_en": "Primary 5",
        "name_ar": "الصف الخامس الابتدائي",
        "status": "published",
        "sort_order": 50,
    },
    {
        "id": UUID("00000000-0000-4000-8000-000000000106"),
        "code": "primary_6",
        "stage": "primary",
        "grade_number": 6,
        "name_en": "Primary 6",
        "name_ar": "الصف السادس الابتدائي",
        "status": "published",
        "sort_order": 60,
    },
    {
        "id": UUID("00000000-0000-4000-8000-000000000107"),
        "code": "prep_1",
        "stage": "preparatory",
        "grade_number": 7,
        "name_en": "Preparatory 1",
        "name_ar": "الصف الأول الإعدادي",
        "status": "published",
        "sort_order": 70,
    },
    {
        "id": UUID("00000000-0000-4000-8000-000000000108"),
        "code": "prep_2",
        "stage": "preparatory",
        "grade_number": 8,
        "name_en": "Preparatory 2",
        "name_ar": "الصف الثاني الإعدادي",
        "status": "published",
        "sort_order": 80,
    },
    {
        "id": UUID("00000000-0000-4000-8000-000000000109"),
        "code": "prep_3",
        "stage": "preparatory",
        "grade_number": 9,
        "name_en": "Preparatory 3",
        "name_ar": "الصف الثالث الإعدادي",
        "status": "published",
        "sort_order": 90,
    },
    {
        "id": UUID("00000000-0000-4000-8000-000000000110"),
        "code": "sec_1",
        "stage": "secondary",
        "grade_number": 10,
        "name_en": "Secondary 1",
        "name_ar": "الصف الأول الثانوي",
        "status": "published",
        "sort_order": 100,
    },
    {
        "id": UUID("00000000-0000-4000-8000-000000000111"),
        "code": "sec_2",
        "stage": "secondary",
        "grade_number": 11,
        "name_en": "Secondary 2",
        "name_ar": "الصف الثاني الثانوي",
        "status": "published",
        "sort_order": 110,
    },
    {
        "id": UUID("00000000-0000-4000-8000-000000000112"),
        "code": "sec_3",
        "stage": "secondary",
        "grade_number": 12,
        "name_en": "Secondary 3",
        "name_ar": "الصف الثالث الثانوي",
        "status": "published",
        "sort_order": 120,
    },
)


def upgrade() -> None:
    grade_levels = op.create_table(
        "grade_levels",
        sa.Column("id", PostgreSQLUUID(as_uuid=True), primary_key=True),
        sa.Column("code", sa.String(length=32), nullable=False),
        sa.Column("stage", sa.String(length=24), nullable=False),
        sa.Column("grade_number", sa.Integer(), nullable=False),
        sa.Column("name_en", sa.String(length=120), nullable=False),
        sa.Column("name_ar", sa.String(length=120), nullable=False),
        sa.Column("status", sa.String(length=16), nullable=False, server_default="published"),
        sa.Column("sort_order", sa.Integer(), nullable=False, server_default="0"),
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
        sa.UniqueConstraint("code", name="uq_grade_levels_code"),
        sa.CheckConstraint(
            "stage IN ('primary', 'preparatory', 'secondary')",
            name="ck_grade_levels_stage_allowed",
        ),
        sa.CheckConstraint(
            "grade_number >= 1 AND grade_number <= 12",
            name="ck_grade_levels_grade_number_range",
        ),
        sa.CheckConstraint(
            "status IN ('draft', 'published', 'archived')",
            name="ck_grade_levels_status_allowed",
        ),
        sa.CheckConstraint("sort_order >= 0", name="ck_grade_levels_sort_order_nonnegative"),
    )
    op.create_index("ix_grade_levels_stage_sort", "grade_levels", ["stage", "sort_order"])
    op.create_index("ix_grade_levels_status_sort", "grade_levels", ["status", "sort_order"])

    op.bulk_insert(grade_levels, list(_SEED_GRADE_LEVELS))

    op.create_table(
        "grade_subjects",
        sa.Column("id", PostgreSQLUUID(as_uuid=True), primary_key=True),
        sa.Column(
            "subject_id",
            PostgreSQLUUID(as_uuid=True),
            sa.ForeignKey("subjects.id", ondelete="CASCADE", name="fk_grade_subjects_subject_id_subjects"),
            nullable=False,
        ),
        sa.Column(
            "grade_level_id",
            PostgreSQLUUID(as_uuid=True),
            sa.ForeignKey(
                "grade_levels.id",
                ondelete="RESTRICT",
                name="fk_grade_subjects_grade_level_id_grade_levels",
            ),
            nullable=False,
        ),
        sa.Column("education_track", sa.String(length=24), nullable=False, server_default="general"),
        sa.Column("stream", sa.String(length=24), nullable=False, server_default="none"),
        sa.Column("term", sa.String(length=16), nullable=False, server_default="full_year"),
        sa.Column("academic_year", sa.String(length=16), nullable=True),
        sa.Column("sort_order", sa.Integer(), nullable=False, server_default="0"),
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
            "education_track IN ('general', 'languages', 'azhar', 'technical')",
            name="ck_grade_subjects_education_track_allowed",
        ),
        sa.CheckConstraint(
            "stream IN ('none', 'scientific', 'literary', 'sci_science', 'sci_math')",
            name="ck_grade_subjects_stream_allowed",
        ),
        sa.CheckConstraint(
            "term IN ('term_1', 'term_2', 'full_year')",
            name="ck_grade_subjects_term_allowed",
        ),
        sa.CheckConstraint("sort_order >= 0", name="ck_grade_subjects_sort_order_nonnegative"),
    )
    op.create_index(
        "uq_grade_subjects_scope",
        "grade_subjects",
        [
            "subject_id",
            "grade_level_id",
            "education_track",
            "stream",
            "term",
            sa.text("COALESCE(academic_year, '')"),
        ],
        unique=True,
    )
    op.create_index(
        "ix_grade_subjects_lookup",
        "grade_subjects",
        ["grade_level_id", "education_track", "stream", "term"],
    )
    op.create_index("ix_grade_subjects_subject_id", "grade_subjects", ["subject_id"])

    op.add_column("chapters", sa.Column("term", sa.String(length=16), nullable=True))
    op.create_check_constraint(
        "ck_chapters_term_allowed",
        "chapters",
        "term IS NULL OR term IN ('term_1', 'term_2', 'full_year')",
    )
    op.create_index("ix_chapters_subject_term", "chapters", ["subject_id", "term"])

    op.add_column("users", sa.Column("education_track", sa.String(length=24), nullable=True))
    op.add_column("users", sa.Column("stage", sa.String(length=24), nullable=True))
    op.add_column("users", sa.Column("grade_level_id", PostgreSQLUUID(as_uuid=True), nullable=True))
    op.add_column("users", sa.Column("stream", sa.String(length=24), nullable=True))
    op.add_column("users", sa.Column("academic_year", sa.String(length=16), nullable=True))
    op.create_foreign_key(
        "fk_users_grade_level_id_grade_levels",
        "users",
        "grade_levels",
        ["grade_level_id"],
        ["id"],
        ondelete="SET NULL",
    )
    op.create_check_constraint(
        "ck_users_education_track_allowed",
        "users",
        "education_track IS NULL OR education_track IN ('general', 'languages', 'azhar', 'technical')",
    )
    op.create_check_constraint(
        "ck_users_stage_allowed",
        "users",
        "stage IS NULL OR stage IN ('primary', 'preparatory', 'secondary')",
    )
    op.create_check_constraint(
        "ck_users_stream_allowed",
        "users",
        "stream IS NULL OR stream IN ('none', 'scientific', 'literary', 'sci_science', 'sci_math')",
    )
    op.create_index(
        "ix_users_academic_scope",
        "users",
        ["grade_level_id", "education_track", "stream"],
    )
    op.create_index("ix_users_stage", "users", ["stage"])


def downgrade() -> None:
    op.drop_index("ix_users_stage", table_name="users")
    op.drop_index("ix_users_academic_scope", table_name="users")
    op.drop_constraint("ck_users_stream_allowed", "users", type_="check")
    op.drop_constraint("ck_users_stage_allowed", "users", type_="check")
    op.drop_constraint("ck_users_education_track_allowed", "users", type_="check")
    op.drop_constraint("fk_users_grade_level_id_grade_levels", "users", type_="foreignkey")
    op.drop_column("users", "academic_year")
    op.drop_column("users", "stream")
    op.drop_column("users", "grade_level_id")
    op.drop_column("users", "stage")
    op.drop_column("users", "education_track")

    op.drop_index("ix_chapters_subject_term", table_name="chapters")
    op.drop_constraint("ck_chapters_term_allowed", "chapters", type_="check")
    op.drop_column("chapters", "term")

    op.drop_index("ix_grade_subjects_subject_id", table_name="grade_subjects")
    op.drop_index("ix_grade_subjects_lookup", table_name="grade_subjects")
    op.drop_index("uq_grade_subjects_scope", table_name="grade_subjects")
    op.drop_table("grade_subjects")

    op.drop_index("ix_grade_levels_status_sort", table_name="grade_levels")
    op.drop_index("ix_grade_levels_stage_sort", table_name="grade_levels")
    op.drop_table("grade_levels")
