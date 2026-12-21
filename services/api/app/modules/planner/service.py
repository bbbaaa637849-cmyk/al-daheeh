from __future__ import annotations

from datetime import UTC, date, datetime, timedelta
from typing import cast
from uuid import UUID, uuid4

from sqlalchemy.exc import IntegrityError
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.errors import ConflictError, InvalidRequestError, NotFoundError
from app.modules.catalog.service import CatalogService
from app.modules.planner.models import StudySession, StudyTask
from app.modules.planner.repository import PlannerRepository
from app.modules.planner.scheduling import (
    local_week_utc_bounds,
    overlap_seconds,
    progress_percent,
    week_bounds,
)
from app.modules.planner.schemas import (
    PlannerDashboard,
    Priority,
    StudySessionView,
    TaskBucket,
    TaskInput,
    TaskPage,
    TaskStatus,
    TaskView,
)


class PlannerService:
    def __init__(
        self, *, repository: PlannerRepository, catalog: CatalogService, session: AsyncSession
    ) -> None:
        self._repository = repository
        self._catalog = catalog
        self._session = session

    async def create_task(self, user_id: UUID, payload: TaskInput) -> TaskView:
        await self._catalog.validate_study_classification(payload.subject_id, payload.chapter_id)
        task = StudyTask(
            id=uuid4(),
            user_id=user_id,
            title=payload.title,
            notes=payload.notes,
            subject_id=payload.subject_id,
            chapter_id=payload.chapter_id,
            priority=payload.priority,
            estimated_minutes=payload.estimated_minutes,
            due_date=payload.due_date,
            status="pending",
        )
        self._session.add(task)
        await self._session.flush()
        await self._session.refresh(task)
        await self._session.commit()
        return task_view(task)

    async def get_task(self, user_id: UUID, task_id: UUID) -> TaskView:
        task = await self._repository.get_task(user_id, task_id)
        if task is None:
            raise NotFoundError("Study task not found.")
        return task_view(task)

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
    ) -> TaskPage:
        if to_date < from_date or (to_date - from_date).days > 31:
            raise InvalidRequestError(code="invalid_date_range", detail="Choose at most 32 days.")
        rows, total = await self._repository.list_tasks(
            user_id,
            bucket=bucket,
            from_date=from_date,
            to_date=to_date,
            today=today,
            limit=limit,
            offset=offset,
        )
        return TaskPage(
            items=[task_view(item) for item in rows], total=total, limit=limit, offset=offset
        )

    async def update_task(self, user_id: UUID, task_id: UUID, payload: TaskInput) -> TaskView:
        task = await self._repository.get_task(user_id, task_id, lock=True)
        if task is None:
            raise NotFoundError("Study task not found.")
        await self._catalog.validate_study_classification(payload.subject_id, payload.chapter_id)
        task.title = payload.title
        task.notes = payload.notes
        task.subject_id = payload.subject_id
        task.chapter_id = payload.chapter_id
        task.priority = payload.priority
        task.estimated_minutes = payload.estimated_minutes
        task.due_date = payload.due_date
        task.updated_at = datetime.now(UTC)
        await self._session.commit()
        return task_view(task)

    async def set_completion(self, user_id: UUID, task_id: UUID, *, completed: bool) -> TaskView:
        task = await self._repository.get_task(user_id, task_id, lock=True)
        if task is None:
            raise NotFoundError("Study task not found.")
        if (task.status == "completed") == completed:
            return task_view(task)
        if completed:
            active = await self._repository.active_session(user_id)
            if active is not None and active.task_id == task_id:
                raise ConflictError(
                    code="active_study_session", detail="Stop studying before completing this task."
                )
        now = datetime.now(UTC)
        task.status = "completed" if completed else "pending"
        task.completed_at = now if completed else None
        task.updated_at = now
        await self._session.commit()
        return task_view(task)

    async def delete_task(self, user_id: UUID, task_id: UUID) -> None:
        if await self._repository.get_task(user_id, task_id, lock=True) is None:
            raise NotFoundError("Study task not found.")
        active = await self._repository.active_session(user_id)
        if active is not None and active.task_id == task_id:
            raise ConflictError(
                code="active_study_session", detail="Stop studying before deleting this task."
            )
        if not await self._repository.delete_task(user_id, task_id):
            raise NotFoundError("Study task not found.")
        await self._session.commit()

    async def start_session(self, user_id: UUID, task_id: UUID) -> StudySessionView:
        task = await self._repository.get_task(user_id, task_id, lock=True)
        if task is None:
            raise NotFoundError("Study task not found.")
        if task.status != "pending":
            raise ConflictError(code="task_completed", detail="Reopen the task before studying.")
        if await self._repository.active_session(user_id) is not None:
            raise ConflictError(
                code="active_study_session", detail="A study session is already active."
            )
        record = StudySession(
            id=uuid4(), user_id=user_id, task_id=task_id, started_at=datetime.now(UTC)
        )
        self._session.add(record)
        try:
            await self._session.commit()
        except IntegrityError as error:
            await self._session.rollback()
            raise ConflictError(
                code="active_study_session", detail="A study session is already active."
            ) from error
        return session_view(record)

    async def stop_session(self, user_id: UUID, session_id: UUID) -> StudySessionView:
        record = await self._repository.get_session(user_id, session_id, lock=True)
        if record is None:
            raise NotFoundError("Study session not found.")
        if record.ended_at is None:
            record.ended_at = datetime.now(UTC)
            await self._session.commit()
        return session_view(record)

    async def dashboard(
        self, user_id: UUID, *, today: date, utc_offset_minutes: int
    ) -> PlannerDashboard:
        week_start, week_end = week_bounds(today)
        utc_start, utc_end = local_week_utc_bounds(today, utc_offset_minutes)
        total = await self._repository.count_due(user_id, start=week_start, end=week_end)
        completed = await self._repository.count_due(
            user_id, start=week_start, end=week_end, status="completed"
        )
        sessions = await self._repository.sessions_overlapping(user_id, utc_start, utc_end)
        seconds = sum(
            overlap_seconds(item.started_at, item.ended_at, utc_start, utc_end)
            for item in sessions
            if item.ended_at is not None
        )
        active = await self._repository.active_session(user_id)
        return PlannerDashboard(
            today=today,
            today_count=await self._repository.count_due(
                user_id, start=today, end=today + timedelta(days=1), status="pending"
            ),
            overdue_count=await self._repository.count_overdue(user_id, today),
            completed_count=await self._repository.count_completed(user_id),
            weekly_completed_count=completed,
            weekly_total_count=total,
            weekly_progress_percent=progress_percent(completed, total),
            weekly_study_seconds=seconds,
            active_session=session_view(active) if active is not None else None,
        )


def task_view(task: StudyTask) -> TaskView:
    return TaskView(
        id=task.id,
        title=task.title,
        notes=task.notes,
        subject_id=task.subject_id,
        chapter_id=task.chapter_id,
        priority=cast(Priority, task.priority),
        estimated_minutes=task.estimated_minutes,
        due_date=task.due_date,
        status=cast(TaskStatus, task.status),
        completed_at=task.completed_at,
        created_at=task.created_at,
        updated_at=task.updated_at,
    )


def session_view(record: StudySession) -> StudySessionView:
    ended = record.ended_at or datetime.now(UTC)
    return StudySessionView(
        id=record.id,
        task_id=record.task_id,
        started_at=record.started_at,
        ended_at=record.ended_at,
        duration_seconds=max(0, int((ended - record.started_at).total_seconds())),
    )
