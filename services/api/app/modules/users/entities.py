from __future__ import annotations

from dataclasses import dataclass
from datetime import datetime
from typing import Literal
from uuid import UUID

LocaleCode = Literal["en", "ar"]
RoleName = Literal["student", "admin"]
UserStatus = Literal["active", "disabled"]


@dataclass(frozen=True, slots=True)
class UserAccount:
    id: UUID
    email: str
    display_name: str
    password_hash: str
    status: UserStatus
    preferred_ui_locale: LocaleCode
    preferred_content_locale: LocaleCode
    avatar_storage_key: str | None
    avatar_mime_type: str | None
    avatar_size_bytes: int | None
    avatar_sha256: str | None
    avatar_updated_at: datetime | None
    roles: tuple[RoleName, ...]
    created_at: datetime
    updated_at: datetime
