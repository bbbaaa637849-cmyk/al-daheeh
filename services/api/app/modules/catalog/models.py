from __future__ import annotations

from datetime import datetime
from uuid import UUID

from sqlalchemy import (
    CheckConstraint,
    DateTime,
    ForeignKey,
    Index,
    Integer,
    String,
    Text,
    UniqueConstraint,
    func,
    text,
)
from sqlalchemy.dialects.postgresql import UUID as PostgreSQLUUID
from sqlalchemy.orm import Mapped, mapped_column

from app.db.base import Base


class GradeLevel(Base):
    __tablename__ = "grade_levels"
    __table_args__ = (
        UniqueConstraint("code", name="uq_grade_levels_code"),
        CheckConstraint("stage IN ('primary', 'preparatory', 'secondary')", name="stage_allowed"),
        CheckConstraint("grade_number >= 1 AND grade_number <= 12", name="grade_number_range"),
        CheckConstraint("status IN ('draft', 'published', 'archived')", name="status_allowed"),
        CheckConstraint("sort_order >= 0", name="sort_order_nonnegative"),
        Index("ix_grade_levels_stage_sort", "stage", "sort_order"),
        Index("ix_grade_levels_status_sort", "status", "sort_order"),
    )

    id: Mapped[UUID] = mapped_column(PostgreSQLUUID(as_uuid=True), primary_key=True)
    code: Mapped[str] = mapped_column(String(32), nullable=False)
    stage: Mapped[str] = mapped_column(String(24), nullable=False)
    grade_number: Mapped[int] = mapped_column(Integer, nullable=False)
    name_en: Mapped[str] = mapped_column(String(120), nullable=False)
    name_ar: Mapped[str] = mapped_column(String(120), nullable=False)
    status: Mapped[str] = mapped_column(String(16), server_default="published")
    sort_order: Mapped[int] = mapped_column(Integer, server_default="0")
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), server_default=func.now())
    updated_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), server_default=func.now())


class Subject(Base):
    __tablename__ = "subjects"
    __table_args__ = (
        CheckConstraint("status IN ('draft', 'published', 'archived')", name="status_allowed"),
        CheckConstraint("sort_order >= 0", name="sort_order_nonnegative"),
        Index("ix_subjects_status_sort_order", "status", "sort_order"),
    )

    id: Mapped[UUID] = mapped_column(PostgreSQLUUID(as_uuid=True), primary_key=True)
    status: Mapped[str] = mapped_column(String(16), server_default="draft")
    sort_order: Mapped[int] = mapped_column(Integer, server_default="0")
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), server_default=func.now())
    updated_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), server_default=func.now())


class GradeSubject(Base):
    __tablename__ = "grade_subjects"
    __table_args__ = (
        CheckConstraint(
            "education_track IN ('general', 'languages', 'azhar', 'technical')",
            name="education_track_allowed",
        ),
        CheckConstraint(
            "stream IN ('none', 'scientific', 'literary', 'sci_science', 'sci_math')",
            name="stream_allowed",
        ),
        CheckConstraint("term IN ('term_1', 'term_2', 'full_year')", name="term_allowed"),
        CheckConstraint("sort_order >= 0", name="sort_order_nonnegative"),
        Index(
            "uq_grade_subjects_scope",
            "subject_id",
            "grade_level_id",
            "education_track",
            "stream",
            "term",
            text("COALESCE(academic_year, '')"),
            unique=True,
        ),
        Index(
            "ix_grade_subjects_lookup",
            "grade_level_id",
            "education_track",
            "stream",
            "term",
        ),
        Index("ix_grade_subjects_subject_id", "subject_id"),
    )

    id: Mapped[UUID] = mapped_column(PostgreSQLUUID(as_uuid=True), primary_key=True)
    subject_id: Mapped[UUID] = mapped_column(
        PostgreSQLUUID(as_uuid=True),
        ForeignKey("subjects.id", ondelete="CASCADE"),
        nullable=False,
    )
    grade_level_id: Mapped[UUID] = mapped_column(
        PostgreSQLUUID(as_uuid=True),
        ForeignKey("grade_levels.id", ondelete="RESTRICT"),
        nullable=False,
    )
    education_track: Mapped[str] = mapped_column(String(24), server_default="general")
    stream: Mapped[str] = mapped_column(String(24), server_default="none")
    term: Mapped[str] = mapped_column(String(16), server_default="full_year")
    academic_year: Mapped[str | None] = mapped_column(String(16), nullable=True)
    sort_order: Mapped[int] = mapped_column(Integer, server_default="0")
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), server_default=func.now())
    updated_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), server_default=func.now())


class SubjectTranslation(Base):
    __tablename__ = "subject_translations"
    __table_args__ = (
        CheckConstraint("locale IN ('en', 'ar')", name="locale_allowed"),
        UniqueConstraint("subject_id", "locale", name="uq_subject_translations_parent_locale"),
    )

    id: Mapped[UUID] = mapped_column(PostgreSQLUUID(as_uuid=True), primary_key=True)
    subject_id: Mapped[UUID] = mapped_column(
        PostgreSQLUUID(as_uuid=True),
        ForeignKey("subjects.id", ondelete="CASCADE"),
        nullable=False,
    )
    locale: Mapped[str] = mapped_column(String(2))
    name: Mapped[str] = mapped_column(String(160))
    description: Mapped[str | None] = mapped_column(Text)


class EducationalCategory(Base):
    __tablename__ = "educational_categories"
    __table_args__ = (
        CheckConstraint("status IN ('draft', 'published', 'archived')", name="status_allowed"),
        CheckConstraint("sort_order >= 0", name="sort_order_nonnegative"),
        Index("ix_educational_categories_status_sort", "status", "sort_order"),
    )

    id: Mapped[UUID] = mapped_column(PostgreSQLUUID(as_uuid=True), primary_key=True)
    status: Mapped[str] = mapped_column(String(16), server_default="draft")
    sort_order: Mapped[int] = mapped_column(Integer, server_default="0")
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), server_default=func.now())
    updated_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), server_default=func.now())


class EducationalCategoryTranslation(Base):
    __tablename__ = "educational_category_translations"
    __table_args__ = (
        CheckConstraint("locale IN ('en', 'ar')", name="locale_allowed"),
        UniqueConstraint(
            "category_id", "locale", name="uq_educational_category_translations_parent_locale"
        ),
    )

    id: Mapped[UUID] = mapped_column(PostgreSQLUUID(as_uuid=True), primary_key=True)
    category_id: Mapped[UUID] = mapped_column(
        PostgreSQLUUID(as_uuid=True),
        ForeignKey(
            "educational_categories.id",
            ondelete="CASCADE",
            name="fk_category_translations_category",
        ),
        nullable=False,
    )
    locale: Mapped[str] = mapped_column(String(2))
    name: Mapped[str] = mapped_column(String(160))
    description: Mapped[str | None] = mapped_column(Text)


class Chapter(Base):
    __tablename__ = "chapters"
    __table_args__ = (
        CheckConstraint("status IN ('draft', 'published', 'archived')", name="status_allowed"),
        CheckConstraint("sort_order >= 0", name="sort_order_nonnegative"),
        CheckConstraint(
            "term IS NULL OR term IN ('term_1', 'term_2', 'full_year')",
            name="term_allowed",
        ),
        Index("ix_chapters_subject_status_sort", "subject_id", "status", "sort_order"),
        Index("ix_chapters_subject_term", "subject_id", "term"),
    )

    id: Mapped[UUID] = mapped_column(PostgreSQLUUID(as_uuid=True), primary_key=True)
    subject_id: Mapped[UUID] = mapped_column(
        PostgreSQLUUID(as_uuid=True),
        ForeignKey("subjects.id", ondelete="RESTRICT"),
        nullable=False,
    )
    term: Mapped[str | None] = mapped_column(String(16), nullable=True)
    status: Mapped[str] = mapped_column(String(16), server_default="draft")
    sort_order: Mapped[int] = mapped_column(Integer, server_default="0")
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), server_default=func.now())
    updated_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), server_default=func.now())


class ChapterTranslation(Base):
    __tablename__ = "chapter_translations"
    __table_args__ = (
        CheckConstraint("locale IN ('en', 'ar')", name="locale_allowed"),
        UniqueConstraint("chapter_id", "locale", name="uq_chapter_translations_parent_locale"),
    )

    id: Mapped[UUID] = mapped_column(PostgreSQLUUID(as_uuid=True), primary_key=True)
    chapter_id: Mapped[UUID] = mapped_column(
        PostgreSQLUUID(as_uuid=True),
        ForeignKey("chapters.id", ondelete="CASCADE"),
        nullable=False,
    )
    locale: Mapped[str] = mapped_column(String(2))
    name: Mapped[str] = mapped_column(String(160))
    description: Mapped[str | None] = mapped_column(Text)


class ContentItem(Base):
    __tablename__ = "content_items"
    __table_args__ = (
        CheckConstraint("kind IN ('lesson', 'book', 'summary')", name="kind_allowed"),
        CheckConstraint(
            "resource_type IS NULL OR resource_type IN ("
            "'ministry_book', 'external_book', 'teacher_notes', 'revision_summary', "
            "'question_bank_pdf', 'past_exam', 'answer_key'"
            ")",
            name="resource_type_allowed",
        ),
        CheckConstraint(
            "term IS NULL OR term IN ('term_1', 'term_2', 'full_year')",
            name="term_allowed",
        ),
        CheckConstraint("status IN ('draft', 'published', 'archived')", name="status_allowed"),
        CheckConstraint("sort_order >= 0", name="sort_order_nonnegative"),
        Index("ix_content_items_kind_status", "kind", "status"),
        Index("ix_content_items_resource_type_status", "resource_type", "status"),
        Index("ix_content_items_subject_status", "subject_id", "status"),
        Index("ix_content_items_category_status", "category_id", "status"),
        Index("ix_content_items_chapter_status", "chapter_id", "status"),
        Index("ix_content_items_term", "term"),
        Index("ix_content_items_academic_year", "academic_year"),
    )

    id: Mapped[UUID] = mapped_column(PostgreSQLUUID(as_uuid=True), primary_key=True)
    kind: Mapped[str] = mapped_column(String(16))
    resource_type: Mapped[str | None] = mapped_column(String(32), nullable=True)
    term: Mapped[str | None] = mapped_column(String(16), nullable=True)
    academic_year: Mapped[str | None] = mapped_column(String(16), nullable=True)
    author_or_source: Mapped[str | None] = mapped_column(String(160), nullable=True)
    subject_id: Mapped[UUID] = mapped_column(
        PostgreSQLUUID(as_uuid=True),
        ForeignKey("subjects.id", ondelete="RESTRICT"),
        nullable=False,
    )
    chapter_id: Mapped[UUID | None] = mapped_column(
        PostgreSQLUUID(as_uuid=True), ForeignKey("chapters.id", ondelete="RESTRICT")
    )
    category_id: Mapped[UUID | None] = mapped_column(
        PostgreSQLUUID(as_uuid=True),
        ForeignKey("educational_categories.id", ondelete="RESTRICT"),
    )
    status: Mapped[str] = mapped_column(String(16), server_default="draft")
    sort_order: Mapped[int] = mapped_column(Integer, server_default="0")
    published_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True))
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), server_default=func.now())
    updated_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), server_default=func.now())


class ContentTranslation(Base):
    __tablename__ = "content_translations"
    __table_args__ = (
        CheckConstraint("locale IN ('en', 'ar')", name="locale_allowed"),
        UniqueConstraint("content_id", "locale", name="uq_content_translations_parent_locale"),
        Index("ix_content_translations_title", "title"),
    )

    id: Mapped[UUID] = mapped_column(PostgreSQLUUID(as_uuid=True), primary_key=True)
    content_id: Mapped[UUID] = mapped_column(
        PostgreSQLUUID(as_uuid=True),
        ForeignKey("content_items.id", ondelete="CASCADE"),
        nullable=False,
    )
    locale: Mapped[str] = mapped_column(String(2))
    title: Mapped[str] = mapped_column(String(240))
    description: Mapped[str | None] = mapped_column(Text)
    body: Mapped[str | None] = mapped_column(Text)
