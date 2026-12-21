from __future__ import annotations

from uuid import UUID

from pydantic import BaseModel, ConfigDict

from app.modules.catalog.schemas import OcrStatus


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
