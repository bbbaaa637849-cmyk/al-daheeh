from __future__ import annotations

import math
import re
from datetime import datetime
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
QuestionType = Literal["multiple_choice", "true_false", "numerical", "short_answer"]
PublicationStatus = Literal["draft", "published", "archived"]
AnswerValue = StrictBool | StrictInt | StrictFloat | StrictStr


def _clean_text(value: str, *, maximum: int) -> str:
    cleaned = value.strip()
    if not cleaned or len(cleaned) > maximum:
        raise ValueError(f"Value must contain between 1 and {maximum} characters.")
    return cleaned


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
    difficulty: QuestionDifficulty
    question_type: QuestionType
    translations: Annotated[list[QuestionTranslationInput], Field(min_length=1, max_length=2)]
    options: list[QuestionOptionInput] = Field(default_factory=list, max_length=10)
    correct_answer: AnswerValue
    unit: str | None = Field(default=None, max_length=32)
    partial_credit_keywords: list[str] = Field(default_factory=list, max_length=10)
    marks: int = Field(ge=1, le=1_000)
    status: PublicationStatus = "draft"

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
        self.partial_credit_keywords = [item.strip() for item in self.partial_credit_keywords]
        if any(not item or len(item) > 80 for item in self.partial_credit_keywords):
            raise ValueError("Partial-credit keywords must contain 1 to 80 characters.")
        if len({item.casefold() for item in self.partial_credit_keywords}) != len(
            self.partial_credit_keywords
        ):
            raise ValueError("Partial-credit keywords must be unique.")
        if self.partial_credit_keywords and self.question_type != "short_answer":
            raise ValueError("Partial credit is supported only for short-answer questions.")
        if self.question_type == "multiple_choice":
            if not 2 <= len(self.options) <= 10:
                raise ValueError("Multiple-choice questions require between 2 and 10 options.")
            keys = [option.key for option in self.options]
            if len(keys) != len(set(keys)):
                raise ValueError("Multiple-choice option keys must be unique.")
            if not isinstance(self.correct_answer, str) or self.correct_answer not in keys:
                raise ValueError("The correct answer must match a multiple-choice option key.")
        elif self.options:
            raise ValueError("Options are supported only for multiple-choice questions.")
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
        elif not isinstance(self.correct_answer, str) or not self.correct_answer.strip():
            raise ValueError("Short-answer questions require a non-empty text answer.")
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
    difficulty: QuestionDifficulty
    question_type: QuestionType
    status: PublicationStatus
    current_revision_id: UUID
    version: int
    translations: list[QuestionTranslationView]
    options: list[QuestionOptionAdmin]
    correct_answer: AnswerValue
    unit: str | None
    partial_credit_keywords: list[str]
    marks: int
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
    locale: LocaleCode
    available_locales: list[LocaleCode]
    difficulty: QuestionDifficulty
    question_type: QuestionType
    question_text: str
    options: list[QuestionOptionView]
    marks: int
    unit: str | None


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
    awarded_marks: int
    marks: int
    correct_answer: AnswerValue
    explanation: str


class FlatQuestionOption(BaseModel):
    model_config = ConfigDict(extra="forbid")

    key: str
    text: str


class FlatQuestionImportItem(BaseModel):
    model_config = ConfigDict(extra="forbid")

    subject_id: UUID
    chapter_id: UUID | None = None
    lesson_id: UUID | None = None
    difficulty: QuestionDifficulty
    question_type: QuestionType
    question_text: str
    options: list[FlatQuestionOption] = Field(default_factory=list, max_length=10)
    correct_answer: AnswerValue
    explanation: str
    marks: int = Field(ge=1, le=1_000)
    status: PublicationStatus = "draft"


class QuestionImportRequest(BaseModel):
    model_config = ConfigDict(extra="forbid")

    format: Literal["json", "csv"]
    locale: LocaleCode
    content: str = Field(min_length=1, max_length=2_000_000)


class QuestionImportResult(BaseModel):
    model_config = ConfigDict(extra="forbid")

    created_count: int
    questions: list[QuestionAdmin]
