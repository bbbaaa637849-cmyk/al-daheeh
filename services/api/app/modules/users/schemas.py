from __future__ import annotations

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

from app.modules.users.entities import LocaleCode, RoleName, UserStatus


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
    created_at: datetime
    updated_at: datetime


class UserProfileUpdate(BaseModel):
    model_config = ConfigDict(extra="forbid")

    display_name: str | None = None
    preferred_ui_locale: LocaleCode | None = None
    preferred_content_locale: LocaleCode | None = None

    @field_validator("display_name")
    @classmethod
    def normalize_display_name(cls, value: str | None) -> str | None:
        if value is None:
            return None
        normalized = " ".join(value.split())
        if not 2 <= len(normalized) <= 120:
            raise ValueError("Display name must contain between 2 and 120 characters.")
        return normalized

    @model_validator(mode="after")
    def require_change(self) -> Self:
        if (
            self.display_name is None
            and self.preferred_ui_locale is None
            and self.preferred_content_locale is None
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

    @model_validator(mode="after")
    def require_change(self) -> Self:
        if all(value is None for value in (self.email, self.display_name, self.status, self.role)):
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
