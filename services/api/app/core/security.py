from __future__ import annotations

import hashlib
import secrets
from dataclasses import dataclass
from datetime import UTC, datetime, timedelta
from pathlib import Path
from typing import Any
from uuid import UUID, uuid4

import jwt
from argon2 import PasswordHasher, profiles
from argon2.exceptions import InvalidHashError, VerificationError
from jwt import InvalidTokenError

from app.core.config import Settings
from app.core.errors import UnauthorizedError

ALLOWED_ROLES = frozenset({"student", "admin"})


@dataclass(frozen=True, slots=True)
class AccessTokenClaims:
    user_id: UUID
    session_id: UUID
    roles: tuple[str, ...]


@dataclass(frozen=True, slots=True)
class IssuedAccessToken:
    value: str
    expires_in_seconds: int


class PasswordManager:
    def __init__(self) -> None:
        self._hasher = PasswordHasher.from_parameters(profiles.RFC_9106_LOW_MEMORY)
        self._dummy_hash = self._hasher.hash(secrets.token_urlsafe(32))

    def hash(self, password: str) -> str:
        return self._hasher.hash(password)

    def verify(self, password_hash: str, password: str) -> bool:
        try:
            return self._hasher.verify(password_hash, password)
        except (InvalidHashError, VerificationError):
            return False

    def verify_dummy(self, password: str) -> None:
        self.verify(self._dummy_hash, password)

    def needs_rehash(self, password_hash: str) -> bool:
        try:
            return self._hasher.check_needs_rehash(password_hash)
        except InvalidHashError:
            return True


class AccessTokenManager:
    def __init__(
        self,
        *,
        private_key: bytes,
        public_key: bytes,
        issuer: str,
        audience: str,
        ttl: timedelta,
    ) -> None:
        self._private_key = private_key
        self._public_key = public_key
        self._issuer = issuer
        self._audience = audience
        self._ttl = ttl

    @classmethod
    def from_settings(cls, settings: Settings) -> AccessTokenManager:
        private_path = settings.resolve_repository_path(settings.jwt_private_key_path)
        public_path = settings.resolve_repository_path(settings.jwt_public_key_path)
        return cls(
            private_key=_read_key(private_path, "private"),
            public_key=_read_key(public_path, "public"),
            issuer=settings.jwt_issuer,
            audience=settings.jwt_audience,
            ttl=timedelta(minutes=settings.access_token_ttl_minutes),
        )

    def issue(
        self, *, user_id: UUID, session_id: UUID, roles: tuple[str, ...]
    ) -> IssuedAccessToken:
        now = datetime.now(UTC)
        expires_at = now + self._ttl
        payload: dict[str, Any] = {
            "sub": str(user_id),
            "sid": str(session_id),
            "roles": list(roles),
            "iss": self._issuer,
            "aud": self._audience,
            "iat": now,
            "nbf": now,
            "exp": expires_at,
            "jti": str(uuid4()),
        }
        encoded = jwt.encode(payload, self._private_key, algorithm="EdDSA")
        return IssuedAccessToken(value=encoded, expires_in_seconds=int(self._ttl.total_seconds()))

    def decode(self, token: str) -> AccessTokenClaims:
        try:
            payload = jwt.decode(
                token,
                self._public_key,
                algorithms=["EdDSA"],
                audience=self._audience,
                issuer=self._issuer,
                options={
                    "require": ["sub", "sid", "roles", "iss", "aud", "iat", "nbf", "exp", "jti"]
                },
            )
            user_id = UUID(payload["sub"])
            session_id = UUID(payload["sid"])
            roles_value = payload["roles"]
            if not isinstance(roles_value, list) or not all(
                isinstance(role, str) and role in ALLOWED_ROLES for role in roles_value
            ):
                raise ValueError("Invalid role claims")
            roles = tuple(sorted(set(roles_value)))
        except (InvalidTokenError, KeyError, TypeError, ValueError) as error:
            raise UnauthorizedError("The access token is invalid or expired.") from error
        return AccessTokenClaims(user_id=user_id, session_id=session_id, roles=roles)


@dataclass(frozen=True, slots=True)
class AuthSecurity:
    passwords: PasswordManager
    access_tokens: AccessTokenManager
    reset_code_key: bytes

    @classmethod
    def from_settings(cls, settings: Settings) -> AuthSecurity:
        return cls(
            passwords=PasswordManager(),
            access_tokens=AccessTokenManager.from_settings(settings),
            reset_code_key=hashlib.sha256(
                b"password-reset-v1:"
                + _read_key(
                    settings.resolve_repository_path(settings.jwt_private_key_path), "private"
                )
            ).digest(),
        )


def create_refresh_token() -> str:
    return secrets.token_urlsafe(48)


def hash_refresh_token(token: str) -> str:
    return hashlib.sha256(token.encode("utf-8")).hexdigest()


def _read_key(path: Path, label: str) -> bytes:
    try:
        return path.read_bytes()
    except OSError as error:
        raise RuntimeError(
            f"JWT {label} key is unavailable at {path}. Run scripts/bootstrap.ps1."
        ) from error
