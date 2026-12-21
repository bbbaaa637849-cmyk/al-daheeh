"""Create localized educational content and protected file tables.

Revision ID: 20260827_02
Revises: 20260826_01
Create Date: 2026-08-27
"""

from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op
from sqlalchemy.dialects import postgresql

revision: str = "20260827_02"
down_revision: str | None = "20260826_01"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def _identity_columns() -> list[sa.Column[object]]:
    return [
        sa.Column("id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("status", sa.String(length=16), server_default="draft", nullable=False),
        sa.Column("sort_order", sa.Integer(), server_default="0", nullable=False),
        sa.Column(
            "created_at", sa.DateTime(timezone=True), server_default=sa.func.now(), nullable=False
        ),
        sa.Column(
            "updated_at", sa.DateTime(timezone=True), server_default=sa.func.now(), nullable=False
        ),
    ]


def upgrade() -> None:
    op.create_table(
        "subjects",
        *_identity_columns(),
        sa.CheckConstraint("status IN ('draft', 'published', 'archived')", name="status_allowed"),
        sa.CheckConstraint("sort_order >= 0", name="sort_order_nonnegative"),
        sa.PrimaryKeyConstraint("id", name="pk_subjects"),
    )
    op.create_index(
        "ix_subjects_status_sort_order", "subjects", ["status", "sort_order"], unique=False
    )
    op.create_table(
        "subject_translations",
        sa.Column("id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("subject_id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("locale", sa.String(length=2), nullable=False),
        sa.Column("name", sa.String(length=160), nullable=False),
        sa.Column("description", sa.Text(), nullable=True),
        sa.CheckConstraint("locale IN ('en', 'ar')", name="locale_allowed"),
        sa.ForeignKeyConstraint(
            ["subject_id"],
            ["subjects.id"],
            name="fk_subject_translations_subject_id_subjects",
            ondelete="CASCADE",
        ),
        sa.PrimaryKeyConstraint("id", name="pk_subject_translations"),
        sa.UniqueConstraint("subject_id", "locale", name="uq_subject_translations_parent_locale"),
    )

    op.create_table(
        "educational_categories",
        *_identity_columns(),
        sa.CheckConstraint("status IN ('draft', 'published', 'archived')", name="status_allowed"),
        sa.CheckConstraint("sort_order >= 0", name="sort_order_nonnegative"),
        sa.PrimaryKeyConstraint("id", name="pk_educational_categories"),
    )
    op.create_index(
        "ix_educational_categories_status_sort",
        "educational_categories",
        ["status", "sort_order"],
        unique=False,
    )
    op.create_table(
        "educational_category_translations",
        sa.Column("id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("category_id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("locale", sa.String(length=2), nullable=False),
        sa.Column("name", sa.String(length=160), nullable=False),
        sa.Column("description", sa.Text(), nullable=True),
        sa.CheckConstraint("locale IN ('en', 'ar')", name="locale_allowed"),
        sa.ForeignKeyConstraint(
            ["category_id"],
            ["educational_categories.id"],
            name="fk_category_translations_category",
            ondelete="CASCADE",
        ),
        sa.PrimaryKeyConstraint("id", name="pk_educational_category_translations"),
        sa.UniqueConstraint(
            "category_id",
            "locale",
            name="uq_educational_category_translations_parent_locale",
        ),
    )

    op.create_table(
        "chapters",
        *_identity_columns(),
        sa.Column("subject_id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.CheckConstraint("status IN ('draft', 'published', 'archived')", name="status_allowed"),
        sa.CheckConstraint("sort_order >= 0", name="sort_order_nonnegative"),
        sa.ForeignKeyConstraint(
            ["subject_id"],
            ["subjects.id"],
            name="fk_chapters_subject_id_subjects",
            ondelete="RESTRICT",
        ),
        sa.PrimaryKeyConstraint("id", name="pk_chapters"),
    )
    op.create_index(
        "ix_chapters_subject_status_sort",
        "chapters",
        ["subject_id", "status", "sort_order"],
        unique=False,
    )
    op.create_table(
        "chapter_translations",
        sa.Column("id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("chapter_id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("locale", sa.String(length=2), nullable=False),
        sa.Column("name", sa.String(length=160), nullable=False),
        sa.Column("description", sa.Text(), nullable=True),
        sa.CheckConstraint("locale IN ('en', 'ar')", name="locale_allowed"),
        sa.ForeignKeyConstraint(
            ["chapter_id"],
            ["chapters.id"],
            name="fk_chapter_translations_chapter_id_chapters",
            ondelete="CASCADE",
        ),
        sa.PrimaryKeyConstraint("id", name="pk_chapter_translations"),
        sa.UniqueConstraint("chapter_id", "locale", name="uq_chapter_translations_parent_locale"),
    )

    op.create_table(
        "content_items",
        sa.Column("id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("kind", sa.String(length=16), nullable=False),
        sa.Column("subject_id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("chapter_id", postgresql.UUID(as_uuid=True), nullable=True),
        sa.Column("category_id", postgresql.UUID(as_uuid=True), nullable=True),
        sa.Column("status", sa.String(length=16), server_default="draft", nullable=False),
        sa.Column("sort_order", sa.Integer(), server_default="0", nullable=False),
        sa.Column("published_at", sa.DateTime(timezone=True), nullable=True),
        sa.Column(
            "created_at", sa.DateTime(timezone=True), server_default=sa.func.now(), nullable=False
        ),
        sa.Column(
            "updated_at", sa.DateTime(timezone=True), server_default=sa.func.now(), nullable=False
        ),
        sa.CheckConstraint("kind IN ('lesson', 'book', 'summary')", name="kind_allowed"),
        sa.CheckConstraint("status IN ('draft', 'published', 'archived')", name="status_allowed"),
        sa.CheckConstraint("sort_order >= 0", name="sort_order_nonnegative"),
        sa.ForeignKeyConstraint(
            ["subject_id"],
            ["subjects.id"],
            name="fk_content_items_subject_id_subjects",
            ondelete="RESTRICT",
        ),
        sa.ForeignKeyConstraint(
            ["chapter_id"],
            ["chapters.id"],
            name="fk_content_items_chapter_id_chapters",
            ondelete="RESTRICT",
        ),
        sa.ForeignKeyConstraint(
            ["category_id"],
            ["educational_categories.id"],
            name="fk_content_items_category_id_educational_categories",
            ondelete="RESTRICT",
        ),
        sa.PrimaryKeyConstraint("id", name="pk_content_items"),
    )
    op.create_index(
        "ix_content_items_kind_status", "content_items", ["kind", "status"], unique=False
    )
    op.create_index(
        "ix_content_items_subject_status",
        "content_items",
        ["subject_id", "status"],
        unique=False,
    )
    op.create_index(
        "ix_content_items_category_status",
        "content_items",
        ["category_id", "status"],
        unique=False,
    )
    op.create_index(
        "ix_content_items_chapter_status",
        "content_items",
        ["chapter_id", "status"],
        unique=False,
    )
    op.create_table(
        "content_translations",
        sa.Column("id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("content_id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("locale", sa.String(length=2), nullable=False),
        sa.Column("title", sa.String(length=240), nullable=False),
        sa.Column("description", sa.Text(), nullable=True),
        sa.Column("body", sa.Text(), nullable=True),
        sa.CheckConstraint("locale IN ('en', 'ar')", name="locale_allowed"),
        sa.ForeignKeyConstraint(
            ["content_id"],
            ["content_items.id"],
            name="fk_content_translations_content_id_content_items",
            ondelete="CASCADE",
        ),
        sa.PrimaryKeyConstraint("id", name="pk_content_translations"),
        sa.UniqueConstraint("content_id", "locale", name="uq_content_translations_parent_locale"),
    )
    op.create_index(
        "ix_content_translations_title", "content_translations", ["title"], unique=False
    )

    op.create_table(
        "stored_files",
        sa.Column("id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("storage_key", sa.String(length=255), nullable=False),
        sa.Column("original_filename", sa.String(length=255), nullable=False),
        sa.Column("mime_type", sa.String(length=100), nullable=False),
        sa.Column("size_bytes", sa.Integer(), nullable=False),
        sa.Column("sha256", sa.String(length=64), nullable=False),
        sa.Column("state", sa.String(length=16), server_default="ready", nullable=False),
        sa.Column("page_count", sa.Integer(), nullable=False),
        sa.Column("text_available", sa.Boolean(), server_default=sa.text("false"), nullable=False),
        sa.Column("created_by_user_id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column(
            "created_at", sa.DateTime(timezone=True), server_default=sa.func.now(), nullable=False
        ),
        sa.CheckConstraint("state IN ('ready', 'deleted')", name="state_allowed"),
        sa.CheckConstraint("size_bytes > 0", name="size_positive"),
        sa.CheckConstraint("page_count > 0", name="page_count_positive"),
        sa.ForeignKeyConstraint(
            ["created_by_user_id"],
            ["users.id"],
            name="fk_stored_files_created_by_user_id_users",
            ondelete="RESTRICT",
        ),
        sa.PrimaryKeyConstraint("id", name="pk_stored_files"),
        sa.UniqueConstraint("storage_key", name="uq_stored_files_storage_key"),
    )
    op.create_index("ix_stored_files_sha256", "stored_files", ["sha256"], unique=False)
    op.create_table(
        "content_files",
        sa.Column("id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("content_id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("file_id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("locale", sa.String(length=2), nullable=False),
        sa.Column("purpose", sa.String(length=24), server_default="primary_pdf", nullable=False),
        sa.Column("sort_order", sa.Integer(), server_default="0", nullable=False),
        sa.CheckConstraint("locale IN ('en', 'ar')", name="locale_allowed"),
        sa.CheckConstraint("purpose IN ('primary_pdf', 'attachment')", name="purpose_allowed"),
        sa.CheckConstraint("sort_order >= 0", name="sort_order_nonnegative"),
        sa.ForeignKeyConstraint(
            ["content_id"],
            ["content_items.id"],
            name="fk_content_files_content_id_content_items",
            ondelete="CASCADE",
        ),
        sa.ForeignKeyConstraint(
            ["file_id"],
            ["stored_files.id"],
            name="fk_content_files_file_id_stored_files",
            ondelete="RESTRICT",
        ),
        sa.PrimaryKeyConstraint("id", name="pk_content_files"),
        sa.UniqueConstraint(
            "content_id", "locale", "purpose", "sort_order", name="uq_content_files_slot"
        ),
    )
    op.create_index("ix_content_files_file_id", "content_files", ["file_id"], unique=False)

    op.create_table(
        "favorites",
        sa.Column("id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("user_id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("content_id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column(
            "created_at", sa.DateTime(timezone=True), server_default=sa.func.now(), nullable=False
        ),
        sa.ForeignKeyConstraint(
            ["user_id"],
            ["users.id"],
            name="fk_favorites_user_id_users",
            ondelete="CASCADE",
        ),
        sa.ForeignKeyConstraint(
            ["content_id"],
            ["content_items.id"],
            name="fk_favorites_content_id_content_items",
            ondelete="CASCADE",
        ),
        sa.PrimaryKeyConstraint("id", name="pk_favorites"),
        sa.UniqueConstraint("user_id", "content_id", name="uq_favorites_user_content"),
    )
    op.create_index(
        "ix_favorites_user_created", "favorites", ["user_id", "created_at"], unique=False
    )
    op.create_table(
        "recent_content_views",
        sa.Column("id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("user_id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("content_id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("view_count", sa.Integer(), server_default="1", nullable=False),
        sa.Column(
            "last_viewed_at",
            sa.DateTime(timezone=True),
            server_default=sa.func.now(),
            nullable=False,
        ),
        sa.ForeignKeyConstraint(
            ["user_id"],
            ["users.id"],
            name="fk_recent_content_views_user_id_users",
            ondelete="CASCADE",
        ),
        sa.ForeignKeyConstraint(
            ["content_id"],
            ["content_items.id"],
            name="fk_recent_content_views_content_id_content_items",
            ondelete="CASCADE",
        ),
        sa.PrimaryKeyConstraint("id", name="pk_recent_content_views"),
        sa.UniqueConstraint("user_id", "content_id", name="uq_recent_content_views_user_content"),
    )
    op.create_index(
        "ix_recent_content_views_user_last",
        "recent_content_views",
        ["user_id", "last_viewed_at"],
        unique=False,
    )


def downgrade() -> None:
    op.drop_index("ix_recent_content_views_user_last", table_name="recent_content_views")
    op.drop_table("recent_content_views")
    op.drop_index("ix_favorites_user_created", table_name="favorites")
    op.drop_table("favorites")
    op.drop_index("ix_content_files_file_id", table_name="content_files")
    op.drop_table("content_files")
    op.drop_index("ix_stored_files_sha256", table_name="stored_files")
    op.drop_table("stored_files")
    op.drop_index("ix_content_translations_title", table_name="content_translations")
    op.drop_table("content_translations")
    op.drop_index("ix_content_items_chapter_status", table_name="content_items")
    op.drop_index("ix_content_items_category_status", table_name="content_items")
    op.drop_index("ix_content_items_subject_status", table_name="content_items")
    op.drop_index("ix_content_items_kind_status", table_name="content_items")
    op.drop_table("content_items")
    op.drop_table("chapter_translations")
    op.drop_index("ix_chapters_subject_status_sort", table_name="chapters")
    op.drop_table("chapters")
    op.drop_table("educational_category_translations")
    op.drop_index("ix_educational_categories_status_sort", table_name="educational_categories")
    op.drop_table("educational_categories")
    op.drop_table("subject_translations")
    op.drop_index("ix_subjects_status_sort_order", table_name="subjects")
    op.drop_table("subjects")
