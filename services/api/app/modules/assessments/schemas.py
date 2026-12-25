from __future__ import annotations

import math
import re
from datetime import datetime
from decimal import ROUND_HALF_UP, Decimal
from typing import Annotated, Literal, Self
from uuid import UUID

from pydantic import (
    BaseModel,
    ConfigDict,
    Field,
    StrictBool,
    StrictFloat,
    StrictInt,
    StrictStr,
    field_validator,
    model_validator,
)

LocaleCode = Literal["en", "ar"]
QuestionDifficulty = Literal["easy", "medium", "hard"]
QuestionType = Literal[
    "multiple_choice",
    "multi_select",
    "true_false",
    "numerical",
    "short_answer",
    "essay",
]
CognitiveLevel = Literal["recall", "comprehension", "application", "higher_order"]
TermCode = Literal["term_1", "term_2", "full_year"]
PublicationStatus = Literal["draft", "published", "archived"]
AnswerValue = StrictBool | StrictInt | StrictFloat | StrictStr | list[StrictStr]


def _clean_text(value: str, *, maximum: int) -> str:
    cleaned = value.strip()
    if not cleaned or len(cleaned) > maximum:
        raise ValueError(f"Value must contain between 1 and {maximum} characters.")
    return cleaned


def _clean_marks(value: float) -> float:
    if not math.isfinite(value):
        raise ValueError("Marks must be a finite number.")
    rounded = float(Decimal(str(value)).quantize(Decimal("0.01"), rounding=ROUND_HALF_UP))
    if rounded <= 0 or rounded > 1_000:
        raise ValueError("Marks must be greater than 0 and at most 1000.")
    return rounded


class AssessmentMediaView(BaseModel):
    model_config = ConfigDict(extra="forbid")

    id: UUID
    original_filename: str
    mime_type: str
    size_bytes: int
    width: int
    height: int
    url: str
    created_at: datetime


class QuestionGroupTranslationInput(BaseModel):
    model_config = ConfigDict(extra="forbid")

    locale: LocaleCode
    title: str
    passage_text: str

    @field_validator("title")
    @classmethod
    def clean_title(cls, value: str) -> str:
        return _clean_text(value, maximum=240)

    @field_validator("passage_text")
    @classmethod
    def clean_passage_text(cls, value: str) -> str:
        return _clean_text(value, maximum=30_000)


class QuestionGroupCreate(BaseModel):
    model_config = ConfigDict(extra="forbid")

    subject_id: UUID
    chapter_id: UUID | None = None
    lesson_id: UUID | None = None
    status: PublicationStatus = "draft"
    image_media_id: UUID | None = None
    translations: Annotated[list[QuestionGroupTranslationInput], Field(min_length=1, max_length=2)]

    @field_validator("translations")
    @classmethod
    def unique_group_locales(
        cls, value: list[QuestionGroupTranslationInput]
    ) -> list[QuestionGroupTranslationInput]:
        locales = [item.locale for item in value]
        if len(locales) != len(set(locales)):
            raise ValueError("Each passage locale may appear only once.")
        return value


class QuestionGroupUpdate(QuestionGroupCreate):
    pass


class QuestionGroupTranslationView(BaseModel):
    model_config = ConfigDict(extra="forbid")

    locale: LocaleCode
    title: str
    passage_text: str


class QuestionGroupAdmin(BaseModel):
    model_config = ConfigDict(extra="forbid")

    id: UUID
    subject_id: UUID
    chapter_id: UUID | None
    lesson_id: UUID | None
    status: PublicationStatus
    image_media_id: UUID | None
    image_url: str | None
    translations: list[QuestionGroupTranslationView]
    created_by: UUID
    created_at: datetime
    updated_at: datetime


class QuestionGroupAdminPage(BaseModel):
    model_config = ConfigDict(extra="forbid")

    items: list[QuestionGroupAdmin]
    next_cursor: str | None


class QuestionGroupView(BaseModel):
    model_config = ConfigDict(extra="forbid")

    id: UUID
    locale: LocaleCode
    title: str
    passage_text: str
    image_media_id: UUID | None = None
    image_url: str | None = None


class QuestionTranslationInput(BaseModel):
    model_config = ConfigDict(extra="forbid")

    locale: LocaleCode
    question_text: str
    explanation: str

    @field_validator("question_text")
    @classmethod
    def clean_question_text(cls, value: str) -> str:
        return _clean_text(value, maximum=10_000)

    @field_validator("explanation")
    @classmethod
    def clean_explanation(cls, value: str) -> str:
        return _clean_text(value, maximum=20_000)


class QuestionOptionTranslationInput(BaseModel):
    model_config = ConfigDict(extra="forbid")

    locale: LocaleCode
    text: str

    @field_validator("text")
    @classmethod
    def clean_text(cls, value: str) -> str:
        return _clean_text(value, maximum=1_000)


class QuestionOptionInput(BaseModel):
    model_config = ConfigDict(extra="forbid")

    key: str
    translations: Annotated[list[QuestionOptionTranslationInput], Field(min_length=1, max_length=2)]

    @field_validator("key")
    @classmethod
    def clean_key(cls, value: str) -> str:
        cleaned = value.strip()
        if re.fullmatch(r"[A-Za-z0-9_-]{1,32}", cleaned) is None:
            raise ValueError("Option keys may contain letters, numbers, underscores, and hyphens.")
        return cleaned

    @field_validator("translations")
    @classmethod
    def unique_locales(
        cls, value: list[QuestionOptionTranslationInput]
    ) -> list[QuestionOptionTranslationInput]:
        locales = [item.locale for item in value]
        if len(locales) != len(set(locales)):
            raise ValueError("Each option locale may appear only once.")
        return value


class QuestionCreate(BaseModel):
    model_config = ConfigDict(extra="forbid")

    subject_id: UUID
    chapter_id: UUID | None = None
    lesson_id: UUID | None = None
    group_id: UUID | None = None
    difficulty: QuestionDifficulty
    question_type: QuestionType
    translations: Annotated[list[QuestionTranslationInput], Field(min_length=1, max_length=2)]
    options: list[QuestionOptionInput] = Field(default_factory=list, max_length=10)
    correct_answer: AnswerValue
    unit: str | None = Field(default=None, max_length=32)
    numeric_tolerance: float | None = Field(default=None, ge=0, le=1_000_000)
    partial_credit_keywords: list[str] = Field(default_factory=list, max_length=15)
    marks: float = Field(gt=0, le=1_000)
    cognitive_level: CognitiveLevel | None = None
    source_tag: str | None = Field(default=None, max_length=160)
    exam_year: int | None = Field(default=None, ge=1950, le=2100)
    term: TermCode | None = None
    image_media_id: UUID | None = None
    status: PublicationStatus = "draft"

    @field_validator("marks")
    @classmethod
    def validate_marks(cls, value: float) -> float:
        return _clean_marks(value)

    @field_validator("numeric_tolerance")
    @classmethod
    def validate_numeric_tolerance(cls, value: float | None) -> float | None:
        if value is None:
            return None
        if not math.isfinite(value) or value < 0:
            raise ValueError("Numeric tolerance must be a finite non-negative number.")
        return float(Decimal(str(value)).quantize(Decimal("0.000001"), rounding=ROUND_HALF_UP))

    @field_validator("source_tag")
    @classmethod
    def clean_source_tag(cls, value: str | None) -> str | None:
        if value is None:
            return None
        cleaned = value.strip()
        return cleaned or None

    @field_validator("translations")
    @classmethod
    def unique_translation_locales(
        cls, value: list[QuestionTranslationInput]
    ) -> list[QuestionTranslationInput]:
        locales = [item.locale for item in value]
        if len(locales) != len(set(locales)):
            raise ValueError("Each question locale may appear only once.")
        return value

    @model_validator(mode="after")
    def validate_type_payload(self) -> Self:
        if self.unit is not None:
            self.unit = self.unit.strip() or None
        if self.unit is not None and self.question_type != "numerical":
            raise ValueError("Units are supported only for numerical questions.")
        if self.numeric_tolerance is not None and self.question_type != "numerical":
            raise ValueError("Numeric tolerance is supported only for numerical questions.")

        self.partial_credit_keywords = [item.strip() for item in self.partial_credit_keywords]
        if any(not item or len(item) > 120 for item in self.partial_credit_keywords):
            raise ValueError("Partial-credit keywords must contain 1 to 120 characters.")
        if len({item.casefold() for item in self.partial_credit_keywords}) != len(
            self.partial_credit_keywords
        ):
            raise ValueError("Partial-credit keywords must be unique.")
        if self.partial_credit_keywords and self.question_type not in {"short_answer", "essay"}:
            raise ValueError(
                "Partial-credit or rubric keywords are supported only for short-answer and essay questions."
            )

        if self.question_type in {"multiple_choice", "multi_select"}:
            if not 2 <= len(self.options) <= 10:
                raise ValueError(
                    "Choice questions require between 2 and 10 options."
                )
            keys = [option.key for option in self.options]
            if len(keys) != len(set(keys)):
                raise ValueError("Choice option keys must be unique.")
            if self.question_type == "multiple_choice":
                if not isinstance(self.correct_answer, str) or self.correct_answer not in keys:
                    raise ValueError(
                        "The correct answer must match a multiple-choice option key."
                    )
            else:
                if (
                    not isinstance(self.correct_answer, list)
                    or not self.correct_answer
                    or any(not isinstance(item, str) or item not in keys for item in self.correct_answer)
                    or len(set(self.correct_answer)) != len(self.correct_answer)
                ):
                    raise ValueError(
                        "Multi-select questions require a non-empty list of unique option keys."
                    )
                # Preserve canonical option order
                order_map = {key: idx for idx, key in enumerate(keys)}
                self.correct_answer = sorted(self.correct_answer, key=lambda key: order_map[key])
        elif self.options:
            raise ValueError(
                "Options are supported only for multiple-choice and multi-select questions."
            )
        elif self.question_type == "true_false":
            if not isinstance(self.correct_answer, bool):
                raise ValueError("True/false questions require a boolean correct answer.")
        elif self.question_type == "numerical":
            if isinstance(self.correct_answer, bool) or not isinstance(
                self.correct_answer, (int, float)
            ):
                raise ValueError("Numerical questions require a numeric correct answer.")
            if not math.isfinite(float(self.correct_answer)):
                raise ValueError("The numerical correct answer must be finite.")
        elif self.question_type == "essay":
            if not isinstance(self.correct_answer, str) or not self.correct_answer.strip():
                raise ValueError("Essay questions require a non-empty model answer.")
            cleaned = self.correct_answer.strip()
            if len(cleaned) > 20_000:
                raise ValueError("Essay model answers must not exceed 20000 characters.")
            self.correct_answer = cleaned
        elif not isinstance(self.correct_answer, str) or not self.correct_answer.strip():
            raise ValueError("Short-answer questions require a non-empty text answer.")
        else:
            cleaned = self.correct_answer.strip()
            if len(cleaned) > 2_000:
                raise ValueError("Short answers must not exceed 2000 characters.")
            self.correct_answer = cleaned
        return self


class QuestionUpdate(QuestionCreate):
    pass


class QuestionTranslationView(BaseModel):
    model_config = ConfigDict(extra="forbid")

    locale: LocaleCode
    question_text: str
    explanation: str


class QuestionOptionTranslationView(BaseModel):
    model_config = ConfigDict(extra="forbid")

    locale: LocaleCode
    text: str


class QuestionOptionAdmin(BaseModel):
    model_config = ConfigDict(extra="forbid")

    id: UUID
    key: str
    position: int
    translations: list[QuestionOptionTranslationView]


class QuestionAdmin(BaseModel):
    model_config = ConfigDict(extra="forbid")

    id: UUID
    subject_id: UUID
    chapter_id: UUID | None
    lesson_id: UUID | None
    group_id: UUID | None = None
    difficulty: QuestionDifficulty
    question_type: QuestionType
    status: PublicationStatus
    current_revision_id: UUID
    version: int
    translations: list[QuestionTranslationView]
    options: list[QuestionOptionAdmin]
    correct_answer: AnswerValue
    unit: str | None
    numeric_tolerance: float | None = None
    partial_credit_keywords: list[str]
    marks: float
    cognitive_level: CognitiveLevel | None = None
    source_tag: str | None = None
    exam_year: int | None = None
    term: TermCode | None = None
    image_media_id: UUID | None = None
    image_url: str | None = None
    created_by: UUID
    created_at: datetime
    updated_at: datetime
    published_at: datetime | None


class QuestionOptionView(BaseModel):
    model_config = ConfigDict(extra="forbid")

    id: UUID
    key: str
    text: str


class QuestionView(BaseModel):
    model_config = ConfigDict(extra="forbid")

    id: UUID
    revision_id: UUID
    subject_id: UUID
    chapter_id: UUID | None
    lesson_id: UUID | None
    group_id: UUID | None = None
    group: QuestionGroupView | None = None
    locale: LocaleCode
    available_locales: list[LocaleCode]
    difficulty: QuestionDifficulty
    question_type: QuestionType
    question_text: str
    options: list[QuestionOptionView]
    marks: float
    unit: str | None
    numeric_tolerance: float | None = None
    cognitive_level: CognitiveLevel | None = None
    source_tag: str | None = None
    exam_year: int | None = None
    term: TermCode | None = None
    image_media_id: UUID | None = None
    image_url: str | None = None


class QuestionAdminPage(BaseModel):
    model_config = ConfigDict(extra="forbid")

    items: list[QuestionAdmin]
    next_cursor: str | None


class QuestionPage(BaseModel):
    model_config = ConfigDict(extra="forbid")

    items: list[QuestionView]
    next_cursor: str | None


class QuestionSubmission(BaseModel):
    model_config = ConfigDict(extra="forbid")

    revision_id: UUID
    answer: AnswerValue


class QuestionSubmissionResult(BaseModel):
    model_config = ConfigDict(extra="forbid")

    attempt_id: UUID
    question_id: UUID
    revision_id: UUID
    is_correct: bool
    awarded_marks: float
    marks: float
    correct_answer: AnswerValue
    explanation: str


class FlatQuestionOption(BaseModel):
    model_config = ConfigDict(extra="forbid")

    key: str
    text: str


class FlatQuestionImportItem(BaseModel):
    model_config = ConfigDict(extra="forbid")

    subject_id: UUID | None = None
    chapter_id: UUID | None = None
    lesson_id: UUID | None = None
    group_id: UUID | None = None
    difficulty: QuestionDifficulty
    question_type: QuestionType
    question_text: str
    options: list[FlatQuestionOption] = Field(default_factory=list, max_length=10)
    correct_answer: AnswerValue
    explanation: str
    unit: str | None = Field(default=None, max_length=32)
    numeric_tolerance: float | None = Field(default=None, ge=0, le=1_000_000)
    partial_credit_keywords: list[str] = Field(default_factory=list, max_length=15)
    cognitive_level: CognitiveLevel | None = None
    source_tag: str | None = Field(default=None, max_length=160)
    exam_year: int | None = Field(default=None, ge=1950, le=2100)
    term: TermCode | None = None
    marks: float = Field(gt=0, le=1_000)
    status: PublicationStatus | None = None


class QuestionImportRequest(BaseModel):
    model_config = ConfigDict(extra="forbid")

    format: Literal["json", "csv"]
    locale: LocaleCode
    content: str = Field(min_length=1, max_length=2_000_000)
    default_subject_id: UUID | None = None
    default_chapter_id: UUID | None = None
    default_lesson_id: UUID | None = None
    default_group_id: UUID | None = None
    default_term: TermCode | None = None
    default_status: PublicationStatus | None = None


class QuestionImportResult(BaseModel):
    model_config = ConfigDict(extra="forbid")

    created_count: int
    questions: list[QuestionAdmin]
