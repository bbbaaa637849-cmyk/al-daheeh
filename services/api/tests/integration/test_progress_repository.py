from datetime import UTC, datetime, timedelta
from uuid import UUID, uuid4

import httpx
from fastapi import FastAPI

from app.modules.planner.models import StudySession
from app.modules.progress.repository import ProgressRepository
from tests.api.test_student_progress import _register


async def test_utc_week_clips_finished_sessions_at_day_boundaries(
    client: httpx.AsyncClient, test_app: FastAPI
) -> None:
    user_id, _ = await _register(client, "progress-boundary@example.com")
    monday = datetime(2026, 1, 5, tzinfo=UTC)
    async with test_app.state.database.session_factory() as session:
        session.add_all(
            [
                StudySession(
                    id=uuid4(),
                    user_id=UUID(user_id),
                    started_at=monday - timedelta(minutes=30),
                    ended_at=monday + timedelta(minutes=30),
                ),
                StudySession(
                    id=uuid4(),
                    user_id=UUID(user_id),
                    started_at=monday + timedelta(hours=23, minutes=59),
                    ended_at=monday + timedelta(days=1, minutes=1),
                ),
                StudySession(
                    id=uuid4(),
                    user_id=UUID(user_id),
                    started_at=monday + timedelta(days=1),
                    ended_at=None,
                ),
            ]
        )
        await session.commit()
        repository = ProgressRepository(session)
        days = await repository.weekly_study(user_id=UUID(user_id), week_start=monday)
        overview = await repository.overview(UUID(user_id))

    assert [day["study_duration_seconds"] for day in days] == [1860, 60, 0, 0, 0, 0, 0]
    assert [day["sessions"] for day in days] == [2, 1, 0, 0, 0, 0, 0]
    assert overview["study_sessions"] == 2
    assert overview["study_duration_seconds"] == 3720
