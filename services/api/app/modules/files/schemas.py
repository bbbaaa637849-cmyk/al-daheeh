from __future__ import annotations

from typing import Self
from uuid import UUID

from pydantic import BaseModel, ConfigDict, Field, field_validator, model_validator

from app.modules.catalog.schemas import FilePurpose, LocaleCode, OcrStatus


def _clean_optional_label(value: str | None) -> str | None:
    if value is None:
        return None
    cleaned = " ".join(value.split())
    if not cleaned:
        return None
    if len(cleaned) > 160:
        raise ValueError("Label must contain no more than 160 characters.")
    return cleaned


class ContentFileLinkCreate(BaseModel):
    model_config = ConfigDict(extra="forbid")

    file_id: UUID
    locale: LocaleCode = "en"
    purpose: FilePurpose = "primary_pdf"
    sort_order: int = Field(default=0, ge=0, le=100_000)
    start_page: int | None = Field(default=None, ge=1)
    end_page: int | None = Field(default=None, ge=1)
    label: str | None = None

    @field_validator("label")
    @classmethod
    def clean_label(cls, value: str | None) -> str | None:
        return _clean_optional_label(value)

    @model_validator(mode="after")
    def validate_page_range(self) -> Self:
        if (
            self.start_page is not None
            and self.end_page is not None
            and self.end_page < self.start_page
        ):
            raise ValueError("end_page must be greater than or equal to start_page.")
        return self


class ContentFileUpdate(BaseModel):
    model_config = ConfigDict(extra="forbid")

    locale: LocaleCode | None = None
    purpose: FilePurpose | None = None
    sort_order: int | None = Field(default=None, ge=0, le=100_000)
    start_page: int | None = Field(default=None, ge=1)
    end_page: int | None = Field(default=None, ge=1)
    clear_page_range: bool = False
    label: str | None = None
    clear_label: bool = False

    @field_validator("label")
    @classmethod
    def clean_label(cls, value: str | None) -> str | None:
        return _clean_optional_label(value)

    @model_validator(mode="after")
    def validate_update(self) -> Self:
        if self.clear_page_range and (self.start_page is not None or self.end_page is not None):
            raise ValueError("start_page/end_page cannot be used together with clear_page_range.")
        if self.clear_label and self.label is not None:
            raise ValueError("label and clear_label cannot be used together.")
        if (
            self.start_page is not None
            and self.end_page is not None
            and self.end_page < self.start_page
        ):
            raise ValueError("end_page must be greater than or equal to start_page.")
        if not any(
            (
                self.locale is not None,
                self.purpose is not None,
                self.sort_order is not None,
                self.start_page is not None,
                self.end_page is not None,
                self.clear_page_range,
                self.label is not None,
                self.clear_label,
            )
        ):
            raise ValueError("At least one field is required.")
        return self


class OcrCapabilityView(BaseModel):
    model_config = ConfigDict(extra="forbid")

    available: bool
    provider_name: str
    version: str
    languages: str
    reason: str | None = None


class FileOcrRequest(BaseModel):
    model_config = ConfigDict(extra="forbid")

    force: bool = False


class FileOcrStatusView(BaseModel):
    model_config = ConfigDict(extra="forbid")

    file_id: UUID
    text_available: bool
    ocr_status: OcrStatus
    ocr_page_count: int
    error_detail: str | None = None


class FileOcrSearchMatch(BaseModel):
    model_config = ConfigDict(extra="forbid")

    page_number: int
    snippet: str


class FileOcrSearchResult(BaseModel):
    model_config = ConfigDict(extra="forbid")

    file_id: UUID
    query: str
    matches: list[FileOcrSearchMatch]
