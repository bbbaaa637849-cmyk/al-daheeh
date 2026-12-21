from __future__ import annotations

from dataclasses import dataclass
from uuid import UUID

from app.modules.users.entities import UserAccount


@dataclass(frozen=True, slots=True)
class Principal:
    user: UserAccount
    session_id: UUID
    session_family_id: UUID


@dataclass(frozen=True, slots=True)
class IssuedSession:
    user: UserAccount
    access_token: str
    refresh_token: str
    expires_in_seconds: int
