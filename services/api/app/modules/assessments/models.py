from __future__ import annotations

from datetime import datetime
from decimal import Decimal
from typing import Any
from uuid import UUID

from sqlalchemy import (
    Boolean,
    CheckConstraint,
    DateTime,
    ForeignKey,
    Index,
    Integer,
    Numeric,
    String,
    Text,
    UniqueConstraint,
    func,
    text,
)
from sqlalchemy.dialects.postgresql import JSONB
from sqlalchemy.dialects.postgresql import UUID as PostgreSQLUUID
from sqlalchemy.orm import Mapped, mapped_column

from app.db.base import Base


class AssessmentMedia(Base):
    __tablename__ = "assessment_media"
    __table_args__ = (
        CheckConstraint(
            "mime_type IN ('image/png', 'image/jpeg', 'image/webp')",
            name="mime_type_allowed",
        ),
        CheckConstraint("size_bytes > 0", name="size_positive"),
        CheckConstraint("width > 0 AND height > 0", name="dims_positive"),
        Index("ix_assessment_media_storage_key", "storage_key"),
    )

    id: Mapped[UUID] = mapped_column(PostgreSQLUUID(as_uuid=True), primary_key=True)
    storage_key: Mapped[str] = mapped_column(String(255), nullable=False)
    original_filename: Mapped[str] = mapped_column(String(255), nullable=False)
    mime_type: Mapped[str] = mapped_column(String(64), nullable=False)
    size_bytes: Mapped[int] = mapped_column(Integer, nullable=False)
    sha256: Mapped[str] = mapped_column(String(64), nullable=False)
    width: Mapped[int] = mapped_column(Integer, nullable=False)
    height: Mapped[int] = mapped_column(Integer, nullable=False)
    created_by_user_id: Mapped[UUID] = mapped_column(
        PostgreSQLUUID(as_uuid=True),
        ForeignKey("users.id", ondelete="RESTRICT"),
        nullable=False,
    )
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), server_default=func.now())


class QuestionGroup(Base):
    __tablename__ = "question_groups"
    __table_args__ = (
        CheckConstraint("status IN ('draft', 'published', 'archived')", name="status_allowed"),
        Index("ix_question_groups_subject_status", "subject_id", "status"),
        Index("ix_question_groups_chapter_status", "chapter_id", "status"),
        Index("ix_question_groups_lesson_status", "lesson_id", "status"),
    )

    id: Mapped[UUID] = mapped_column(PostgreSQLUUID(as_uuid=True), primary_key=True)
    subject_id: Mapped[UUID] = mapped_column(
        PostgreSQLUUID(as_uuid=True),
        ForeignKey("subjects.id", ondelete="RESTRICT"),
        nullable=False,
    )
    chapter_id: Mapped[UUID | None] = mapped_column(
        PostgreSQLUUID(as_uuid=True),
        ForeignKey("chapters.id", ondelete="RESTRICT"),
    )
    lesson_id: Mapped[UUID | None] = mapped_column(
        PostgreSQLUUID(as_uuid=True),
        ForeignKey("content_items.id", ondelete="RESTRICT"),
    )
    status: Mapped[str] = mapped_column(String(16), server_default="draft")
    image_media_id: Mapped[UUID | None] = mapped_column(
        PostgreSQLUUID(as_uuid=True),
        ForeignKey("assessment_media.id", ondelete="SET NULL"),
    )
    created_by_user_id: Mapped[UUID] = mapped_column(
        PostgreSQLUUID(as_uuid=True),
        ForeignKey("users.id", ondelete="RESTRICT"),
        nullable=False,
    )
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), server_default=func.now())
    updated_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), server_default=func.now())


class QuestionGroupTranslation(Base):
    __tablename__ = "question_group_translations"
    __table_args__ = (
        CheckConstraint("locale IN ('en', 'ar')", name="locale_allowed"),
        UniqueConstraint(
            "group_id",
            "locale",
            name="uq_question_group_translations_parent_locale",
        ),
    )

    id: Mapped[UUID] = mapped_column(PostgreSQLUUID(as_uuid=True), primary_key=True)
    group_id: Mapped[UUID] = mapped_column(
        PostgreSQLUUID(as_uuid=True),
        ForeignKey("question_groups.id", ondelete="CASCADE"),
        nullable=False,
    )
    locale: Mapped[str] = mapped_column(String(2), nullable=False)
    title: Mapped[str] = mapped_column(String(240), nullable=False)
    passage_text: Mapped[str] = mapped_column(Text, nullable=False)


class Question(Base):
    __tablename__ = "questions"
    __table_args__ = (
        CheckConstraint("status IN ('draft', 'published', 'archived')", name="status_allowed"),
        Index("ix_questions_subject_status", "subject_id", "status"),
        Index("ix_questions_chapter_status", "chapter_id", "status"),
        Index("ix_questions_lesson_status", "lesson_id", "status"),
        Index("ix_questions_group_status", "group_id", "status"),
    )

    id: Mapped[UUID] = mapped_column(PostgreSQLUUID(as_uuid=True), primary_key=True)
    subject_id: Mapped[UUID] = mapped_column(
        PostgreSQLUUID(as_uuid=True),
        ForeignKey("subjects.id", ondelete="RESTRICT"),
        nullable=False,
    )
    chapter_id: Mapped[UUID | None] = mapped_column(
        PostgreSQLUUID(as_uuid=True),
        ForeignKey("chapters.id", ondelete="RESTRICT"),
    )
    lesson_id: Mapped[UUID | None] = mapped_column(
        PostgreSQLUUID(as_uuid=True),
        ForeignKey("content_items.id", ondelete="RESTRICT"),
    )
    group_id: Mapped[UUID | None] = mapped_column(
        PostgreSQLUUID(as_uuid=True),
        ForeignKey("question_groups.id", ondelete="SET NULL"),
    )
    status: Mapped[str] = mapped_column(String(16), server_default="draft")
    current_revision_id: Mapped[UUID | None] = mapped_column(
        PostgreSQLUUID(as_uuid=True),
        ForeignKey(
            "question_revisions.id",
            name="fk_questions_current_revision_id_question_revisions",
            ondelete="SET NULL",
            use_alter=True,
        ),
    )
    created_by_user_id: Mapped[UUID] = mapped_column(
        PostgreSQLUUID(as_uuid=True),
        ForeignKey("users.id", ondelete="RESTRICT"),
        nullable=False,
    )
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), server_default=func.now())
    updated_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), server_default=func.now())


class SavedQuestion(Base):
    __tablename__ = "saved_questions"
    __table_args__ = (
        UniqueConstraint("user_id", "question_id", name="uq_saved_questions_user_question"),
        Index("ix_saved_questions_user_question", "user_id", "question_id"),
    )

    id: Mapped[UUID] = mapped_column(PostgreSQLUUID(as_uuid=True), primary_key=True)
    user_id: Mapped[UUID] = mapped_column(
        PostgreSQLUUID(as_uuid=True), ForeignKey("users.id", ondelete="CASCADE"), nullable=False
    )
    question_id: Mapped[UUID] = mapped_column(
        PostgreSQLUUID(as_uuid=True), ForeignKey("questions.id", ondelete="CASCADE"), nullable=False
    )
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), server_default=func.now())


class QuestionRevision(Base):
    __tablename__ = "question_revisions"
    __table_args__ = (
        CheckConstraint("version > 0", name="version_positive"),
        CheckConstraint("difficulty IN ('easy', 'medium', 'hard')", name="difficulty_allowed"),
        CheckConstraint(
            "question_type IN ("
            "'multiple_choice', 'multi_select', 'true_false', "
            "'numerical', 'short_answer', 'essay'"
            ")",
            name="question_type_allowed",
        ),
        CheckConstraint("marks > 0 AND marks <= 1000", name="marks_allowed"),
        CheckConstraint(
            "cognitive_level IS NULL OR cognitive_level IN ("
            "'recall', 'comprehension', 'application', 'higher_order'"
            ")",
            name="cognitive_level_allowed",
        ),
        CheckConstraint(
            "exam_year IS NULL OR (exam_year >= 1950 AND exam_year <= 2100)",
            name="exam_year_range",
        ),
        CheckConstraint(
            "term IS NULL OR term IN ('term_1', 'term_2', 'full_year')",
            name="term_allowed",
        ),
        CheckConstraint(
            "numeric_tolerance IS NULL OR numeric_tolerance >= 0",
            name="numeric_tolerance_nonnegative",
        ),
        UniqueConstraint("question_id", "version", name="uq_question_revisions_question_version"),
        Index("ix_question_revisions_difficulty", "difficulty"),
        Index("ix_question_revisions_type", "question_type"),
        Index("ix_question_revisions_cognitive_level", "cognitive_level"),
        Index("ix_question_revisions_term", "term"),
        Index("ix_question_revisions_exam_year", "exam_year"),
    )

    id: Mapped[UUID] = mapped_column(PostgreSQLUUID(as_uuid=True), primary_key=True)
    question_id: Mapped[UUID] = mapped_column(
        PostgreSQLUUID(as_uuid=True),
        ForeignKey("questions.id", ondelete="CASCADE"),
        nullable=False,
    )
    version: Mapped[int] = mapped_column(Integer, nullable=False)
    difficulty: Mapped[str] = mapped_column(String(16), nullable=False)
    question_type: Mapped[str] = mapped_column(String(24), nullable=False)
    correct_answer: Mapped[Any] = mapped_column(JSONB, nullable=False)
    unit: Mapped[str | None] = mapped_column(String(32))
    numeric_tolerance: Mapped[Decimal | None] = mapped_column(Numeric(12, 6))
    partial_credit_keywords: Mapped[list[str]] = mapped_column(JSONB, nullable=False, default=list)
    marks: Mapped[Decimal] = mapped_column(Numeric(5, 2), nullable=False)
    cognitive_level: Mapped[str | None] = mapped_column(String(24))
    source_tag: Mapped[str | None] = mapped_column(String(160))
    exam_year: Mapped[int | None] = mapped_column(Integer)
    term: Mapped[str | None] = mapped_column(String(16))
    image_media_id: Mapped[UUID | None] = mapped_column(
        PostgreSQLUUID(as_uuid=True),
        ForeignKey("assessment_media.id", ondelete="SET NULL"),
    )
    created_by_user_id: Mapped[UUID] = mapped_column(
        PostgreSQLUUID(as_uuid=True),
        ForeignKey("users.id", ondelete="RESTRICT"),
        nullable=False,
    )
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), server_default=func.now())
    published_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True))


class QuestionRevisionTranslation(Base):
    __tablename__ = "question_revision_translations"
    __table_args__ = (
        CheckConstraint("locale IN ('en', 'ar')", name="locale_allowed"),
        UniqueConstraint(
            "revision_id", "locale", name="uq_question_revision_translations_parent_locale"
        ),
    )

    id: Mapped[UUID] = mapped_column(PostgreSQLUUID(as_uuid=True), primary_key=True)
    revision_id: Mapped[UUID] = mapped_column(
        PostgreSQLUUID(as_uuid=True),
        ForeignKey(
            "question_revisions.id",
            name="fk_question_rev_translations_revision_id_revisions",
            ondelete="CASCADE",
        ),
        nullable=False,
    )
    locale: Mapped[str] = mapped_column(String(2), nullable=False)
    question_text: Mapped[str] = mapped_column(Text, nullable=False)
    explanation: Mapped[str] = mapped_column(Text, nullable=False)


class QuestionOption(Base):
    __tablename__ = "question_options"
    __table_args__ = (
        CheckConstraint("position >= 0 AND position < 10", name="position_allowed"),
        UniqueConstraint("revision_id", "option_key", name="uq_question_options_revision_key"),
        UniqueConstraint("revision_id", "position", name="uq_question_options_revision_position"),
    )

    id: Mapped[UUID] = mapped_column(PostgreSQLUUID(as_uuid=True), primary_key=True)
    revision_id: Mapped[UUID] = mapped_column(
        PostgreSQLUUID(as_uuid=True),
        ForeignKey("question_revisions.id", ondelete="CASCADE"),
        nullable=False,
    )
    option_key: Mapped[str] = mapped_column(String(32), nullable=False)
    position: Mapped[int] = mapped_column(Integer, nullable=False)


class QuestionOptionTranslation(Base):
    __tablename__ = "question_option_translations"
    __table_args__ = (
        CheckConstraint("locale IN ('en', 'ar')", name="locale_allowed"),
        UniqueConstraint(
            "option_id", "locale", name="uq_question_option_translations_parent_locale"
        ),
    )

    id: Mapped[UUID] = mapped_column(PostgreSQLUUID(as_uuid=True), primary_key=True)
    option_id: Mapped[UUID] = mapped_column(
        PostgreSQLUUID(as_uuid=True),
        ForeignKey("question_options.id", ondelete="CASCADE"),
        nullable=False,
    )
    locale: Mapped[str] = mapped_column(String(2), nullable=False)
    text: Mapped[str] = mapped_column(Text, nullable=False)


class PracticeQuestionAttempt(Base):
    __tablename__ = "practice_question_attempts"
    __table_args__ = (
        CheckConstraint("awarded_marks >= 0", name="awarded_marks_nonnegative"),
        Index("ix_practice_question_attempts_user_submitted", "user_id", "submitted_at"),
        Index("ix_practice_question_attempts_submitted", "submitted_at"),
        Index("ix_practice_question_attempts_question", "question_id"),
    )

    id: Mapped[UUID] = mapped_column(PostgreSQLUUID(as_uuid=True), primary_key=True)
    question_id: Mapped[UUID] = mapped_column(
        PostgreSQLUUID(as_uuid=True),
        ForeignKey("questions.id", ondelete="RESTRICT"),
        nullable=False,
    )
    revision_id: Mapped[UUID] = mapped_column(
        PostgreSQLUUID(as_uuid=True),
        ForeignKey("question_revisions.id", ondelete="RESTRICT"),
        nullable=False,
    )
    user_id: Mapped[UUID] = mapped_column(
        PostgreSQLUUID(as_uuid=True),
        ForeignKey("users.id", ondelete="CASCADE"),
        nullable=False,
    )
    submitted_answer: Mapped[Any] = mapped_column(JSONB, nullable=False)
    is_correct: Mapped[bool] = mapped_column(Boolean, nullable=False)
    awarded_marks: Mapped[Decimal] = mapped_column(Numeric(5, 2), nullable=False)
    submitted_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), server_default=func.now()
    )


class Quiz(Base):
    __tablename__ = "quizzes"
    __table_args__ = (
        CheckConstraint("status IN ('draft', 'published', 'archived')", name="status_allowed"),
        CheckConstraint(
            "assessment_kind IN ("
            "'lesson_quiz', 'unit_exam', 'monthly_exam', "
            "'midterm_exam', 'final_exam', 'comprehensive_mock'"
            ")",
            name="assessment_kind_allowed",
        ),
        CheckConstraint(
            "term IS NULL OR term IN ('term_1', 'term_2', 'full_year')",
            name="term_allowed",
        ),
        CheckConstraint(
            "education_track IS NULL OR education_track IN "
            "('general', 'languages', 'azhar', 'technical')",
            name="education_track_allowed",
        ),
        CheckConstraint(
            "stream IS NULL OR stream IN "
            "('none', 'scientific', 'literary', 'sci_science', 'sci_math')",
            name="stream_allowed",
        ),
        Index("ix_quizzes_subject_status", "subject_id", "status"),
        Index("ix_quizzes_chapter_status", "chapter_id", "status"),
        Index("ix_quizzes_assessment_kind", "assessment_kind"),
        Index(
            "ix_quizzes_academic_scope",
            "grade_level_id",
            "education_track",
            "stream",
            "term",
        ),
    )

    id: Mapped[UUID] = mapped_column(PostgreSQLUUID(as_uuid=True), primary_key=True)
    subject_id: Mapped[UUID] = mapped_column(
        PostgreSQLUUID(as_uuid=True),
        ForeignKey("subjects.id", ondelete="RESTRICT"),
        nullable=False,
    )
    chapter_id: Mapped[UUID | None] = mapped_column(
        PostgreSQLUUID(as_uuid=True),
        ForeignKey("chapters.id", ondelete="RESTRICT"),
    )
    assessment_kind: Mapped[str] = mapped_column(String(24), server_default="lesson_quiz")
    term: Mapped[str | None] = mapped_column(String(16))
    academic_year: Mapped[str | None] = mapped_column(String(16))
    grade_level_id: Mapped[UUID | None] = mapped_column(
        PostgreSQLUUID(as_uuid=True),
        ForeignKey("grade_levels.id", ondelete="SET NULL"),
    )
    education_track: Mapped[str | None] = mapped_column(String(24))
    stream: Mapped[str | None] = mapped_column(String(24))
    status: Mapped[str] = mapped_column(String(16), server_default="draft")
    current_revision_id: Mapped[UUID | None] = mapped_column(
        PostgreSQLUUID(as_uuid=True),
        ForeignKey(
            "quiz_revisions.id",
            name="fk_quizzes_current_revision_id_quiz_revisions",
            ondelete="SET NULL",
            use_alter=True,
        ),
    )
    created_by_user_id: Mapped[UUID] = mapped_column(
        PostgreSQLUUID(as_uuid=True),
        ForeignKey("users.id", ondelete="RESTRICT"),
        nullable=False,
    )
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), server_default=func.now())
    updated_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), server_default=func.now())


class QuizRevision(Base):
    __tablename__ = "quiz_revisions"
    __table_args__ = (
        CheckConstraint("version > 0", name="version_positive"),
        CheckConstraint(
            "time_limit_minutes > 0 AND time_limit_minutes <= 480",
            name="time_limit_allowed",
        ),
        CheckConstraint(
            "number_of_questions > 0 AND number_of_questions <= 200",
            name="question_count_allowed",
        ),
        CheckConstraint(
            "passing_score_percentage >= 0 AND passing_score_percentage <= 100",
            name="passing_score_allowed",
        ),
        CheckConstraint(
            "ends_at IS NULL OR starts_at IS NULL OR ends_at > starts_at",
            name="ends_after_start",
        ),
        CheckConstraint(
            "max_attempts IS NULL OR max_attempts >= 1",
            name="max_attempts_positive",
        ),
        CheckConstraint(
            "review_policy IN ('immediate', 'after_close', 'score_only')",
            name="review_policy_allowed",
        ),
        UniqueConstraint("quiz_id", "version", name="uq_quiz_revisions_quiz_version"),
    )

    id: Mapped[UUID] = mapped_column(PostgreSQLUUID(as_uuid=True), primary_key=True)
    quiz_id: Mapped[UUID] = mapped_column(
        PostgreSQLUUID(as_uuid=True),
        ForeignKey("quizzes.id", ondelete="CASCADE"),
        nullable=False,
    )
    version: Mapped[int] = mapped_column(Integer, nullable=False)
    time_limit_minutes: Mapped[int] = mapped_column(Integer, nullable=False)
    number_of_questions: Mapped[int] = mapped_column(Integer, nullable=False)
    randomize_questions: Mapped[bool] = mapped_column(Boolean, nullable=False)
    randomize_options: Mapped[bool] = mapped_column(Boolean, nullable=False)
    passing_score_percentage: Mapped[int] = mapped_column(Integer, nullable=False)
    starts_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True))
    ends_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True))
    max_attempts: Mapped[int | None] = mapped_column(Integer)
    review_policy: Mapped[str] = mapped_column(String(16), server_default="immediate")
    created_by_user_id: Mapped[UUID] = mapped_column(
        PostgreSQLUUID(as_uuid=True),
        ForeignKey("users.id", ondelete="RESTRICT"),
        nullable=False,
    )
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), server_default=func.now())
    published_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True))


class QuizRevisionTranslation(Base):
    __tablename__ = "quiz_revision_translations"
    __table_args__ = (
        CheckConstraint("locale IN ('en', 'ar')", name="locale_allowed"),
        UniqueConstraint(
            "revision_id", "locale", name="uq_quiz_revision_translations_parent_locale"
        ),
    )

    id: Mapped[UUID] = mapped_column(PostgreSQLUUID(as_uuid=True), primary_key=True)
    revision_id: Mapped[UUID] = mapped_column(
        PostgreSQLUUID(as_uuid=True),
        ForeignKey(
            "quiz_revisions.id",
            name="fk_quiz_revision_translations_revision",
            ondelete="CASCADE",
        ),
        nullable=False,
    )
    locale: Mapped[str] = mapped_column(String(2), nullable=False)
    title: Mapped[str] = mapped_column(String(240), nullable=False)
    description: Mapped[str] = mapped_column(Text, nullable=False)


class QuizRevisionQuestion(Base):
    __tablename__ = "quiz_revision_questions"
    __table_args__ = (
        CheckConstraint("position >= 0 AND position < 200", name="position_allowed"),
        UniqueConstraint(
            "quiz_revision_id", "question_id", name="uq_quiz_revision_questions_question"
        ),
        UniqueConstraint(
            "quiz_revision_id", "position", name="uq_quiz_revision_questions_position"
        ),
    )

    id: Mapped[UUID] = mapped_column(PostgreSQLUUID(as_uuid=True), primary_key=True)
    quiz_revision_id: Mapped[UUID] = mapped_column(
        PostgreSQLUUID(as_uuid=True),
        ForeignKey(
            "quiz_revisions.id",
            name="fk_quiz_revision_questions_revision",
            ondelete="CASCADE",
        ),
        nullable=False,
    )
    question_id: Mapped[UUID] = mapped_column(
        PostgreSQLUUID(as_uuid=True),
        ForeignKey(
            "questions.id",
            name="fk_quiz_revision_questions_question",
            ondelete="RESTRICT",
        ),
        nullable=False,
    )
    question_revision_id: Mapped[UUID] = mapped_column(
        PostgreSQLUUID(as_uuid=True),
        ForeignKey(
            "question_revisions.id",
            name="fk_quiz_revision_questions_question_revision",
            ondelete="RESTRICT",
        ),
        nullable=False,
    )
    position: Mapped[int] = mapped_column(Integer, nullable=False)


class QuizAttempt(Base):
    __tablename__ = "quiz_attempts"
    __table_args__ = (
        CheckConstraint("status IN ('active', 'submitted')", name="status_allowed"),
        CheckConstraint("deadline_at > started_at", name="deadline_after_start"),
        CheckConstraint("awarded_marks IS NULL OR awarded_marks >= 0", name="awarded_nonnegative"),
        CheckConstraint("max_marks IS NULL OR max_marks > 0", name="max_positive"),
        CheckConstraint(
            "percentage IS NULL OR (percentage >= 0 AND percentage <= 100)",
            name="percentage_allowed",
        ),
        CheckConstraint(
            "time_spent_seconds IS NULL OR time_spent_seconds >= 0",
            name="time_spent_nonnegative",
        ),
        Index("ix_quiz_attempts_user_started", "user_id", "started_at"),
        Index(
            "ix_quiz_attempts_user_submitted",
            "user_id",
            "submitted_at",
            postgresql_where=text("status = 'submitted'"),
        ),
        Index(
            "ix_quiz_attempts_submitted_global",
            "submitted_at",
            postgresql_where=text("status = 'submitted'"),
        ),
        Index("ix_quiz_attempts_quiz_status", "quiz_id", "status"),
        Index(
            "uq_quiz_attempts_active_user_quiz",
            "user_id",
            "quiz_id",
            unique=True,
            postgresql_where=text("status = 'active'"),
        ),
    )

    id: Mapped[UUID] = mapped_column(PostgreSQLUUID(as_uuid=True), primary_key=True)
    quiz_id: Mapped[UUID] = mapped_column(
        PostgreSQLUUID(as_uuid=True),
        ForeignKey("quizzes.id", ondelete="RESTRICT"),
        nullable=False,
    )
    quiz_revision_id: Mapped[UUID] = mapped_column(
        PostgreSQLUUID(as_uuid=True),
        ForeignKey("quiz_revisions.id", ondelete="RESTRICT"),
        nullable=False,
    )
    user_id: Mapped[UUID] = mapped_column(
        PostgreSQLUUID(as_uuid=True),
        ForeignKey("users.id", ondelete="CASCADE"),
        nullable=False,
    )
    session_family_id: Mapped[UUID | None] = mapped_column(
        PostgreSQLUUID(as_uuid=True), nullable=True
    )
    status: Mapped[str] = mapped_column(String(16), nullable=False)
    started_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), nullable=False)
    deadline_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), nullable=False)
    submitted_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True))
    awarded_marks: Mapped[Decimal | None] = mapped_column(Numeric(8, 2))
    max_marks: Mapped[Decimal | None] = mapped_column(Numeric(8, 2))
    percentage: Mapped[Decimal | None] = mapped_column(Numeric(5, 2))
    passed: Mapped[bool | None] = mapped_column(Boolean)
    time_spent_seconds: Mapped[int | None] = mapped_column(Integer)
    correct_answers: Mapped[int | None] = mapped_column(Integer)
    wrong_answers: Mapped[int | None] = mapped_column(Integer)
    unanswered_questions: Mapped[int | None] = mapped_column(Integer)


class QuizAttemptQuestion(Base):
    __tablename__ = "quiz_attempt_questions"
    __table_args__ = (
        CheckConstraint("position >= 0 AND position < 200", name="position_allowed"),
        UniqueConstraint("attempt_id", "question_id", name="uq_quiz_attempt_questions_question"),
        UniqueConstraint("attempt_id", "position", name="uq_quiz_attempt_questions_position"),
    )

    id: Mapped[UUID] = mapped_column(PostgreSQLUUID(as_uuid=True), primary_key=True)
    attempt_id: Mapped[UUID] = mapped_column(
        PostgreSQLUUID(as_uuid=True),
        ForeignKey(
            "quiz_attempts.id",
            name="fk_quiz_attempt_questions_attempt",
            ondelete="CASCADE",
        ),
        nullable=False,
    )
    quiz_revision_question_id: Mapped[UUID] = mapped_column(
        PostgreSQLUUID(as_uuid=True),
        ForeignKey(
            "quiz_revision_questions.id",
            name="fk_quiz_attempt_questions_revision_question",
            ondelete="RESTRICT",
        ),
        nullable=False,
    )
    question_id: Mapped[UUID] = mapped_column(
        PostgreSQLUUID(as_uuid=True),
        ForeignKey(
            "questions.id",
            name="fk_quiz_attempt_questions_question",
            ondelete="RESTRICT",
        ),
        nullable=False,
    )
    question_revision_id: Mapped[UUID] = mapped_column(
        PostgreSQLUUID(as_uuid=True),
        ForeignKey(
            "question_revisions.id",
            name="fk_quiz_attempt_questions_question_revision",
            ondelete="RESTRICT",
        ),
        nullable=False,
    )
    position: Mapped[int] = mapped_column(Integer, nullable=False)
    option_order: Mapped[Any] = mapped_column(JSONB, nullable=False)


class QuizAttemptAnswer(Base):
    __tablename__ = "quiz_attempt_answers"
    __table_args__ = (
        UniqueConstraint("attempt_question_id", name="uq_quiz_attempt_answers_question"),
        CheckConstraint(
            "awarded_marks IS NULL OR awarded_marks >= 0",
            name="awarded_marks_nonnegative",
        ),
    )

    id: Mapped[UUID] = mapped_column(PostgreSQLUUID(as_uuid=True), primary_key=True)
    attempt_question_id: Mapped[UUID] = mapped_column(
        PostgreSQLUUID(as_uuid=True),
        ForeignKey(
            "quiz_attempt_questions.id",
            name="fk_quiz_attempt_answers_attempt_question",
            ondelete="CASCADE",
        ),
        nullable=False,
    )
    submitted_answer: Mapped[Any] = mapped_column(JSONB, nullable=False)
    saved_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), nullable=False)
    is_correct: Mapped[bool | None] = mapped_column(Boolean)
    awarded_marks: Mapped[Decimal | None] = mapped_column(Numeric(5, 2))
