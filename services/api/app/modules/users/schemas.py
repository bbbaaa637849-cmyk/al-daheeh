from __future__ import annotations

import re
from datetime import datetime
from typing import Literal, Self
from uuid import UUID

from pydantic import (
    BaseModel,
    ConfigDict,
    EmailStr,
    Field,
    SecretStr,
    field_validator,
    model_validator,
)

from app.modules.users.entities import (
    AcademicStream,
    EducationStage,
    EducationTrack,
    LocaleCode,
    RoleName,
    UserStatus,
)

_ACADEMIC_YEAR_PATTERN = re.compile(r"^(\d{4})[-/](\d{4})$")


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


class UserProfile(BaseModel):
    model_config = ConfigDict(extra="forbid")

    id: UUID
    email: str
    display_name: str
    status: UserStatus
    roles: list[RoleName]
    preferred_ui_locale: LocaleCode
    preferred_content_locale: LocaleCode
    avatar_updated_at: datetime | None
    education_track: EducationTrack | None = None
    stage: EducationStage | None = None
    grade_level_id: UUID | None = None
    stream: AcademicStream | None = None
    academic_year: str | None = None
    created_at: datetime
    updated_at: datetime


class UserProfileUpdate(BaseModel):
    model_config = ConfigDict(extra="forbid")

    display_name: str | None = None
    preferred_ui_locale: LocaleCode | None = None
    preferred_content_locale: LocaleCode | None = None
    education_track: EducationTrack | None = None
    stage: EducationStage | None = None
    grade_level_id: UUID | None = None
    stream: AcademicStream | None = None
    academic_year: str | None = None
    clear_academic_profile: bool = False

    @field_validator("display_name")
    @classmethod
    def normalize_display_name(cls, value: str | None) -> str | None:
        if value is None:
            return None
        normalized = " ".join(value.split())
        if not 2 <= len(normalized) <= 120:
            raise ValueError("Display name must contain between 2 and 120 characters.")
        return normalized

    @field_validator("academic_year")
    @classmethod
    def normalize_academic_year(cls, value: str | None) -> str | None:
        return _clean_academic_year(value)

    @model_validator(mode="after")
    def require_change(self) -> Self:
        academic_values = (
            self.education_track,
            self.stage,
            self.grade_level_id,
            self.stream,
            self.academic_year,
        )
        if self.clear_academic_profile and any(value is not None for value in academic_values):
            raise ValueError("clear_academic_profile cannot be combined with academic fields.")
        if all(
            value is None
            for value in (
                self.display_name,
                self.preferred_ui_locale,
                self.preferred_content_locale,
                *academic_values,
            )
        ) and not self.clear_academic_profile:
            raise ValueError("At least one profile field is required.")
        return self
        ):
            raise ValueError("At least one profile field is required.")
        return self


class UserPage(BaseModel):
    model_config = ConfigDict(extra="forbid")

    items: list[UserProfile]
    next_cursor: str | None


class AdminUserCreate(BaseModel):
    model_config = ConfigDict(extra="forbid")

    email: EmailStr
    display_name: str
    password: SecretStr = Field(min_length=12, max_length=128)
    password_confirmation: SecretStr = Field(min_length=12, max_length=128)
    preferred_ui_locale: LocaleCode = "en"
    preferred_content_locale: LocaleCode = "en"
    role: RoleName
    education_track: EducationTrack | None = None
    stage: EducationStage | None = None
    grade_level_id: UUID | None = None
    stream: AcademicStream | None = None
    academic_year: str | None = None

    @field_validator("email")
    @classmethod
    def normalize_email(cls, value: EmailStr) -> str:
        return str(value).strip().lower()

    @field_validator("display_name")
    @classmethod
    def normalize_display_name(cls, value: str) -> str:
        normalized = " ".join(value.split())
        if not 2 <= len(normalized) <= 120:
            raise ValueError("Display name must contain between 2 and 120 characters.")
        return normalized

    @field_validator("academic_year")
    @classmethod
    def normalize_academic_year(cls, value: str | None) -> str | None:
        return _clean_academic_year(value)

    @model_validator(mode="after")
    def passwords_match(self) -> Self:
        password = self.password.get_secret_value()
        if self.password_confirmation.get_secret_value() != password:
            raise ValueError("Password confirmation does not match.")
        if password.strip() != password:
            raise ValueError("Password must not start or end with whitespace.")
        return self


class AdminUserUpdate(BaseModel):
    model_config = ConfigDict(extra="forbid")

    email: EmailStr | None = None
    display_name: str | None = None
    status: UserStatus | None = None
    role: RoleName | None = None
    education_track: EducationTrack | None = None
    stage: EducationStage | None = None
    grade_level_id: UUID | None = None
    stream: AcademicStream | None = None
    academic_year: str | None = None
    clear_academic_profile: bool = False

    @field_validator("email")
    @classmethod
    def normalize_email(cls, value: EmailStr | None) -> str | None:
        if value is None:
            return None
        return str(value).strip().lower()

    @field_validator("display_name")
    @classmethod
    def normalize_admin_display_name(cls, value: str | None) -> str | None:
        return UserProfileUpdate.normalize_display_name(value)

    @field_validator("academic_year")
    @classmethod
    def normalize_academic_year(cls, value: str | None) -> str | None:
        return _clean_academic_year(value)

    @model_validator(mode="after")
    def require_change(self) -> Self:
        academic_values = (
            self.education_track,
            self.stage,
            self.grade_level_id,
            self.stream,
            self.academic_year,
        )
        if self.clear_academic_profile and any(value is not None for value in academic_values):
            raise ValueError("clear_academic_profile cannot be combined with academic fields.")
        if (
            all(
                value is None
                for value in (
                    self.email,
                    self.display_name,
                    self.status,
                    self.role,
                    *academic_values,
                )
            )
            and not self.clear_academic_profile
        ):
            raise ValueError("At least one account field is required.")
        return self


class AccountDeletionRequest(BaseModel):
    model_config = ConfigDict(extra="forbid")

    current_password: SecretStr = Field(min_length=1, max_length=128)
    confirmation: Literal["DELETE"]
    reason: str | None = Field(default=None, max_length=240)

    @field_validator("reason")
    @classmethod
    def clean_reason(cls, value: str | None) -> str | None:
        if value is None:
            return None
        cleaned = " ".join(value.split())
        return cleaned or None
