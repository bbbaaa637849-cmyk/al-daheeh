from __future__ import annotations

from datetime import datetime
from uuid import UUID

from sqlalchemy import select, update
from sqlalchemy.ext.asyncio import AsyncSession

from app.modules.auth.models import AuthSession


class AuthSessionRepository:
    def __init__(self, session: AsyncSession) -> None:
        self._session = session

    async def create(
        self,
        *,
        session_id: UUID,
        family_id: UUID,
        user_id: UUID,
        refresh_token_hash: str,
        installation_id: str,
        device_name: str,
        platform: str,
        os_version: str,
        approx_location: str | None,
        last_active_at: datetime,
        expires_at: datetime,
    ) -> AuthSession:
        auth_session = AuthSession(
            id=session_id,
            family_id=family_id,
            user_id=user_id,
            refresh_token_hash=refresh_token_hash,
            installation_id=installation_id,
            device_name=device_name,
            platform=platform,
            os_version=os_version,
            approx_location=approx_location,
            last_active_at=last_active_at,
            expires_at=expires_at,
        )
        self._session.add(auth_session)
        await self._session.flush()
        return auth_session

    async def get_by_refresh_hash_for_update(self, token_hash: str) -> AuthSession | None:
        statement = (
            select(AuthSession)
            .where(AuthSession.refresh_token_hash == token_hash)
            .with_for_update()
        )
        return (await self._session.execute(statement)).scalar_one_or_none()

    async def get_by_id(self, session_id: UUID) -> AuthSession | None:
        return await self._session.get(AuthSession, session_id)

    async def get_owned(self, session_id: UUID, user_id: UUID) -> AuthSession | None:
        return (
            await self._session.scalars(
                select(AuthSession).where(
                    AuthSession.id == session_id,
                    AuthSession.user_id == user_id,
                )
            )
        ).one_or_none()

    async def list_active(self, user_id: UUID, now: datetime) -> list[AuthSession]:
        return list(
            (
                await self._session.scalars(
                    select(AuthSession)
                    .where(
                        AuthSession.user_id == user_id,
                        AuthSession.revoked_at.is_(None),
                        AuthSession.rotated_at.is_(None),
                        AuthSession.expires_at > now,
                    )
                    .order_by(AuthSession.last_active_at.desc(), AuthSession.created_at.desc())
                )
            ).all()
        )

    async def mark_rotated(
        self,
        auth_session: AuthSession,
        *,
        rotated_at: datetime,
        replacement_id: UUID,
    ) -> None:
        auth_session.rotated_at = rotated_at
        auth_session.replaced_by_session_id = replacement_id
        await self._session.flush()

    async def revoke_family(self, family_id: UUID, revoked_at: datetime) -> None:
        await self._session.execute(
            update(AuthSession)
            .where(AuthSession.family_id == family_id, AuthSession.revoked_at.is_(None))
            .values(revoked_at=revoked_at)
        )

    async def revoke_user_sessions(self, user_id: UUID, revoked_at: datetime) -> None:
        await self._session.execute(
            update(AuthSession)
            .where(AuthSession.user_id == user_id, AuthSession.revoked_at.is_(None))
            .values(revoked_at=revoked_at)
        )

    async def revoke_other_sessions(
        self, user_id: UUID, current_family_id: UUID, revoked_at: datetime
    ) -> None:
        await self._session.execute(
            update(AuthSession)
            .where(
                AuthSession.user_id == user_id,
                AuthSession.family_id != current_family_id,
                AuthSession.revoked_at.is_(None),
            )
            .values(revoked_at=revoked_at)
        )

    async def revoke_installation(
        self, user_id: UUID, installation_id: str, revoked_at: datetime
    ) -> None:
        family_ids = list(
            (
                await self._session.scalars(
                    select(AuthSession.family_id).where(
                        AuthSession.user_id == user_id,
                        AuthSession.installation_id == installation_id,
                        AuthSession.revoked_at.is_(None),
                    )
                )
            ).all()
        )
        if family_ids:
            await self._session.execute(
                update(AuthSession)
                .where(
                    AuthSession.family_id.in_(family_ids),
                    AuthSession.revoked_at.is_(None),
                )
                .values(revoked_at=revoked_at)
            )

    async def touch(self, auth_session: AuthSession, at: datetime) -> None:
        auth_session.last_active_at = at
        await self._session.flush()
