from __future__ import annotations

from datetime import datetime
from uuid import UUID

from sqlalchemy import func, select, update
from sqlalchemy.ext.asyncio import AsyncSession

from app.modules.auth.models import PasswordResetCode


class PasswordResetRepository:
    def __init__(self, session: AsyncSession) -> None:
        self._session = session

    async def latest_for_user(self, user_id: UUID, *, for_update: bool) -> PasswordResetCode | None:
        statement = (
            select(PasswordResetCode)
            .where(PasswordResetCode.user_id == user_id)
            .order_by(PasswordResetCode.created_at.desc(), PasswordResetCode.id.desc())
            .limit(1)
        )
        if for_update:
            statement = statement.with_for_update()
        return (await self._session.scalars(statement)).one_or_none()

    async def invalidate_unused(self, user_id: UUID, *, used_at: datetime) -> None:
        await self._session.execute(
            update(PasswordResetCode)
            .where(PasswordResetCode.user_id == user_id, PasswordResetCode.used_at.is_(None))
            .values(used_at=used_at)
        )

    async def count_recent_for_user(self, user_id: UUID, *, since: datetime) -> int:
        count = await self._session.scalar(
            select(func.count(PasswordResetCode.id)).where(
                PasswordResetCode.user_id == user_id,
                PasswordResetCode.created_at >= since,
            )
        )
        return int(count or 0)

    async def create(
        self,
        *,
        code_id: UUID,
        user_id: UUID,
        code_hash: str,
        created_at: datetime,
        expires_at: datetime,
    ) -> PasswordResetCode:
        record = PasswordResetCode(
            id=code_id,
            user_id=user_id,
            code_hash=code_hash,
            created_at=created_at,
            expires_at=expires_at,
            failed_attempts=0,
        )
        self._session.add(record)
        await self._session.flush()
        return record

    async def mark_failed(self, record: PasswordResetCode, *, at: datetime) -> None:
        record.failed_attempts += 1
        if record.failed_attempts >= 5:
            record.used_at = at
        await self._session.flush()
