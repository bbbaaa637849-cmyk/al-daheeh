from __future__ import annotations

import asyncio
import hashlib
import hmac
import logging
import secrets
from dataclasses import dataclass, field
from datetime import UTC, datetime, timedelta
from typing import cast
from uuid import UUID, uuid4

from sqlalchemy.exc import IntegrityError
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.config import Settings
from app.core.errors import (
    ConflictError,
    InvalidRequestError,
    NotFoundError,
    ServiceUnavailableError,
    UnauthorizedError,
)
from app.core.security import (
    AuthSecurity,
    create_refresh_token,
    hash_refresh_token,
)
from app.modules.auth.entities import IssuedSession, Principal
from app.modules.auth.models import AuthSession
from app.modules.auth.password_reset_repository import PasswordResetRepository
from app.modules.auth.repository import AuthSessionRepository
from app.modules.auth.schemas import (
    AuthenticationResponse,
    DeviceMetadataRequest,
    LoginRequest,
    PasswordResetConfirmRequest,
    PasswordResetRequest,
    PlatformName,
    RefreshRequest,
    RegistrationRequest,
    SessionPage,
    SessionView,
    TokenPair,
)
from app.modules.users.entities import UserAccount
from app.modules.users.models import STUDENT_ROLE_ID
from app.modules.users.repository import UserRepository
from app.modules.users.service import profile_from_account
from app.providers.email import EmailSender

logger = logging.getLogger(__name__)


@dataclass(frozen=True)
class PasswordResetDispatch:
    recipient: str
    locale: str
    expires_in_minutes: int
    code: str = field(repr=False)


class AuthenticationService:
    def __init__(
        self,
        *,
        users: UserRepository,
        sessions: AuthSessionRepository,
        reset_codes: PasswordResetRepository,
        database_session: AsyncSession,
        security: AuthSecurity,
        email_sender: EmailSender,
        settings: Settings,
    ) -> None:
        self._users = users
        self._sessions = sessions
        self._reset_codes = reset_codes
        self._database_session = database_session
        self._security = security
        self._email_sender = email_sender
        self._refresh_ttl = timedelta(days=settings.refresh_token_ttl_days)
        self._max_active_student_sessions = settings.max_active_student_sessions
        self._reset_code_ttl_minutes = settings.password_reset_code_ttl_minutes

    async def request_password_reset(
        self, request: PasswordResetRequest
    ) -> PasswordResetDispatch | None:
        if not self._email_sender.available:
            raise ServiceUnavailableError("Password reset email is not configured.")
        user = await self._users.get_by_email_for_update(str(request.email))
        if user is None or user.status != "active":
            return None
        now = datetime.now(UTC)
        latest = await self._reset_codes.latest_for_user(user.id, for_update=False)
        if latest is not None and latest.created_at > now - timedelta(seconds=60):
            return None
        if (
            await self._reset_codes.count_recent_for_user(user.id, since=now - timedelta(hours=1))
            >= 5
        ):
            return None

        code = f"{secrets.randbelow(10_000_000_000):010d}"
        await self._reset_codes.invalidate_unused(user.id, used_at=now)
        await self._reset_codes.create(
            code_id=uuid4(),
            user_id=user.id,
            code_hash=self._reset_code_hash(user.id, code),
            created_at=now,
            expires_at=now + timedelta(minutes=self._reset_code_ttl_minutes),
        )
        await self._database_session.commit()
        return PasswordResetDispatch(
            recipient=user.email,
            locale=user.preferred_ui_locale,
            expires_in_minutes=self._reset_code_ttl_minutes,
            code=code,
        )

    async def send_password_reset(self, dispatch: PasswordResetDispatch) -> None:
        try:
            await self._email_sender.send_password_reset(
                recipient=dispatch.recipient,
                code=dispatch.code,
                locale=dispatch.locale,
                expires_in_minutes=dispatch.expires_in_minutes,
            )
        except Exception as error:
            logger.error("Password reset email delivery failed: %s", type(error).__name__)

    async def confirm_password_reset(self, request: PasswordResetConfirmRequest) -> None:
        user = await self._users.get_by_email_for_update(str(request.email))
        if user is None or user.status != "active":
            raise _invalid_reset_code()
        record = await self._reset_codes.latest_for_user(user.id, for_update=True)
        now = datetime.now(UTC)
        if (
            record is None
            or record.used_at is not None
            or record.expires_at <= now
            or record.failed_attempts >= 5
        ):
            raise _invalid_reset_code()
        expected_hash = self._reset_code_hash(user.id, request.code.get_secret_value())
        if not hmac.compare_digest(expected_hash, record.code_hash):
            await self._reset_codes.mark_failed(record, at=now)
            await self._database_session.commit()
            raise _invalid_reset_code()

        password_hash = await asyncio.to_thread(
            self._security.passwords.hash, request.password.get_secret_value()
        )
        await self._users.update_password_hash(user.id, password_hash)
        await self._sessions.revoke_user_sessions(user.id, now)
        await self._reset_codes.invalidate_unused(user.id, used_at=now)
        await self._database_session.commit()

    async def register(self, request: RegistrationRequest) -> AuthenticationResponse:
        email = str(request.email)
        if await self._users.get_by_email(email) is not None:
            raise ConflictError(
                code="email_already_registered", detail="That email is already registered."
            )

        password_hash = await asyncio.to_thread(
            self._security.passwords.hash,
            request.password.get_secret_value(),
        )
        try:
            user = await self._users.create_student(
                user_id=uuid4(),
                email=email,
                display_name=request.display_name,
                password_hash=password_hash,
                preferred_ui_locale=request.preferred_ui_locale,
                preferred_content_locale=request.preferred_content_locale,
                student_role_id=STUDENT_ROLE_ID,
            )
            issued = await self._create_session(user, request)
            await self._database_session.commit()
        except IntegrityError as error:
            await self._database_session.rollback()
            raise ConflictError(
                code="email_already_registered",
                detail="That email is already registered.",
            ) from error
        return response_from_session(issued)

    async def login(self, request: LoginRequest) -> AuthenticationResponse:
        user = await self._verify_credentials(request)
        issued = await self._create_session(user, request)
        await self._database_session.commit()
        return response_from_session(issued)

    async def login_admin(self, request: LoginRequest) -> AuthenticationResponse:
        user = await self._verify_credentials(request)
        if "admin" not in user.roles:
            raise _invalid_credentials()
        issued = await self._create_session(user, request)
        await self._database_session.commit()
        return response_from_session(issued)

    async def refresh_admin(self, raw_refresh_token: str) -> AuthenticationResponse:
        response = await self.refresh(raw_refresh_token)
        if "admin" not in response.user.roles:
            principal = await self.authenticate_access_token(response.tokens.access_token)
            await self.logout(principal)
            raise _invalid_refresh_token()
        return response

    async def _verify_credentials(self, request: LoginRequest) -> UserAccount:
        user = await self._users.get_by_email(str(request.email))
        password = request.password.get_secret_value()
        if user is None:
            await asyncio.to_thread(self._security.passwords.verify_dummy, password)
            raise _invalid_credentials()
        password_valid = await asyncio.to_thread(
            self._security.passwords.verify,
            user.password_hash,
            password,
        )
        if not password_valid or user.status != "active":
            raise _invalid_credentials()

        if self._security.passwords.needs_rehash(user.password_hash):
            replacement_hash = await asyncio.to_thread(self._security.passwords.hash, password)
            await self._users.update_password_hash(user.id, replacement_hash)
            refreshed_user = await self._users.get_by_id(user.id)
            if refreshed_user is not None:
                user = refreshed_user

        return user

    async def refresh(
        self,
        raw_refresh_token: str,
        *,
        device: RefreshRequest | None = None,
    ) -> AuthenticationResponse:
        now = datetime.now(UTC)
        existing = await self._sessions.get_by_refresh_hash_for_update(
            hash_refresh_token(raw_refresh_token)
        )
        if existing is None:
            raise _invalid_refresh_token()
        if existing.rotated_at is not None:
            await self._sessions.revoke_family(existing.family_id, now)
            await self._database_session.commit()
            raise UnauthorizedError(
                "Refresh-token reuse was detected; the session has been revoked.",
                code="refresh_token_reuse",
            )
        if existing.revoked_at is not None or existing.expires_at <= now:
            raise _invalid_refresh_token()

        user = await self._users.get_by_id(existing.user_id)
        if user is None or user.status != "active":
            await self._sessions.revoke_family(existing.family_id, now)
            await self._database_session.commit()
            raise _invalid_refresh_token()

        replacement_id = uuid4()
        refresh_token = create_refresh_token()
        await self._sessions.create(
            session_id=replacement_id,
            family_id=existing.family_id,
            user_id=user.id,
            refresh_token_hash=hash_refresh_token(refresh_token),
            installation_id=device.installation_id
            if device is not None and device.installation_id is not None
            else existing.installation_id,
            device_name=device.device_name
            if device is not None and device.device_name is not None
            else existing.device_name,
            platform=device.platform
            if device is not None and device.platform is not None
            else existing.platform,
            os_version=device.os_version
            if device is not None and device.os_version is not None
            else existing.os_version,
            approx_location=existing.approx_location,
            last_active_at=now,
            expires_at=now + self._refresh_ttl,
        )
        await self._sessions.mark_rotated(
            existing,
            rotated_at=now,
            replacement_id=replacement_id,
        )
        access = self._security.access_tokens.issue(
            user_id=user.id,
            session_id=replacement_id,
            roles=user.roles,
        )
        await self._database_session.commit()
        return response_from_session(
            IssuedSession(
                user=user,
                access_token=access.value,
                refresh_token=refresh_token,
                expires_in_seconds=access.expires_in_seconds,
            )
        )

    async def authenticate_access_token(self, token: str) -> Principal:
        claims = self._security.access_tokens.decode(token)
        auth_session = await self._sessions.get_by_id(claims.session_id)
        now = datetime.now(UTC)
        if auth_session is not None and auth_session.revoked_at is not None:
            raise UnauthorizedError(
                "This session was ended from another device.", code="session_revoked"
            )
        if (
            auth_session is None
            or auth_session.user_id != claims.user_id
            or auth_session.expires_at <= now
        ):
            raise UnauthorizedError("The authenticated session is no longer active.")
        user = await self._users.get_by_id(claims.user_id)
        if user is None or user.status != "active":
            raise UnauthorizedError("The authenticated account is no longer active.")
        if auth_session.last_active_at <= now - timedelta(minutes=5):
            await self._sessions.touch(auth_session, now)
            await self._database_session.commit()
        return Principal(
            user=user,
            session_id=auth_session.id,
            session_family_id=auth_session.family_id,
        )

    async def logout(self, principal: Principal) -> None:
        await self._sessions.revoke_family(principal.session_family_id, datetime.now(UTC))
        await self._database_session.commit()

    async def list_sessions(self, *, user_id: UUID, current_session_id: UUID | None) -> SessionPage:
        sessions = await self._sessions.list_active(user_id, datetime.now(UTC))
        sessions.sort(
            key=lambda item: (
                item.id != current_session_id,
                -item.last_active_at.timestamp(),
            )
        )
        items = [_session_view(item, is_current=item.id == current_session_id) for item in sessions]
        return SessionPage(items=items, active_count=len(items))

    async def revoke_session(self, *, principal: Principal, session_id: UUID) -> None:
        if session_id == principal.session_id:
            raise InvalidRequestError(
                code="current_session_logout_required",
                detail="Use normal logout to end the current session.",
            )
        target = await self._sessions.get_owned(session_id, principal.user.id)
        now = datetime.now(UTC)
        if target is None or target.revoked_at is not None or target.expires_at <= now:
            raise NotFoundError("The active session was not found.")
        await self._sessions.revoke_family(target.family_id, now)
        await self._database_session.commit()

    async def revoke_other_sessions(self, principal: Principal) -> None:
        await self._sessions.revoke_other_sessions(
            principal.user.id,
            principal.session_family_id,
            datetime.now(UTC),
        )
        await self._database_session.commit()

    async def admin_revoke_user_sessions(self, user_id: UUID) -> None:
        if await self._users.get_by_id(user_id) is None:
            raise NotFoundError("The student account was not found.")
        await self._sessions.revoke_user_sessions(user_id, datetime.now(UTC))
        await self._database_session.commit()

    def _reset_code_hash(self, user_id: UUID, code: str) -> str:
        return hmac.new(
            self._security.reset_code_key,
            f"{user_id}:{code}".encode(),
            hashlib.sha256,
        ).hexdigest()

    async def _create_session(
        self, user: UserAccount, device: DeviceMetadataRequest
    ) -> IssuedSession:
        now = datetime.now(UTC)
        session_id = uuid4()
        family_id = uuid4()
        refresh_token = create_refresh_token()
        await self._sessions.revoke_installation(user.id, device.installation_id, now)
        if "student" in user.roles:
            active = await self._sessions.list_active(user.id, now)
            while len(active) >= self._max_active_student_sessions:
                oldest = active.pop()
                await self._sessions.revoke_family(oldest.family_id, now)
        await self._sessions.create(
            session_id=session_id,
            family_id=family_id,
            user_id=user.id,
            refresh_token_hash=hash_refresh_token(refresh_token),
            installation_id=device.installation_id,
            device_name=device.device_name,
            platform=device.platform,
            os_version=device.os_version,
            approx_location=None,
            last_active_at=now,
            expires_at=now + self._refresh_ttl,
        )
        access = self._security.access_tokens.issue(
            user_id=user.id,
            session_id=session_id,
            roles=user.roles,
        )
        return IssuedSession(
            user=user,
            access_token=access.value,
            refresh_token=refresh_token,
            expires_in_seconds=access.expires_in_seconds,
        )


def response_from_session(session: IssuedSession) -> AuthenticationResponse:
    return AuthenticationResponse(
        user=profile_from_account(session.user),
        tokens=TokenPair(
            access_token=session.access_token,
            refresh_token=session.refresh_token,
            expires_in=session.expires_in_seconds,
        ),
    )


def _session_view(session: AuthSession, *, is_current: bool) -> SessionView:
    return SessionView(
        id=session.id,
        device_name=session.device_name,
        platform=cast(PlatformName, session.platform),
        os_version=session.os_version,
        approx_location=session.approx_location,
        last_active_at=session.last_active_at,
        expires_at=session.expires_at,
        created_at=session.created_at,
        is_current=is_current,
    )


def _invalid_credentials() -> UnauthorizedError:
    return UnauthorizedError("The email or password is incorrect.", code="invalid_credentials")


def _invalid_refresh_token() -> UnauthorizedError:
    return UnauthorizedError(
        "The refresh token is invalid or expired.", code="invalid_refresh_token"
    )


def _invalid_reset_code() -> InvalidRequestError:
    return InvalidRequestError(
        code="invalid_reset_code", detail="The reset code is invalid or has expired."
    )
