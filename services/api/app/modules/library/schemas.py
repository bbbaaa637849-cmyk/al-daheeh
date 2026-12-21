from __future__ import annotations

from datetime import UTC, datetime
from typing import Literal, Self
from uuid import UUID

from pydantic import BaseModel, ConfigDict, Field, field_validator, model_validator


class ReadingProgressUpdate(BaseModel):
    model_config = ConfigDict(extra="forbid")

    current_page: int = Field(ge=1)


class ReadingProgressView(BaseModel):
    model_config = ConfigDict(extra="forbid")

    content_file_id: UUID
    last_page: int
    furthest_page: int
    page_count: int
    progress_percentage: float
    updated_at: datetime | None


class PageBookmarkView(BaseModel):
    model_config = ConfigDict(extra="forbid")

    id: UUID
    content_file_id: UUID
    page_number: int
    created_at: datetime


class PageBookmarkList(BaseModel):
    model_config = ConfigDict(extra="forbid")

    items: list[PageBookmarkView]


class BookmarkSyncOperation(BaseModel):
    model_config = ConfigDict(extra="forbid")

    page_number: int = Field(ge=1)
    action: Literal["add", "remove"]
    client_timestamp: datetime

    @field_validator("client_timestamp")
    @classmethod
    def require_timezone_aware(cls, value: datetime) -> datetime:
        if value.tzinfo is None or value.utcoffset() is None:
            raise ValueError("client_timestamp must include a timezone offset.")
        return value.astimezone(UTC)


class ReadingStateSyncRequest(BaseModel):
    model_config = ConfigDict(extra="forbid")

    client_mutation_id: UUID
    last_page: int | None = Field(default=None, ge=1)
    furthest_page: int | None = Field(default=None, ge=1)
    client_updated_at: datetime | None = None
    bookmark_operations: list[BookmarkSyncOperation] = Field(default_factory=list, max_length=100)

    @field_validator("client_updated_at")
    @classmethod
    def require_aware_updated_at(cls, value: datetime | None) -> datetime | None:
        if value is None:
            return None
        if value.tzinfo is None or value.utcoffset() is None:
            raise ValueError("client_updated_at must include a timezone offset.")
        return value.astimezone(UTC)


class ReadingStateSyncResult(BaseModel):
    model_config = ConfigDict(extra="forbid")

    client_mutation_id: UUID
    applied: bool
    progress: ReadingProgressView
    bookmarks: list[PageBookmarkView]


class WorkspaceBookmarkView(PageBookmarkView):
    content_id: UUID
    content_title: str | None


class WorkspaceBookmarkPage(BaseModel):
    model_config = ConfigDict(extra="forbid")

    items: list[WorkspaceBookmarkView]
    next_cursor: str | None


class NoteInput(BaseModel):
    model_config = ConfigDict(extra="forbid")

    title: str = Field(min_length=1, max_length=160)
    body: str = Field(min_length=1, max_length=10000)
    content_id: UUID | None = None
    content_file_id: UUID | None = None
    page_number: int | None = Field(default=None, ge=1)

    @model_validator(mode="after")
    def validate_attachment(self) -> Self:
        if not self.title.strip() or not self.body.strip():
            raise ValueError("Title and body cannot be blank.")
        if (self.content_file_id is None) != (self.page_number is None):
            raise ValueError("A PDF file and page must be supplied together.")
        return self


class NoteView(BaseModel):
    model_config = ConfigDict(extra="forbid")

    id: UUID
    title: str
    body: str
    content_id: UUID | None
    content_file_id: UUID | None
    page_number: int | None
    created_at: datetime
    updated_at: datetime


class NotePage(BaseModel):
    model_config = ConfigDict(extra="forbid")

    items: list[NoteView]
    next_cursor: str | None
