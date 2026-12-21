from __future__ import annotations

from datetime import UTC, datetime
from typing import Annotated, Literal, Self
from uuid import UUID

from pydantic import BaseModel, ConfigDict, Field, field_validator, model_validator

from app.modules.assessments.schemas import (
    AnswerValue,
    LocaleCode,
    PublicationStatus,
    QuestionDifficulty,
    QuestionOptionView,
    QuestionType,
)


class QuizTranslationInput(BaseModel):
    model_config = ConfigDict(extra="forbid")

    locale: LocaleCode
    title: str
    description: str = ""

    @field_validator("title")
    @classmethod
    def clean_title(cls, value: str) -> str:
        cleaned = value.strip()
        if not cleaned or len(cleaned) > 240:
            raise ValueError("Quiz titles must contain between 1 and 240 characters.")
        return cleaned

    @field_validator("description")
    @classmethod
    def clean_description(cls, value: str) -> str:
        cleaned = value.strip()
        if len(cleaned) > 4_000:
            raise ValueError("Quiz descriptions may contain no more than 4000 characters.")
        return cleaned


class QuizCreate(BaseModel):
    model_config = ConfigDict(extra="forbid")

    subject_id: UUID
    chapter_id: UUID | None = None
    translations: Annotated[list[QuizTranslationInput], Field(min_length=1, max_length=2)]
    time_limit_minutes: int = Field(ge=1, le=480)
    number_of_questions: int = Field(ge=1, le=200)
    randomize_questions: bool = False
    randomize_options: bool = False
    passing_score_percentage: int = Field(ge=0, le=100)
    starts_at: datetime | None = None
    question_ids: Annotated[list[UUID], Field(min_length=1, max_length=200)]
    status: PublicationStatus = "draft"

    @field_validator("starts_at")
    @classmethod
    def utc_start(cls, value: datetime | None) -> datetime | None:
        if value is not None and value.tzinfo is None:
            raise ValueError("Quiz start time must include a timezone.")
        return value.astimezone(UTC) if value is not None else None

    @field_validator("translations")
    @classmethod
    def unique_locales(cls, value: list[QuizTranslationInput]) -> list[QuizTranslationInput]:
        locales = [item.locale for item in value]
        if len(locales) != len(set(locales)):
            raise ValueError("Each quiz locale may appear only once.")
        return value

    @model_validator(mode="after")
    def validate_question_selection(self) -> Self:
        if len(self.question_ids) != len(set(self.question_ids)):
            raise ValueError("Quiz question IDs must be unique.")
        if self.number_of_questions > len(self.question_ids):
            raise ValueError("The quiz cannot select more questions than its question bank.")
        return self


class QuizUpdate(QuizCreate):
    pass


class QuizQuestionSetUpdate(BaseModel):
    model_config = ConfigDict(extra="forbid")

    question_ids: Annotated[list[UUID], Field(min_length=1, max_length=200)]

    @field_validator("question_ids")
    @classmethod
    def unique_question_ids(cls, value: list[UUID]) -> list[UUID]:
        if len(value) != len(set(value)):
            raise ValueError("Quiz question IDs must be unique.")
        return value


class QuizPublicationUpdate(BaseModel):
    model_config = ConfigDict(extra="forbid")

    published: bool


class QuizTranslationView(BaseModel):
    model_config = ConfigDict(extra="forbid")

    locale: LocaleCode
    title: str
    description: str


class QuizQuestionAdmin(BaseModel):
    model_config = ConfigDict(extra="forbid")

    question_id: UUID
    question_revision_id: UUID
    position: int
    marks: int


class QuizAdmin(BaseModel):
    model_config = ConfigDict(extra="forbid")

    id: UUID
    current_revision_id: UUID
    version: int
    subject_id: UUID
    chapter_id: UUID | None
    status: PublicationStatus
    translations: list[QuizTranslationView]
    time_limit_minutes: int
    number_of_questions: int
    randomize_questions: bool
    randomize_options: bool
    passing_score_percentage: int
    starts_at: datetime | None
    questions: list[QuizQuestionAdmin]
    created_by: UUID
    created_at: datetime
    updated_at: datetime
    published_at: datetime | None


class QuizAdminPage(BaseModel):
    model_config = ConfigDict(extra="forbid")

    items: list[QuizAdmin]
    next_cursor: str | None


class QuizView(BaseModel):
    model_config = ConfigDict(extra="forbid")

    id: UUID
    revision_id: UUID
    subject_id: UUID
    chapter_id: UUID | None
    locale: LocaleCode
    available_locales: list[LocaleCode]
    title: str
    description: str
    time_limit_minutes: int
    number_of_questions: int
    randomize_questions: bool
    randomize_options: bool
    passing_score_percentage: int
    starts_at: datetime | None
    latest_submitted_attempt_id: UUID | None = None
    latest_submitted_percentage: float | None = None


class QuizPage(BaseModel):
    model_config = ConfigDict(extra="forbid")

    items: list[QuizView]
    next_cursor: str | None


class QuizAttemptQuestionView(BaseModel):
    model_config = ConfigDict(extra="forbid")

    attempt_question_id: UUID
    question_id: UUID
    revision_id: UUID
    position: int
    subject_id: UUID
    chapter_id: UUID | None
    lesson_id: UUID | None
    difficulty: QuestionDifficulty
    question_type: QuestionType
    question_text: str
    options: list[QuestionOptionView]
    marks: int
    saved_answer: AnswerValue | None


class QuizAttemptActiveView(BaseModel):
    model_config = ConfigDict(extra="forbid")

    id: UUID
    quiz_id: UUID
    quiz_revision_id: UUID
    status: Literal["active"]
    title: str
    started_at: datetime
    deadline_at: datetime
    remaining_seconds: int
    answered_questions: int
    questions: list[QuizAttemptQuestionView]


class QuizAnswerInput(BaseModel):
    model_config = ConfigDict(extra="forbid")

    answer: AnswerValue


class QuizAnswerReceipt(BaseModel):
    model_config = ConfigDict(extra="forbid")

    attempt_question_id: UUID
    saved_at: datetime


class WeakTopicView(BaseModel):
    model_config = ConfigDict(extra="forbid")

    topic_type: Literal["subject", "chapter", "lesson"]
    subject_id: UUID
    chapter_id: UUID | None
    lesson_id: UUID | None
    label: str
    wrong_answers: int
    unanswered_questions: int
    lost_marks: int


class QuizResultView(BaseModel):
    model_config = ConfigDict(extra="forbid")

    score: int
    max_score: int
    percentage: float
    passing_score_percentage: int
    passed: bool
    time_spent_seconds: int
    correct_answers: int
    wrong_answers: int
    unanswered_questions: int
    weak_topics: list[WeakTopicView]


class QuizReviewItem(BaseModel):
    model_config = ConfigDict(extra="forbid")

    attempt_question_id: UUID
    question_id: UUID
    position: int
    question_type: QuestionType
    question_text: str
    options: list[QuestionOptionView]
    submitted_answer: AnswerValue | None
    correct_answer: AnswerValue
    is_correct: bool
    awarded_marks: int
    marks: int
    explanation: str


class QuizAttemptSubmittedView(BaseModel):
    model_config = ConfigDict(extra="forbid")

    id: UUID
    quiz_id: UUID
    quiz_revision_id: UUID
    status: Literal["submitted"]
    title: str
    started_at: datetime
    deadline_at: datetime
    submitted_at: datetime
    result: QuizResultView
    review: list[QuizReviewItem]


QuizAttemptView = QuizAttemptActiveView | QuizAttemptSubmittedView
