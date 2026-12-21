from __future__ import annotations

from datetime import UTC, date, datetime, timedelta
from uuid import UUID

from sqlalchemy.ext.asyncio import AsyncSession

from app.modules.catalog.service import CatalogService
from app.modules.progress.repository import ProgressRepository
from app.modules.progress.schemas import LessonCompletionView, ProgressDashboard


def utc_week_start(today: date) -> date:
    return today - timedelta(days=today.weekday())


class ProgressService:
    def __init__(
        self, *, repository: ProgressRepository, catalog: CatalogService, session: AsyncSession
    ) -> None:
        self._repository = repository
        self._catalog = catalog
        self._session = session

    async def dashboard(
        self,
        *,
        user_id: UUID,
        locale: str,
        subject_limit: int,
        subject_offset: int,
        today: date | None = None,
    ) -> ProgressDashboard:
        week_start = utc_week_start(today or datetime.now(UTC).date())
        week_instant = datetime.combine(week_start, datetime.min.time(), tzinfo=UTC)
        subject_total = await self._repository.subjects_total()
        subject_rows = await self._repository.subjects(
            user_id=user_id, locale=locale, limit=subject_limit, offset=subject_offset
        )
        return ProgressDashboard.model_validate(
            {
                "overview": await self._repository.overview(user_id),
                "subjects": subject_rows,
                "subjects_total": subject_total,
                "subjects_next_offset": (
                    subject_offset + len(subject_rows)
                    if subject_rows and subject_offset + len(subject_rows) < subject_total
                    else None
                ),
                "week_start": week_start,
                "weekly_study": await self._repository.weekly_study(
                    user_id=user_id, week_start=week_instant
                ),
                "recent_quizzes": await self._repository.recent_quizzes(
                    user_id=user_id, locale=locale
                ),
                "weak_topics": await self._repository.weak_topics(user_id=user_id, locale=locale),
            }
        )

    async def lesson_completion(self, *, user_id: UUID, content_id: UUID) -> LessonCompletionView:
        await self._catalog.require_visible_lesson(content_id)
        row = await self._repository.get_lesson_completion(user_id=user_id, content_id=content_id)
        return LessonCompletionView(
            content_id=content_id,
            completed=row is not None,
            completed_at=row.completed_at if row else None,
        )

    async def set_lesson_completion(
        self, *, user_id: UUID, content_id: UUID, completed: bool
    ) -> LessonCompletionView:
        await self._catalog.require_visible_lesson(content_id)
        if completed:
            await self._repository.mark_lesson_complete(user_id=user_id, content_id=content_id)
        else:
            await self._repository.remove_lesson_completion(user_id=user_id, content_id=content_id)
        await self._session.commit()
        return await self.lesson_completion(user_id=user_id, content_id=content_id)
