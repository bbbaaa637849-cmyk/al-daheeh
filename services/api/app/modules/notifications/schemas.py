from __future__ import annotations

from datetime import datetime
from typing import Literal, Self
from uuid import UUID

from pydantic import AwareDatetime, BaseModel, ConfigDict, Field, field_validator, model_validator

from app.modules.catalog.schemas import (
    AcademicStream,
    EducationStage,
    EducationTrack,
    _clean_academic_year,
)

NotificationType = Literal[
    "study_reminder", "quiz_reminder", "new_content", "system", "admin_announcement"
]
AdminNotificationType = Literal["quiz_reminder", "system", "admin_announcement"]
Audience = Literal["all", "group", "segment"]


class NotificationView(BaseModel):
    model_config = ConfigDict(extra="forbid")

    id: UUID
    type: NotificationType
    title: str
    body: str
    created_at: datetime
    read_at: datetime | None


class NotificationPage(BaseModel):
    model_config = ConfigDict(extra="forbid")

    items: list[NotificationView]
    total: int = Field(ge=0)
    unread_count: int = Field(ge=0)
    limit: int = Field(ge=1, le=100)
    offset: int = Field(ge=0)


class UnreadCount(BaseModel):
    model_config = ConfigDict(extra="forbid")

    unread_count: int = Field(ge=0)


class NotificationGroupInput(BaseModel):
    model_config = ConfigDict(extra="forbid")

    name: str = Field(min_length=2, max_length=120)
    member_ids: list[UUID] = Field(min_length=1, max_length=500)

    @field_validator("name")
    @classmethod
    def normalize_name(cls, value: str) -> str:
        cleaned = " ".join(value.split())
        if len(cleaned) < 2:
            raise ValueError("Group name must contain at least two non-space characters.")
        return cleaned

    @field_validator("member_ids")
    @classmethod
    def unique_members(cls, value: list[UUID]) -> list[UUID]:
        if len(value) != len(set(value)):
            raise ValueError("Group members must be unique.")
        return value


class NotificationGroupView(BaseModel):
    model_config = ConfigDict(extra="forbid")

    id: UUID
    name: str
    member_ids: list[UUID]
    created_at: datetime


class NotificationGroupPage(BaseModel):
    model_config = ConfigDict(extra="forbid")

    items: list[NotificationGroupView]
    total: int = Field(ge=0)
    limit: int = Field(ge=1, le=100)
    offset: int = Field(ge=0)


class NotificationCampaignInput(BaseModel):
    model_config = ConfigDict(extra="forbid")

    type: AdminNotificationType
    audience: Audience
    group_id: UUID | None = None
    target_education_track: EducationTrack | None = None
    target_stage: EducationStage | None = None
    target_grade_level_id: UUID | None = None
    target_stream: AcademicStream | None = None
    target_academic_year: str | None = None
    title_en: str | None = Field(default=None, max_length=160)
    title_ar: str | None = Field(default=None, max_length=160)
    body_en: str | None = Field(default=None, max_length=2000)
    body_ar: str | None = Field(default=None, max_length=2000)
    scheduled_at: AwareDatetime

    @field_validator("target_academic_year")
    @classmethod
    def clean_target_academic_year(cls, value: str | None) -> str | None:
        return _clean_academic_year(value)

    @field_validator("title_en", "title_ar", "body_en", "body_ar")
    @classmethod
    def trim_text(cls, value: str | None) -> str | None:
        if value is None:
            return None
        cleaned = value.strip()
        if not cleaned:
            return None
        if len(cleaned) < 2:
            raise ValueError("Notification text must contain at least two non-space characters.")
        return cleaned

    @model_validator(mode="after")
    def valid_target(self) -> Self:
        has_segment = any(
            value is not None
            for value in (
                self.target_education_track,
                self.target_stage,
                self.target_grade_level_id,
                self.target_stream,
                self.target_academic_year,
            )
        )
        if self.audience == "all":
            if self.group_id is not None or has_segment:
                raise ValueError(
                    "All-students targeting must not specify a group or academic segment."
                )
        elif self.audience == "group":
            if self.group_id is None or has_segment:
                raise ValueError(
                    "Group targeting requires a group and must not specify an academic segment."
                )
        elif self.audience == "segment":
            if self.group_id is not None or not has_segment:
                raise ValueError(
                    "Academic segment targeting requires at least one academic filter "
                    "and must not specify a manual group."
                )
        if (self.title_en is None) != (self.body_en is None):
            raise ValueError("English notification title and body must both be provided together.")
        if (self.title_ar is None) != (self.body_ar is None):
            raise ValueError("Arabic notification title and body must both be provided together.")
        if self.title_en is None and self.title_ar is None:
            raise ValueError(
                "At least one complete language (Arabic or English) title and body is required."
            )
        return self


class NotificationCampaignView(BaseModel):
    model_config = ConfigDict(extra="forbid", from_attributes=True)

    id: UUID
    type: str
    audience: Audience
    group_id: UUID | None
    target_education_track: EducationTrack | None = None
    target_stage: EducationStage | None = None
    target_grade_level_id: UUID | None = None
    target_stream: AcademicStream | None = None
    target_academic_year: str | None = None
    title_en: str
    title_ar: str | None
    body_en: str
    body_ar: str | None
    scheduled_at: datetime
    cancelled_at: datetime | None
    created_at: datetime


class NotificationCampaignPage(BaseModel):
    model_config = ConfigDict(extra="forbid")

    items: list[NotificationCampaignView]
    total: int = Field(ge=0)
    limit: int = Field(ge=1, le=100)
    offset: int = Field(ge=0)
