from __future__ import annotations

from datetime import date, datetime
from uuid import UUID

from sqlalchemy import delete, func, select
from sqlalchemy.ext.asyncio import AsyncSession

from app.modules.planner.models import StudySession, StudyTask
from app.modules.planner.schemas import TaskBucket


class PlannerRepository:
    def __init__(self, session: AsyncSession) -> None:
        self._session = session

    async def get_task(
        self, user_id: UUID, task_id: UUID, *, lock: bool = False
    ) -> StudyTask | None:
        statement = select(StudyTask).where(StudyTask.user_id == user_id, StudyTask.id == task_id)
        if lock:
            statement = statement.with_for_update()
        return (await self._session.scalars(statement)).one_or_none()

    async def list_tasks(
        self,
        user_id: UUID,
        *,
        bucket: TaskBucket,
        from_date: date,
        to_date: date,
        today: date,
        limit: int,
        offset: int,
    ) -> tuple[list[StudyTask], int]:
        statement = select(StudyTask).where(StudyTask.user_id == user_id)
        if bucket == "overdue":
            statement = statement.where(StudyTask.status == "pending", StudyTask.due_date < today)
        elif bucket == "completed":
            statement = statement.where(StudyTask.status == "completed")
        else:
            statement = statement.where(
                StudyTask.due_date >= from_date, StudyTask.due_date <= to_date
            )
        total = int(
            await self._session.scalar(select(func.count()).select_from(statement.subquery())) or 0
        )
        order = (
            (StudyTask.completed_at.desc(), StudyTask.id)
            if bucket == "completed"
            else (StudyTask.due_date, StudyTask.id)
        )
        rows = (
            await self._session.scalars(statement.order_by(*order).limit(limit).offset(offset))
        ).all()
        return list(rows), total

    async def delete_task(self, user_id: UUID, task_id: UUID) -> bool:
        result = await self._session.execute(
            delete(StudyTask)
            .where(StudyTask.user_id == user_id, StudyTask.id == task_id)
            .returning(StudyTask.id)
        )
        return result.scalar_one_or_none() is not None

    async def count_due(
        self, user_id: UUID, *, start: date, end: date, status: str | None = None
    ) -> int:
        statement = select(func.count(StudyTask.id)).where(
            StudyTask.user_id == user_id, StudyTask.due_date >= start, StudyTask.due_date < end
        )
        if status is not None:
            statement = statement.where(StudyTask.status == status)
        return int(await self._session.scalar(statement) or 0)

    async def count_overdue(self, user_id: UUID, today: date) -> int:
        value = await self._session.scalar(
            select(func.count(StudyTask.id)).where(
                StudyTask.user_id == user_id,
                StudyTask.status == "pending",
                StudyTask.due_date < today,
            )
        )
        return int(value or 0)

    async def count_completed(self, user_id: UUID) -> int:
        value = await self._session.scalar(
            select(func.count(StudyTask.id)).where(
                StudyTask.user_id == user_id, StudyTask.status == "completed"
            )
        )
        return int(value or 0)

    async def active_session(self, user_id: UUID, *, lock: bool = False) -> StudySession | None:
        statement = select(StudySession).where(
            StudySession.user_id == user_id, StudySession.ended_at.is_(None)
        )
        if lock:
            statement = statement.with_for_update()
        return (await self._session.scalars(statement)).one_or_none()

    async def get_session(
        self, user_id: UUID, session_id: UUID, *, lock: bool = False
    ) -> StudySession | None:
        statement = select(StudySession).where(
            StudySession.user_id == user_id, StudySession.id == session_id
        )
        if lock:
            statement = statement.with_for_update()
        return (await self._session.scalars(statement)).one_or_none()

    async def sessions_overlapping(
        self, user_id: UUID, start: datetime, end: datetime
    ) -> list[StudySession]:
        return list(
            (
                await self._session.scalars(
                    select(StudySession).where(
                        StudySession.user_id == user_id,
                        StudySession.ended_at.is_not(None),
                        StudySession.ended_at > start,
                        StudySession.started_at < end,
                    )
                )
            ).all()
        )
