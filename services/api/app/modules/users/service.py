from __future__ import annotations

import asyncio
import base64
import binascii
import hashlib
import struct
from collections.abc import AsyncIterable, AsyncIterator
from dataclasses import dataclass
from datetime import UTC, datetime
from pathlib import Path
from typing import BinaryIO
from uuid import UUID, uuid4

from sqlalchemy.exc import IntegrityError
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.config import Settings
from app.core.errors import (
    ConflictError,
    ForbiddenError,
    InvalidRequestError,
    NotFoundError,
    UnauthorizedError,
)
from app.core.security import AuthSecurity
from app.modules.auth.repository import AuthSessionRepository
from app.modules.users.entities import EducationStage, UserAccount
from app.modules.users.models import ADMIN_ROLE_ID, STUDENT_ROLE_ID
from app.modules.users.repository import UserRepository
from app.modules.users.schemas import (
    AccountDeletionRequest,
    AdminUserCreate,
    AdminUserUpdate,
    UserPage,
    UserProfile,
    UserProfileUpdate,
)
from app.providers.storage import StagedObject, StorageProvider


@dataclass(frozen=True, slots=True)
class AvatarDownload:
    storage_key: str
    mime_type: str
    size_bytes: int
    sha256: str


class UserService:
    def __init__(
        self,
        *,
        repository: UserRepository,
        session: AsyncSession,
        storage: StorageProvider,
        settings: Settings,
        security: AuthSecurity | None = None,
    ) -> None:
        self._repository = repository
        self._session = session
        self._storage = storage
        self._max_avatar_bytes = settings.max_avatar_upload_bytes
        self._security = security

    async def update_profile(
        self,
        user_id: UUID,
        update: UserProfileUpdate,
    ) -> UserProfile:
        resolved_stage = await self._resolve_academic_stage(
            grade_level_id=update.grade_level_id,
            stage=update.stage,
        )
        user = await self._repository.update_profile(
            user_id,
            display_name=update.display_name,
            preferred_ui_locale=update.preferred_ui_locale,
            preferred_content_locale=update.preferred_content_locale,
            education_track=update.education_track,
            stage=resolved_stage,
            grade_level_id=update.grade_level_id,
            stream=update.stream,
            academic_year=update.academic_year,
            clear_academic_profile=update.clear_academic_profile,
        )
        if user is None:
            raise UnauthorizedError()
        await self._session.commit()
        return profile_from_account(user)

    async def upload_avatar(
        self,
        *,
        user_id: UUID,
        filename: str,
        content_type: str | None,
        chunks: AsyncIterable[bytes],
    ) -> UserProfile:
        safe_filename = _validate_avatar_filename(filename)
        expected_mime = _avatar_mime_from_filename(safe_filename)
        if content_type != expected_mime:
            raise InvalidRequestError(
                code="invalid_avatar_mime",
                detail="The profile image must be a PNG or JPEG with a matching MIME type.",
            )
        staged = await self._storage.stage(chunks, max_bytes=self._max_avatar_bytes)
        promoted_key: str | None = None
        committed = False
        previous_key: str | None = None
        try:
            detected_mime, width, height = _inspect_avatar(staged)
            if detected_mime != expected_mime:
                raise InvalidRequestError(
                    code="invalid_avatar_signature",
                    detail="The uploaded bytes do not match the declared image type.",
                )
            if width > 4096 or height > 4096 or width * height > 16_777_216:
                raise InvalidRequestError(
                    code="avatar_dimensions_exceeded",
                    detail="The profile image dimensions must not exceed 4096 by 4096 pixels.",
                )
            promoted_key = await self._storage.promote(staged, namespace="avatars")
            updated = await self._repository.update_avatar(
                user_id,
                storage_key=promoted_key,
                mime_type=detected_mime,
                size_bytes=staged.size_bytes,
                sha256=staged.sha256,
            )
            if updated is None:
                raise UnauthorizedError()
            account, previous_key = updated
            await self._session.commit()
            committed = True
        except BaseException:
            if not committed:
                await self._session.rollback()
                await self._storage.discard(staged)
                await self._cleanup_unreferenced_avatar(promoted_key)
            raise
        if previous_key is not None and previous_key != promoted_key:
            await self._cleanup_unreferenced_avatar(previous_key)
        return profile_from_account(account)

    async def prepare_avatar_download(self, user_id: UUID) -> AvatarDownload:
        account = await self._repository.get_by_id(user_id)
        if account is None:
            raise UnauthorizedError()
        if (
            account.avatar_storage_key is None
            or account.avatar_mime_type is None
            or account.avatar_size_bytes is None
            or account.avatar_sha256 is None
            or not await self._storage.exists(account.avatar_storage_key)
        ):
            raise NotFoundError("The profile image was not found.")
        return AvatarDownload(
            storage_key=account.avatar_storage_key,
            mime_type=account.avatar_mime_type,
            size_bytes=account.avatar_size_bytes,
            sha256=account.avatar_sha256,
        )

    def stream_avatar(self, avatar: AvatarDownload) -> AsyncIterator[bytes]:
        return self._storage.iter_range(
            avatar.storage_key,
            start=0,
            end_inclusive=avatar.size_bytes - 1,
        )

    async def _cleanup_unreferenced_avatar(self, storage_key: str | None) -> None:
        if storage_key is None:
            return
        if await self._repository.avatar_reference_count(storage_key) == 0:
            await self._storage.delete(storage_key)

    async def list_users(self, *, cursor: str | None, limit: int) -> UserPage:
        decoded_cursor = _decode_cursor(cursor) if cursor is not None else None
        accounts = await self._repository.list_after(decoded_cursor, limit + 1)
        has_more = len(accounts) > limit
        visible = accounts[:limit]
        next_cursor = _encode_cursor(visible[-1].id) if has_more and visible else None
        return UserPage(
            items=[profile_from_account(account) for account in visible],
            next_cursor=next_cursor,
        )

    async def admin_list_users(
        self,
        *,
        cursor: str | None,
        limit: int,
        query: str | None,
        role: str | None,
        status: str | None,
        stage: str | None = None,
        grade_level_id: UUID | None = None,
        education_track: str | None = None,
        stream: str | None = None,
        academic_year: str | None = None,
    ) -> UserPage:
        accounts = await self._repository.list_admin(
            cursor=_decode_cursor(cursor) if cursor else None,
            limit=limit + 1,
            query=query,
            role_id=(ADMIN_ROLE_ID if role == "admin" else STUDENT_ROLE_ID) if role else None,
            status=status,
            stage=stage,
            grade_level_id=grade_level_id,
            education_track=education_track,
            stream=stream,
            academic_year=academic_year,
        )
        visible = accounts[:limit]
        return UserPage(
            items=[profile_from_account(account) for account in visible],
            next_cursor=_encode_cursor(visible[-1].id) if len(accounts) > limit else None,
        )

    async def admin_get_user(self, user_id: UUID) -> UserProfile:
        account = await self._repository.get_by_id(user_id)
        if account is None:
            raise NotFoundError()
        return profile_from_account(account)

    async def admin_create_user(self, request: AdminUserCreate) -> UserProfile:
        if self._security is None:
            raise RuntimeError("Account creation requires the password security provider.")
        if await self._repository.get_by_email(str(request.email)) is not None:
            raise ConflictError(
                code="email_already_registered", detail="That email is already registered."
            )
        resolved_stage = await self._resolve_academic_stage(
            grade_level_id=request.grade_level_id,
            stage=request.stage,
        )
        password_hash = await asyncio.to_thread(
            self._security.passwords.hash, request.password.get_secret_value()
        )
        try:
            account = await self._repository.create_account(
                user_id=uuid4(),
                email=str(request.email),
                display_name=request.display_name,
                password_hash=password_hash,
                preferred_ui_locale=request.preferred_ui_locale,
                preferred_content_locale=request.preferred_content_locale,
                role_id=ADMIN_ROLE_ID if request.role == "admin" else STUDENT_ROLE_ID,
                education_track=request.education_track,
                stage=resolved_stage,
                grade_level_id=request.grade_level_id,
                stream=request.stream,
                academic_year=request.academic_year,
            )
            await self._session.commit()
        except IntegrityError as error:
            await self._session.rollback()
            raise ConflictError(
                code="email_already_registered", detail="That email is already registered."
            ) from error
        return profile_from_account(account)

    async def admin_update_user(
        self, *, user_id: UUID, actor_id: UUID, update: AdminUserUpdate
    ) -> UserProfile:
        account = await self._repository.get_by_id_for_update(user_id)
        if account is None:
            raise NotFoundError()
        resolved_stage = await self._resolve_academic_stage(
            grade_level_id=update.grade_level_id,
            stage=update.stage,
        )
        losing_admin = "admin" in account.roles and (
            update.role == "student" or update.status == "disabled"
        )
        if losing_admin and user_id == actor_id:
            raise ForbiddenError("You cannot remove your own administrator access.")
        if losing_admin and account.status == "active":
            await self._require_safe_admin_removal(user_id=user_id, actor_id=actor_id)
        try:
            updated = await self._repository.update_account(
                user_id,
                email=str(update.email) if update.email is not None else None,
                display_name=update.display_name,
                status=update.status,
                role_id=(ADMIN_ROLE_ID if update.role == "admin" else STUDENT_ROLE_ID)
                if update.role is not None
                else None,
                education_track=update.education_track,
                stage=resolved_stage,
                grade_level_id=update.grade_level_id,
                stream=update.stream,
                academic_year=update.academic_year,
                clear_academic_profile=update.clear_academic_profile,
            )
            if update.status == "disabled" or update.role is not None:
                await AuthSessionRepository(self._session).revoke_user_sessions(
                    user_id, datetime.now(UTC)
                )
            await self._session.commit()
        except IntegrityError as error:
            await self._session.rollback()
            raise ConflictError(
                code="email_already_registered", detail="That email is already registered."
            ) from error
        return profile_from_account(updated)

    async def admin_delete_user(self, *, user_id: UUID, actor_id: UUID) -> None:
        account = await self._repository.get_by_id_for_update(user_id)
        if account is None:
            raise NotFoundError()
        if user_id == actor_id:
            raise ForbiddenError("You cannot delete your own account.")
        if "admin" in account.roles and account.status == "active":
            await self._require_safe_admin_removal(user_id=user_id, actor_id=actor_id)
        try:
            await self._repository.delete_account(user_id)
            await self._session.commit()
        except IntegrityError as error:
            await self._session.rollback()
            raise ConflictError(
                code="account_has_referenced_content",
                detail="This account owns curated content. Disable it instead of deleting it.",
            ) from error

    async def delete_my_account(
        self,
        *,
        user_id: UUID,
        request: AccountDeletionRequest,
    ) -> None:
        if self._security is None:
            raise RuntimeError("Account deletion requires the password security provider.")
        account = await self._repository.get_by_id_for_update(user_id)
        if account is None:
            raise UnauthorizedError()
        password_valid = await asyncio.to_thread(
            self._security.passwords.verify,
            account.password_hash,
            request.current_password.get_secret_value(),
        )
        if not password_valid:
            raise UnauthorizedError(
                "The password is incorrect.",
                code="invalid_credentials",
            )
        if "admin" in account.roles and account.status == "active":
            await self._repository.lock_admin_role()
            if await self._repository.active_admin_count() <= 1:
                raise ConflictError(
                    code="last_active_admin",
                    detail="At least one active administrator must remain.",
                )
        avatar_key = account.avatar_storage_key
        actor_role = "admin" if "admin" in account.roles else "student"
        user_id_hash = hashlib.sha256(str(user_id).encode("utf-8")).hexdigest()
        try:
            await AuthSessionRepository(self._session).revoke_user_sessions(
                user_id, datetime.now(UTC)
            )
            await self._repository.record_privacy_deletion(
                audit_id=uuid4(),
                user_id_sha256=user_id_hash,
                actor_role=actor_role,
                reason=request.reason,
            )
            await self._repository.delete_account(user_id)
            await self._session.commit()
        except IntegrityError as error:
            await self._session.rollback()
            raise ConflictError(
                code="account_has_referenced_content",
                detail="This account owns curated content and cannot be self-deleted.",
            ) from error
        await self._cleanup_unreferenced_avatar(avatar_key)

    async def _require_safe_admin_removal(self, *, user_id: UUID, actor_id: UUID) -> None:
        if user_id == actor_id:
            raise ForbiddenError("You cannot remove your own administrator access.")
        await self._repository.lock_admin_role()
        if await self._repository.active_admin_count() <= 1:
            raise ConflictError(
                code="last_active_admin", detail="At least one active administrator must remain."
            )

    async def _resolve_academic_stage(
        self, *, grade_level_id: UUID | None, stage: EducationStage | None
    ) -> EducationStage | None:
        if grade_level_id is None:
            return stage
        grade_stage = await self._repository.get_grade_level_stage(grade_level_id)
        if grade_stage is None:
            raise InvalidRequestError(
                code="invalid_grade_level",
                detail="The selected grade level does not exist.",
            )
        if stage is not None and stage != grade_stage:
            raise InvalidRequestError(
                code="stage_grade_mismatch",
                detail="The selected grade level does not belong to the chosen stage.",
            )
        return grade_stage


def profile_from_account(account: UserAccount) -> UserProfile:
    return UserProfile(
        id=account.id,
        email=account.email,
        display_name=account.display_name,
        status=account.status,
        roles=list(account.roles),
        preferred_ui_locale=account.preferred_ui_locale,
        preferred_content_locale=account.preferred_content_locale,
        avatar_updated_at=account.avatar_updated_at,
        education_track=account.education_track,
        stage=account.stage,
        grade_level_id=account.grade_level_id,
        stream=account.stream,
        academic_year=account.academic_year,
        created_at=account.created_at,
        updated_at=account.updated_at,
    )


def _encode_cursor(user_id: UUID) -> str:
    return base64.urlsafe_b64encode(user_id.bytes).decode("ascii").rstrip("=")


def _decode_cursor(value: str) -> UUID:
    try:
        padded = value + "=" * (-len(value) % 4)
        decoded = base64.b64decode(padded, altchars=b"-_", validate=True)
        if len(decoded) != 16:
            raise ValueError("Invalid UUID cursor length")
        return UUID(bytes=decoded)
    except (binascii.Error, ValueError) as error:
        raise InvalidRequestError(
            code="invalid_cursor", detail="The user cursor is invalid."
        ) from error


def _validate_avatar_filename(filename: str) -> str:
    safe = Path(filename).name.strip()
    if (
        not safe
        or len(safe) > 255
        or safe.lower().rsplit(".", 1)[-1]
        not in {
            "jpg",
            "jpeg",
            "png",
        }
    ):
        raise InvalidRequestError(
            code="invalid_avatar_filename",
            detail="The profile image must have a valid .jpg, .jpeg, or .png filename.",
        )
    return safe


def _avatar_mime_from_filename(filename: str) -> str:
    return "image/png" if filename.lower().endswith(".png") else "image/jpeg"


def _inspect_avatar(staged: StagedObject) -> tuple[str, int, int]:
    if staged.size_bytes == 0:
        raise InvalidRequestError(
            code="empty_avatar", detail="The profile image must not be empty."
        )
    with staged.path.open("rb") as source:
        signature = source.read(24)
        if signature.startswith(b"\x89PNG\r\n\x1a\n"):
            if len(signature) < 24 or signature[12:16] != b"IHDR":
                raise InvalidRequestError(
                    code="malformed_avatar", detail="The PNG profile image is malformed."
                )
            width, height = struct.unpack(">II", signature[16:24])
            if width < 1 or height < 1:
                raise InvalidRequestError(
                    code="malformed_avatar", detail="The PNG dimensions are invalid."
                )
            return "image/png", width, height
        source.seek(0)
        if source.read(2) == b"\xff\xd8":
            dimensions = _jpeg_dimensions(source)
            if dimensions is not None:
                return "image/jpeg", dimensions[0], dimensions[1]
    raise InvalidRequestError(
        code="invalid_avatar_signature",
        detail="The profile image must contain valid PNG or JPEG bytes.",
    )


def _jpeg_dimensions(source: BinaryIO) -> tuple[int, int] | None:
    # The caller supplies a binary file object; keeping this parser local avoids
    # decoding an entire bounded upload merely to validate its dimensions.
    read = source.read
    seek = source.seek
    start_of_frame = {
        0xC0,
        0xC1,
        0xC2,
        0xC3,
        0xC5,
        0xC6,
        0xC7,
        0xC9,
        0xCA,
        0xCB,
        0xCD,
        0xCE,
        0xCF,
    }
    while True:
        byte = read(1)
        if not byte:
            return None
        if byte != b"\xff":
            continue
        while (marker := read(1)) == b"\xff":
            pass
        if not marker:
            return None
        marker_value = marker[0]
        if marker_value in {0xD8, 0xD9} or 0xD0 <= marker_value <= 0xD7:
            continue
        raw_length = read(2)
        if len(raw_length) != 2:
            return None
        segment_length = int.from_bytes(raw_length, "big")
        if segment_length < 2:
            return None
        if marker_value in start_of_frame:
            frame = read(5)
            if len(frame) != 5:
                return None
            height = int.from_bytes(frame[1:3], "big")
            width = int.from_bytes(frame[3:5], "big")
            return (width, height) if width > 0 and height > 0 else None
        seek(segment_length - 2, 1)
