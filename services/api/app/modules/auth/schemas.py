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

from app.modules.users.entities import LocaleCode
from app.modules.users.schemas import UserProfile

PlatformName = Literal["android", "ios", "web", "windows", "macos", "linux", "unknown"]


class DeviceMetadataRequest(BaseModel):
    model_config = ConfigDict(extra="forbid")

    installation_id: str = Field(default="unknown", min_length=1, max_length=128)
    device_name: str = Field(default="Unknown device", min_length=1, max_length=160)
    platform: PlatformName = "unknown"
    os_version: str = Field(default="Unknown", min_length=1, max_length=120)

    @field_validator("installation_id", "device_name", "os_version")
    @classmethod
    def normalize_device_text(cls, value: str) -> str:
        normalized = " ".join(value.split())
        if not normalized:
            raise ValueError("Device metadata must not be blank.")
        return normalized


class RegistrationRequest(DeviceMetadataRequest):
    model_config = ConfigDict(extra="forbid")

    email: EmailStr
    display_name: str
    password: SecretStr = Field(min_length=12, max_length=128)
    password_confirmation: SecretStr = Field(min_length=12, max_length=128)
    preferred_ui_locale: LocaleCode = "en"
    preferred_content_locale: LocaleCode = "en"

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


class LoginRequest(DeviceMetadataRequest):
    model_config = ConfigDict(extra="forbid")

    email: EmailStr
    password: SecretStr = Field(min_length=1, max_length=128)

    @field_validator("email")
    @classmethod
    def normalize_email(cls, value: EmailStr) -> str:
        return str(value).strip().lower()


class RefreshRequest(BaseModel):
    model_config = ConfigDict(extra="forbid")

    refresh_token: SecretStr = Field(min_length=32, max_length=512)
    installation_id: str | None = Field(default=None, min_length=1, max_length=128)
    device_name: str | None = Field(default=None, min_length=1, max_length=160)
    platform: PlatformName | None = None
    os_version: str | None = Field(default=None, min_length=1, max_length=120)

    @field_validator("installation_id", "device_name", "os_version")
    @classmethod
    def normalize_optional_device_text(cls, value: str | None) -> str | None:
        if value is None:
            return None
        normalized = " ".join(value.split())
        if not normalized:
            raise ValueError("Device metadata must not be blank.")
        return normalized

    @model_validator(mode="after")
    def device_metadata_is_complete(self) -> Self:
        fields = (self.installation_id, self.device_name, self.platform, self.os_version)
        if any(value is not None for value in fields) and any(value is None for value in fields):
            raise ValueError("Refresh device metadata must be supplied as a complete set.")
        return self


class PasswordResetRequest(BaseModel):
    model_config = ConfigDict(extra="forbid")

    email: EmailStr

    @field_validator("email")
    @classmethod
    def normalize_email(cls, value: EmailStr) -> str:
        return str(value).strip().lower()


class PasswordResetConfirmRequest(BaseModel):
    model_config = ConfigDict(extra="forbid")

    email: EmailStr
    code: SecretStr = Field(min_length=10, max_length=10)
    password: SecretStr = Field(min_length=12, max_length=128)
    password_confirmation: SecretStr = Field(min_length=12, max_length=128)

    @field_validator("email")
    @classmethod
    def normalize_email(cls, value: EmailStr) -> str:
        return str(value).strip().lower()

    @field_validator("code")
    @classmethod
    def validate_code(cls, value: SecretStr) -> SecretStr:
        if re.fullmatch(r"[0-9]{10}", value.get_secret_value()) is None:
            raise ValueError("Reset code must contain exactly 10 digits.")
        return value

    @model_validator(mode="after")
    def passwords_match(self) -> Self:
        password = self.password.get_secret_value()
        if self.password_confirmation.get_secret_value() != password:
            raise ValueError("Password confirmation does not match.")
        if password.strip() != password:
            raise ValueError("Password must not start or end with whitespace.")
        return self


class TokenPair(BaseModel):
    model_config = ConfigDict(extra="forbid")

    access_token: str
    refresh_token: str
    token_type: str = "Bearer"
    expires_in: int


class AuthenticationResponse(BaseModel):
    model_config = ConfigDict(extra="forbid")

    user: UserProfile
    tokens: TokenPair


class AdminAuthenticationResponse(BaseModel):
    model_config = ConfigDict(extra="forbid")

    user: UserProfile
    access_token: str
    token_type: str = "Bearer"
    expires_in: int


class SessionView(BaseModel):
    model_config = ConfigDict(extra="forbid")

    id: UUID
    device_name: str
    platform: PlatformName
    os_version: str
    approx_location: str | None
    last_active_at: datetime
    expires_at: datetime
    created_at: datetime
    is_current: bool


class SessionPage(BaseModel):
    model_config = ConfigDict(extra="forbid")

    items: list[SessionView]
    active_count: int
