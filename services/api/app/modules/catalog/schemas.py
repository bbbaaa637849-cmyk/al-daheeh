from __future__ import annotations

from datetime import datetime
from typing import Annotated, Literal, Self
from uuid import UUID

from pydantic import BaseModel, ConfigDict, Field, field_validator, model_validator

LocaleCode = Literal["en", "ar"]
PublicationStatus = Literal["draft", "published", "archived"]
ContentKind = Literal["lesson", "book", "summary"]
FilePurpose = Literal["primary_pdf", "attachment"]
OcrStatus = Literal["not_needed", "not_requested", "queued", "processing", "completed", "failed"]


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


class SubjectCreate(BaseModel, _TranslationSetMixin):
    model_config = ConfigDict(extra="forbid")

    translations: Annotated[list[NamedTranslationInput], Field(min_length=1, max_length=2)]
    sort_order: int = Field(default=0, ge=0, le=100_000)
    status: PublicationStatus = "draft"

    @field_validator("translations")
    @classmethod
    def unique_locales(cls, value: list[NamedTranslationInput]) -> list[NamedTranslationInput]:
        return list(cls.validate_locales(value))  # type: ignore[arg-type]


class SubjectUpdate(BaseModel, _TranslationSetMixin):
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


class CategoryCreate(SubjectCreate):
    pass


class CategoryUpdate(SubjectUpdate):
    pass


class ChapterCreate(SubjectCreate):
    subject_id: UUID


class ChapterUpdate(SubjectUpdate):
    subject_id: UUID | None = None

    @model_validator(mode="after")
    def require_chapter_change(self) -> Self:
        if (
            self.subject_id is None
            and self.translations is None
            and self.sort_order is None
            and self.status is None
        ):
            raise ValueError("At least one field is required.")
        return self


class ContentCreate(BaseModel, _TranslationSetMixin):
    model_config = ConfigDict(extra="forbid")

    kind: ContentKind
    subject_id: UUID
    chapter_id: UUID | None = None
    category_id: UUID | None = None
    translations: Annotated[list[ContentTranslationInput], Field(min_length=1, max_length=2)]
    sort_order: int = Field(default=0, ge=0, le=100_000)
    status: PublicationStatus = "draft"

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
    translations: (
        Annotated[list[ContentTranslationInput], Field(min_length=1, max_length=2)] | None
    ) = None
    sort_order: int | None = Field(default=None, ge=0, le=100_000)
    status: PublicationStatus | None = None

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
        if not any(
            (
                self.subject_id is not None,
                self.chapter_id is not None,
                self.clear_chapter,
                self.category_id is not None,
                self.clear_category,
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


class SubjectAdmin(BaseModel):
    model_config = ConfigDict(extra="forbid")

    id: UUID
    status: PublicationStatus
    sort_order: int
    translations: list[NamedTranslation]
    created_at: datetime
    updated_at: datetime


class CategoryAdmin(SubjectAdmin):
    pass


class ChapterAdmin(SubjectAdmin):
    subject_id: UUID


class FileSummary(BaseModel):
    model_config = ConfigDict(extra="forbid")

    association_id: UUID
    file_id: UUID
    locale: LocaleCode
    purpose: FilePurpose
    sort_order: int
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
    subject_id: UUID
    chapter_id: UUID | None
    category_id: UUID | None
    status: PublicationStatus
    sort_order: int
    published_at: datetime | None
    translations: list[ContentTranslation]
    files: list[FileSummary]
    created_at: datetime
    updated_at: datetime


class SubjectView(BaseModel):
    model_config = ConfigDict(extra="forbid")

    id: UUID
    locale: LocaleCode
    available_locales: list[LocaleCode]
    name: str
    description: str | None


class CategoryView(SubjectView):
    pass


class ChapterView(SubjectView):
    subject_id: UUID


class ContentView(BaseModel):
    model_config = ConfigDict(extra="forbid")

    id: UUID
    kind: ContentKind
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
