from __future__ import annotations

from datetime import UTC, datetime
from typing import cast
from uuid import UUID

from sqlalchemy import delete, func, or_, select
from sqlalchemy.ext.asyncio import AsyncSession

from app.modules.catalog.models import GradeLevel
from app.modules.users.entities import (
    AcademicStream,
    EducationStage,
    EducationTrack,
    LocaleCode,
    RoleName,
    UserAccount,
    UserStatus,
)
from app.modules.users.models import ADMIN_ROLE_ID, PrivacyDeletionAudit, Role, User, UserRole


class UserRepository:
    def __init__(self, session: AsyncSession) -> None:
        self._session = session

    async def get_by_email(self, email: str) -> UserAccount | None:
        result = await self._session.execute(select(User).where(User.email == email))
        user = result.scalar_one_or_none()
        return None if user is None else await self._with_roles(user)

    async def get_by_email_for_update(self, email: str) -> UserAccount | None:
        result = await self._session.execute(
            select(User).where(User.email == email).with_for_update()
        )
        user = result.scalar_one_or_none()
        return None if user is None else await self._with_roles(user)

    async def get_by_id(self, user_id: UUID) -> UserAccount | None:
        user = await self._session.get(User, user_id)
        return None if user is None else await self._with_roles(user)

    async def get_by_id_for_update(self, user_id: UUID) -> UserAccount | None:
        user = (
            await self._session.scalars(select(User).where(User.id == user_id).with_for_update())
        ).first()
        return None if user is None else await self._with_roles(user)

    async def lock_admin_role(self) -> None:
        await self._session.execute(
            select(Role.id).where(Role.id == ADMIN_ROLE_ID).with_for_update()
        )

    async def active_admin_count(self) -> int:
        value = await self._session.scalar(
            select(func.count())
            .select_from(User)
            .join(UserRole, UserRole.user_id == User.id)
            .where(UserRole.role_id == ADMIN_ROLE_ID, User.status == "active")
        )
        return int(value or 0)

    async def get_grade_level_stage(self, grade_level_id: UUID) -> EducationStage | None:
        stage = await self._session.scalar(
            select(GradeLevel.stage).where(GradeLevel.id == grade_level_id)
        )
        return None if stage is None else cast(EducationStage, stage)

    async def list_admin(
        self,
        *,
        cursor: UUID | None,
        limit: int,
        query: str | None,
        role_id: UUID | None,
        status: str | None,
        stage: str | None = None,
        grade_level_id: UUID | None = None,
        education_track: str | None = None,
        stream: str | None = None,
        academic_year: str | None = None,
    ) -> list[UserAccount]:
        statement = select(User).order_by(User.id).limit(limit)
        if cursor is not None:
            statement = statement.where(User.id > cursor)
        if query:
            escaped = query.replace("\\", "\\\\").replace("%", "\\%").replace("_", "\\_")
            pattern = f"%{escaped}%"
            statement = statement.where(
                or_(
                    User.email.ilike(pattern, escape="\\"),
                    User.display_name.ilike(pattern, escape="\\"),
                )
            )
        if role_id is not None:
            statement = statement.where(
                User.id.in_(select(UserRole.user_id).where(UserRole.role_id == role_id))
            )
        if status is not None:
            statement = statement.where(User.status == status)
        if stage is not None:
            statement = statement.where(User.stage == stage)
        if grade_level_id is not None:
            statement = statement.where(User.grade_level_id == grade_level_id)
        if education_track is not None:
            statement = statement.where(User.education_track == education_track)
        if stream is not None:
            statement = statement.where(User.stream == stream)
        if academic_year is not None:
            statement = statement.where(User.academic_year == academic_year)
        users = list((await self._session.scalars(statement)).all())
        if not users:
            return []
        role_rows = (
            await self._session.execute(
                select(UserRole.user_id, Role.name)
                .join(Role, Role.id == UserRole.role_id)
                .where(UserRole.user_id.in_([user.id for user in users]))
            )
        ).all()
        roles: dict[UUID, list[str]] = {user.id: [] for user in users}
        for user_id, role_name in role_rows:
            roles[user_id].append(role_name)
        return [self._account(user, roles[user.id]) for user in users]

    async def create_account(
        self,
        *,
        user_id: UUID,
        email: str,
        display_name: str,
        password_hash: str,
        preferred_ui_locale: str,
        preferred_content_locale: str,
        role_id: UUID,
        education_track: str | None = None,
        stage: str | None = None,
        grade_level_id: UUID | None = None,
        stream: str | None = None,
        academic_year: str | None = None,
    ) -> UserAccount:
        user = User(
            id=user_id,
            email=email,
            display_name=display_name,
            password_hash=password_hash,
            status="active",
            preferred_ui_locale=preferred_ui_locale,
            preferred_content_locale=preferred_content_locale,
            education_track=education_track,
            stage=stage,
            grade_level_id=grade_level_id,
            stream=stream,
            academic_year=academic_year,
        )
        self._session.add_all([user, UserRole(user_id=user_id, role_id=role_id)])
        await self._session.flush()
        return self._account(user, ["admin" if role_id == ADMIN_ROLE_ID else "student"])

    async def update_account(
        self,
        user_id: UUID,
        *,
        email: str | None,
        display_name: str | None,
        status: str | None,
        role_id: UUID | None,
        education_track: str | None = None,
        stage: str | None = None,
        grade_level_id: UUID | None = None,
        stream: str | None = None,
        academic_year: str | None = None,
        clear_academic_profile: bool = False,
    ) -> UserAccount:
        user = (
            await self._session.scalars(select(User).where(User.id == user_id).with_for_update())
        ).one()
        if email is not None:
            user.email = email
        if display_name is not None:
            user.display_name = display_name
        if status is not None:
            user.status = status
        if clear_academic_profile:
            user.education_track = None
            user.stage = None
            user.grade_level_id = None
            user.stream = None
            user.academic_year = None
        else:
            if education_track is not None:
                user.education_track = education_track
            if stage is not None:
                user.stage = stage
            if grade_level_id is not None:
                user.grade_level_id = grade_level_id
            if stream is not None:
                user.stream = stream
            if academic_year is not None:
                user.academic_year = academic_year
        if role_id is not None:
            await self._session.execute(delete(UserRole).where(UserRole.user_id == user_id))
            self._session.add(UserRole(user_id=user_id, role_id=role_id))
        user.updated_at = datetime.now(UTC)
        await self._session.flush()
        return await self._with_roles(user)

    async def delete_account(self, user_id: UUID) -> None:
        await self._session.execute(delete(User).where(User.id == user_id))

    async def record_privacy_deletion(
        self,
        *,
        audit_id: UUID,
        user_id_sha256: str,
        actor_role: str,
        reason: str | None,
    ) -> None:
        self._session.add(
            PrivacyDeletionAudit(
                id=audit_id,
                user_id_sha256=user_id_sha256,
                actor_role=actor_role,
                reason=reason,
                deleted_at=datetime.now(UTC),
            )
        )
        await self._session.flush()

    async def create_student(
        self,
        *,
        user_id: UUID,
        email: str,
        display_name: str,
        password_hash: str,
        preferred_ui_locale: str,
        preferred_content_locale: str,
        student_role_id: UUID,
    ) -> UserAccount:
        user = User(
            id=user_id,
            email=email,
            display_name=display_name,
            password_hash=password_hash,
            status="active",
            preferred_ui_locale=preferred_ui_locale,
            preferred_content_locale=preferred_content_locale,
        )
        self._session.add(user)
        self._session.add(UserRole(user_id=user_id, role_id=student_role_id))
        await self._session.flush()
        return await self._with_roles(user)

    async def update_password_hash(self, user_id: UUID, password_hash: str) -> None:
        user = await self._session.get(User, user_id)
        if user is not None:
            user.password_hash = password_hash
            user.updated_at = datetime.now(UTC)
            await self._session.flush()

    async def update_profile(
        self,
        user_id: UUID,
        *,
        display_name: str | None,
        preferred_ui_locale: str | None,
        preferred_content_locale: str | None,
        education_track: str | None = None,
        stage: str | None = None,
        grade_level_id: UUID | None = None,
        stream: str | None = None,
        academic_year: str | None = None,
        clear_academic_profile: bool = False,
    ) -> UserAccount | None:
        user = await self._session.get(User, user_id)
        if user is None:
            return None
        if display_name is not None:
            user.display_name = display_name
        if preferred_ui_locale is not None:
            user.preferred_ui_locale = preferred_ui_locale
        if preferred_content_locale is not None:
            user.preferred_content_locale = preferred_content_locale
        if clear_academic_profile:
            user.education_track = None
            user.stage = None
            user.grade_level_id = None
            user.stream = None
            user.academic_year = None
        else:
            if education_track is not None:
                user.education_track = education_track
            if stage is not None:
                user.stage = stage
            if grade_level_id is not None:
                user.grade_level_id = grade_level_id
            if stream is not None:
                user.stream = stream
            if academic_year is not None:
                user.academic_year = academic_year
        user.updated_at = datetime.now(UTC)
        await self._session.flush()
        return await self._with_roles(user)

    async def update_avatar(
        self,
        user_id: UUID,
        *,
        storage_key: str,
        mime_type: str,
        size_bytes: int,
        sha256: str,
    ) -> tuple[UserAccount, str | None] | None:
        user = (
            await self._session.scalars(select(User).where(User.id == user_id).with_for_update())
        ).first()
        if user is None:
            return None
        previous_storage_key = user.avatar_storage_key
        now = datetime.now(UTC)
        user.avatar_storage_key = storage_key
        user.avatar_mime_type = mime_type
        user.avatar_size_bytes = size_bytes
        user.avatar_sha256 = sha256
        user.avatar_updated_at = now
        user.updated_at = now
        await self._session.flush()
        return await self._with_roles(user), previous_storage_key

    async def avatar_reference_count(self, storage_key: str) -> int:
        value = await self._session.scalar(
            select(func.count()).select_from(User).where(User.avatar_storage_key == storage_key)
        )
        return int(value or 0)

    async def list_after(self, cursor: UUID | None, limit: int) -> list[UserAccount]:
        statement = select(User).order_by(User.id).limit(limit)
        if cursor is not None:
            statement = statement.where(User.id > cursor)
        users = list((await self._session.scalars(statement)).all())
        return [await self._with_roles(user) for user in users]

    async def _with_roles(self, user: User) -> UserAccount:
        role_names = tuple(
            sorted(
                (
                    await self._session.scalars(
                        select(Role.name)
                        .join(UserRole, UserRole.role_id == Role.id)
                        .where(UserRole.user_id == user.id)
                    )
                ).all()
            )
        )
        return self._account(user, role_names)

    @staticmethod
    def _account(user: User, role_names: list[str] | tuple[str, ...]) -> UserAccount:
        return UserAccount(
            id=user.id,
            email=user.email,
            display_name=user.display_name,
            password_hash=user.password_hash,
            status=cast(UserStatus, user.status),
            preferred_ui_locale=cast(LocaleCode, user.preferred_ui_locale),
            preferred_content_locale=cast(LocaleCode, user.preferred_content_locale),
            avatar_storage_key=user.avatar_storage_key,
            avatar_mime_type=user.avatar_mime_type,
            avatar_size_bytes=user.avatar_size_bytes,
            avatar_sha256=user.avatar_sha256,
            avatar_updated_at=user.avatar_updated_at,
            roles=cast(tuple[RoleName, ...], tuple(sorted(role_names))),
            created_at=user.created_at,
            updated_at=user.updated_at,
            education_track=cast(EducationTrack | None, user.education_track),
            stage=cast(EducationStage | None, user.stage),
            grade_level_id=user.grade_level_id,
            stream=cast(AcademicStream | None, user.stream),
            academic_year=user.academic_year,
        )
