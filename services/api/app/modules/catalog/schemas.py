from __future__ import annotations

import re
from datetime import datetime
from typing import Annotated, Literal, Self
from uuid import UUID

from pydantic import BaseModel, ConfigDict, Field, field_validator, model_validator

LocaleCode = Literal["en", "ar"]
PublicationStatus = Literal["draft", "published", "archived"]
ContentKind = Literal["lesson", "book", "summary"]
ResourceType = Literal[
    "ministry_book",
    "external_book",
    "teacher_notes",
    "revision_summary",
    "question_bank_pdf",
    "past_exam",
    "answer_key",
]
FilePurpose = Literal["primary_pdf", "attachment"]
OcrStatus = Literal["not_needed", "not_requested", "queued", "processing", "completed", "failed"]
RagIndexStatus = Literal["not_indexed", "queued", "processing", "indexed", "failed"]
EducationTrack = Literal["general", "languages", "azhar", "technical"]
EducationStage = Literal["primary", "preparatory", "secondary"]
AcademicStream = Literal["none", "scientific", "literary", "sci_science", "sci_math"]
AcademicTerm = Literal["term_1", "term_2", "full_year"]

_GRADE_CODE_PATTERN = re.compile(r"^[a-z0-9_]{2,32}$")
_ACADEMIC_YEAR_PATTERN = re.compile(r"^(\d{4})[-/](\d{4})$")


def _clean_required(value: str, *, maximum: int) -> str:
    cleaned = " ".join(value.split())
    if not cleaned or len(cleaned) > maximum:
        raise ValueError(f"Value must contain between 1 and {maximum} characters.")
    return cleaned


def _clean_optional(value: str | None, *, maximum: int) -> str | None:
    if value is None:
        return None
    cleaned = value.strip()
    if not cleaned:
        return None
    if len(cleaned) > maximum:
        raise ValueError(f"Value must contain no more than {maximum} characters.")
    return cleaned


def _clean_academic_year(value: str | None) -> str | None:
    if value is None:
        return None
    cleaned = value.strip()
    if not cleaned:
        return None
    match = _ACADEMIC_YEAR_PATTERN.fullmatch(cleaned)
    if match is None:
        raise ValueError("Academic year must use the format YYYY-YYYY (for example, 2025-2026).")
    start_year, end_year = int(match.group(1)), int(match.group(2))
    if end_year != start_year + 1:
        raise ValueError("Academic year end must be one year after start (for example, 2025-2026).")
    return f"{start_year}-{end_year}"


class GradeLevelCreate(BaseModel):
    model_config = ConfigDict(extra="forbid")

    code: str
    stage: EducationStage
    grade_number: int = Field(ge=1, le=12)
    name_en: str
    name_ar: str
    sort_order: int = Field(default=0, ge=0, le=100_000)
    status: PublicationStatus = "published"

    @field_validator("code")
    @classmethod
    def clean_code(cls, value: str) -> str:
        cleaned = value.strip().lower()
        if _GRADE_CODE_PATTERN.fullmatch(cleaned) is None:
            raise ValueError("Grade code must use 2 to 32 lowercase letters, digits, or underscores.")
        return cleaned

    @field_validator("name_en", "name_ar")
    @classmethod
    def clean_grade_name(cls, value: str) -> str:
        return _clean_required(value, maximum=120)


class GradeLevelUpdate(BaseModel):
    model_config = ConfigDict(extra="forbid")

    code: str | None = None
    stage: EducationStage | None = None
    grade_number: int | None = Field(default=None, ge=1, le=12)
    name_en: str | None = None
    name_ar: str | None = None
    sort_order: int | None = Field(default=None, ge=0, le=100_000)
    status: PublicationStatus | None = None

    @field_validator("code")
    @classmethod
    def clean_code(cls, value: str | None) -> str | None:
        if value is None:
            return None
        cleaned = value.strip().lower()
        if _GRADE_CODE_PATTERN.fullmatch(cleaned) is None:
            raise ValueError("Grade code must use 2 to 32 lowercase letters, digits, or underscores.")
        return cleaned

    @field_validator("name_en", "name_ar")
    @classmethod
    def clean_grade_name(cls, value: str | None) -> str | None:
        return None if value is None else _clean_required(value, maximum=120)

    @model_validator(mode="after")
    def require_change(self) -> Self:
        if all(
            value is None
            for value in (
                self.code,
                self.stage,
                self.grade_number,
                self.name_en,
                self.name_ar,
                self.sort_order,
                self.status,
            )
        ):
            raise ValueError("At least one field is required.")
        return self


class SubjectAcademicMappingInput(BaseModel):
    model_config = ConfigDict(extra="forbid")

    grade_level_id: UUID
    education_track: EducationTrack = "general"
    stream: AcademicStream = "none"
    term: AcademicTerm = "full_year"
    academic_year: str | None = None
    sort_order: int = Field(default=0, ge=0, le=100_000)

    @field_validator("academic_year")
    @classmethod
    def clean_academic_year(cls, value: str | None) -> str | None:
        return _clean_academic_year(value)


class SubjectAcademicMapping(BaseModel):
    model_config = ConfigDict(extra="forbid")

    id: UUID
    grade_level_id: UUID
    grade_code: str
    stage: EducationStage
    grade_number: int
    grade_name_en: str
    grade_name_ar: str
    education_track: EducationTrack
    stream: AcademicStream
    term: AcademicTerm
    academic_year: str | None
    sort_order: int


def _validate_unique_mappings(
    mappings: list[SubjectAcademicMappingInput],
) -> list[SubjectAcademicMappingInput]:
    seen: set[tuple[UUID, str, str, str, str]] = set()
    for item in mappings:
        key = (
            item.grade_level_id,
            item.education_track,
            item.stream,
            item.term,
            item.academic_year or "",
        )
        if key in seen:
            raise ValueError("Duplicate academic mapping for the same grade, track, stream, term, and academic year.")
        seen.add(key)
    return mappings


class NamedTranslationInput(BaseModel):
    model_config = ConfigDict(extra="forbid")

    locale: LocaleCode
    name: str
    description: str | None = None

    @field_validator("name")
    @classmethod
    def clean_name(cls, value: str) -> str:
        return _clean_required(value, maximum=160)

    @field_validator("description")
    @classmethod
    def clean_description(cls, value: str | None) -> str | None:
        return _clean_optional(value, maximum=4000)


class ContentTranslationInput(BaseModel):
    model_config = ConfigDict(extra="forbid")

    locale: LocaleCode
    title: str
    description: str | None = None
    body: str | None = None

    @field_validator("title")
    @classmethod
    def clean_title(cls, value: str) -> str:
        return _clean_required(value, maximum=240)

    @field_validator("description")
    @classmethod
    def clean_description(cls, value: str | None) -> str | None:
        return _clean_optional(value, maximum=4000)

    @field_validator("body")
    @classmethod
    def clean_body(cls, value: str | None) -> str | None:
        return _clean_optional(value, maximum=200_000)


class _TranslationSetMixin:
    @staticmethod
    def validate_locales(
        translations: list[NamedTranslationInput] | list[ContentTranslationInput],
    ) -> list[NamedTranslationInput] | list[ContentTranslationInput]:
        locales = [item.locale for item in translations]
        if len(locales) != len(set(locales)):
            raise ValueError("Each locale may appear only once.")
        return translations


class _NamedEntityCreate(BaseModel, _TranslationSetMixin):
    model_config = ConfigDict(extra="forbid")

    translations: Annotated[list[NamedTranslationInput], Field(min_length=1, max_length=2)]
    sort_order: int = Field(default=0, ge=0, le=100_000)
    status: PublicationStatus = "draft"

    @field_validator("translations")
    @classmethod
    def unique_locales(cls, value: list[NamedTranslationInput]) -> list[NamedTranslationInput]:
        return list(cls.validate_locales(value))  # type: ignore[arg-type]


class _NamedEntityUpdate(BaseModel, _TranslationSetMixin):
    model_config = ConfigDict(extra="forbid")

    translations: (
        Annotated[list[NamedTranslationInput], Field(min_length=1, max_length=2)] | None
    ) = None
    sort_order: int | None = Field(default=None, ge=0, le=100_000)
    status: PublicationStatus | None = None

    @field_validator("translations")
    @classmethod
    def unique_locales(
        cls, value: list[NamedTranslationInput] | None
    ) -> list[NamedTranslationInput] | None:
        return None if value is None else list(cls.validate_locales(value))  # type: ignore[arg-type]

    @model_validator(mode="after")
    def require_change(self) -> Self:
        if self.translations is None and self.sort_order is None and self.status is None:
            raise ValueError("At least one field is required.")
        return self


class SubjectCreate(_NamedEntityCreate):
    academic_mappings: Annotated[
        list[SubjectAcademicMappingInput], Field(default_factory=list, max_length=64)
    ] = Field(default_factory=list)

    @field_validator("academic_mappings")
    @classmethod
    def unique_mappings(
        cls, value: list[SubjectAcademicMappingInput]
    ) -> list[SubjectAcademicMappingInput]:
        return _validate_unique_mappings(value)


class SubjectUpdate(BaseModel, _TranslationSetMixin):
    model_config = ConfigDict(extra="forbid")

    translations: (
        Annotated[list[NamedTranslationInput], Field(min_length=1, max_length=2)] | None
    ) = None
    sort_order: int | None = Field(default=None, ge=0, le=100_000)
    status: PublicationStatus | None = None
    academic_mappings: Annotated[list[SubjectAcademicMappingInput], Field(max_length=64)] | None = (
        None
    )

    @field_validator("translations")
    @classmethod
    def unique_locales(
        cls, value: list[NamedTranslationInput] | None
    ) -> list[NamedTranslationInput] | None:
        return None if value is None else list(cls.validate_locales(value))  # type: ignore[arg-type]

    @field_validator("academic_mappings")
    @classmethod
    def unique_mappings(
        cls, value: list[SubjectAcademicMappingInput] | None
    ) -> list[SubjectAcademicMappingInput] | None:
        return None if value is None else _validate_unique_mappings(value)

    @model_validator(mode="after")
    def require_change(self) -> Self:
        if (
            self.translations is None
            and self.sort_order is None
            and self.status is None
            and self.academic_mappings is None
        ):
            raise ValueError("At least one field is required.")
        return self


class CategoryCreate(_NamedEntityCreate):
    pass


class CategoryUpdate(_NamedEntityUpdate):
    pass


class ChapterCreate(_NamedEntityCreate):
    subject_id: UUID
    term: AcademicTerm | None = None


class ChapterUpdate(BaseModel, _TranslationSetMixin):
    model_config = ConfigDict(extra="forbid")

    subject_id: UUID | None = None
    term: AcademicTerm | None = None
    clear_term: bool = False
    translations: (
        Annotated[list[NamedTranslationInput], Field(min_length=1, max_length=2)] | None
    ) = None
    sort_order: int | None = Field(default=None, ge=0, le=100_000)
    status: PublicationStatus | None = None

    @field_validator("translations")
    @classmethod
    def unique_locales(
        cls, value: list[NamedTranslationInput] | None
    ) -> list[NamedTranslationInput] | None:
        return None if value is None else list(cls.validate_locales(value))  # type: ignore[arg-type]

    @model_validator(mode="after")
    def require_chapter_change(self) -> Self:
        if self.term is not None and self.clear_term:
            raise ValueError("term and clear_term cannot be used together.")
        if (
            self.subject_id is None
            and self.term is None
            and not self.clear_term
            and self.translations is None
            and self.sort_order is None
            and self.status is None
        ):
            raise ValueError("At least one field is required.")
        return self


class ContentCreate(BaseModel, _TranslationSetMixin):
    model_config = ConfigDict(extra="forbid")

    kind: ContentKind
    resource_type: ResourceType | None = None
    term: AcademicTerm | None = None
    academic_year: str | None = None
    author_or_source: str | None = None
    subject_id: UUID
    chapter_id: UUID | None = None
    category_id: UUID | None = None
    translations: Annotated[list[ContentTranslationInput], Field(min_length=1, max_length=2)]
    sort_order: int = Field(default=0, ge=0, le=100_000)
    status: PublicationStatus = "draft"

    @field_validator("academic_year")
    @classmethod
    def clean_academic_year(cls, value: str | None) -> str | None:
        return _clean_academic_year(value)

    @field_validator("author_or_source")
    @classmethod
    def clean_author_or_source(cls, value: str | None) -> str | None:
        return _clean_optional(value, maximum=160)

    @field_validator("translations")
    @classmethod
    def unique_locales(cls, value: list[ContentTranslationInput]) -> list[ContentTranslationInput]:
        return list(cls.validate_locales(value))  # type: ignore[arg-type]


class ContentUpdate(BaseModel, _TranslationSetMixin):
    model_config = ConfigDict(extra="forbid")

    subject_id: UUID | None = None
    chapter_id: UUID | None = None
    clear_chapter: bool = False
    category_id: UUID | None = None
    clear_category: bool = False
    resource_type: ResourceType | None = None
    clear_resource_type: bool = False
    term: AcademicTerm | None = None
    clear_term: bool = False
    academic_year: str | None = None
    clear_academic_year: bool = False
    author_or_source: str | None = None
    clear_author_or_source: bool = False
    translations: (
        Annotated[list[ContentTranslationInput], Field(min_length=1, max_length=2)] | None
    ) = None
    sort_order: int | None = Field(default=None, ge=0, le=100_000)
    status: PublicationStatus | None = None

    @field_validator("academic_year")
    @classmethod
    def clean_academic_year(cls, value: str | None) -> str | None:
        return _clean_academic_year(value)

    @field_validator("author_or_source")
    @classmethod
    def clean_author_or_source(cls, value: str | None) -> str | None:
        return _clean_optional(value, maximum=160)

    @field_validator("translations")
    @classmethod
    def unique_locales(
        cls, value: list[ContentTranslationInput] | None
    ) -> list[ContentTranslationInput] | None:
        return None if value is None else list(cls.validate_locales(value))  # type: ignore[arg-type]

    @model_validator(mode="after")
    def validate_update(self) -> Self:
        if self.chapter_id is not None and self.clear_chapter:
            raise ValueError("chapter_id and clear_chapter cannot be used together.")
        if self.category_id is not None and self.clear_category:
            raise ValueError("category_id and clear_category cannot be used together.")
        if self.resource_type is not None and self.clear_resource_type:
            raise ValueError("resource_type and clear_resource_type cannot be used together.")
        if self.term is not None and self.clear_term:
            raise ValueError("term and clear_term cannot be used together.")
        if self.academic_year is not None and self.clear_academic_year:
            raise ValueError("academic_year and clear_academic_year cannot be used together.")
        if self.author_or_source is not None and self.clear_author_or_source:
            raise ValueError("author_or_source and clear_author_or_source cannot be used together.")
        if not any(
            (
                self.subject_id is not None,
                self.chapter_id is not None,
                self.clear_chapter,
                self.category_id is not None,
                self.clear_category,
                self.resource_type is not None,
                self.clear_resource_type,
                self.term is not None,
                self.clear_term,
                self.academic_year is not None,
                self.clear_academic_year,
                self.author_or_source is not None,
                self.clear_author_or_source,
                self.translations is not None,
                self.sort_order is not None,
                self.status is not None,
            )
        ):
            raise ValueError("At least one field is required.")
        return self


class NamedTranslation(BaseModel):
    model_config = ConfigDict(extra="forbid")

    locale: LocaleCode
    name: str
    description: str | None


class ContentTranslation(BaseModel):
    model_config = ConfigDict(extra="forbid")

    locale: LocaleCode
    title: str
    description: str | None
    body: str | None


class GradeLevelAdmin(BaseModel):
    model_config = ConfigDict(extra="forbid")

    id: UUID
    code: str
    stage: EducationStage
    grade_number: int
    name_en: str
    name_ar: str
    status: PublicationStatus
    sort_order: int
    created_at: datetime
    updated_at: datetime


class GradeLevelView(BaseModel):
    model_config = ConfigDict(extra="forbid")

    id: UUID
    code: str
    stage: EducationStage
    grade_number: int
    locale: LocaleCode
    name: str
    name_en: str
    name_ar: str


class SubjectAdmin(BaseModel):
    model_config = ConfigDict(extra="forbid")

    id: UUID
    status: PublicationStatus
    sort_order: int
    translations: list[NamedTranslation]
    academic_mappings: list[SubjectAcademicMapping] = Field(default_factory=list)
    created_at: datetime
    updated_at: datetime


class CategoryAdmin(BaseModel):
    model_config = ConfigDict(extra="forbid")

    id: UUID
    status: PublicationStatus
    sort_order: int
    translations: list[NamedTranslation]
    created_at: datetime
    updated_at: datetime


class ChapterAdmin(CategoryAdmin):
    subject_id: UUID
    term: AcademicTerm | None = None


class FileSummary(BaseModel):
    model_config = ConfigDict(extra="forbid")

    association_id: UUID
    file_id: UUID
    locale: LocaleCode
    purpose: FilePurpose
    sort_order: int
    start_page: int | None = None
    end_page: int | None = None
    label: str | None = None
    original_filename: str
    mime_type: str
    size_bytes: int
    sha256: str
    page_count: int
    text_available: bool
    ocr_status: OcrStatus = "not_needed"


class ContentAdmin(BaseModel):
    model_config = ConfigDict(extra="forbid")

    id: UUID
    kind: ContentKind
    resource_type: ResourceType | None = None
    term: AcademicTerm | None = None
    academic_year: str | None = None
    author_or_source: str | None = None
    subject_id: UUID
    chapter_id: UUID | None
    category_id: UUID | None
    status: PublicationStatus
    sort_order: int
    published_at: datetime | None
    translations: list[ContentTranslation]
    files: list[FileSummary]
    rag_indexed: bool = False
    rag_status: RagIndexStatus = "not_indexed"
    rag_chunk_count: int = 0
    created_at: datetime
    updated_at: datetime


class SubjectView(BaseModel):
    model_config = ConfigDict(extra="forbid")

    id: UUID
    locale: LocaleCode
    available_locales: list[LocaleCode]
    name: str
    description: str | None
    academic_mappings: list[SubjectAcademicMapping] = Field(default_factory=list)


class CategoryView(BaseModel):
    model_config = ConfigDict(extra="forbid")

    id: UUID
    locale: LocaleCode
    available_locales: list[LocaleCode]
    name: str
    description: str | None


class ChapterView(CategoryView):
    subject_id: UUID
    term: AcademicTerm | None = None


class ContentView(BaseModel):
    model_config = ConfigDict(extra="forbid")

    id: UUID
    kind: ContentKind
    resource_type: ResourceType | None = None
    term: AcademicTerm | None = None
    academic_year: str | None = None
    author_or_source: str | None = None
    subject_id: UUID
    chapter_id: UUID | None
    category_id: UUID | None
    locale: LocaleCode
    available_locales: list[LocaleCode]
    title: str
    description: str | None
    body: str | None
    files: list[FileSummary]
    is_favorite: bool


class SubjectPage(BaseModel):
    model_config = ConfigDict(extra="forbid")

    items: list[SubjectView]
    next_cursor: str | None


class GradeLevelPage(BaseModel):
    model_config = ConfigDict(extra="forbid")

    items: list[GradeLevelView]
    next_cursor: str | None


class CategoryPage(BaseModel):
    model_config = ConfigDict(extra="forbid")

    items: list[CategoryView]
    next_cursor: str | None


class ChapterPage(BaseModel):
    model_config = ConfigDict(extra="forbid")

    items: list[ChapterView]
    next_cursor: str | None


class ContentPage(BaseModel):
    model_config = ConfigDict(extra="forbid")

    items: list[ContentView]
    next_cursor: str | None


class SubjectAdminPage(BaseModel):
    model_config = ConfigDict(extra="forbid")

    items: list[SubjectAdmin]
    next_cursor: str | None


class GradeLevelAdminPage(BaseModel):
    model_config = ConfigDict(extra="forbid")

    items: list[GradeLevelAdmin]
    next_cursor: str | None


class CategoryAdminPage(BaseModel):
    model_config = ConfigDict(extra="forbid")

    items: list[CategoryAdmin]
    next_cursor: str | None


class ChapterAdminPage(BaseModel):
    model_config = ConfigDict(extra="forbid")

    items: list[ChapterAdmin]
    next_cursor: str | None


class ContentAdminPage(BaseModel):
    model_config = ConfigDict(extra="forbid")

    items: list[ContentAdmin]
    next_cursor: str | None
