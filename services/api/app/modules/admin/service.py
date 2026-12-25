from __future__ import annotations

from datetime import UTC, datetime, timedelta
from uuid import UUID

from app.modules.admin.repository import AdminDashboardRepository
from app.modules.admin.schemas import AdminDashboard


class AdminDashboardService:
    def __init__(self, repository: AdminDashboardRepository) -> None:
        self._repository = repository

    async def dashboard(
        self,
        *,
        now: datetime | None = None,
        stage: str | None = None,
        grade_level_id: UUID | None = None,
        education_track: str | None = None,
        stream: str | None = None,
        term: str | None = None,
    ) -> AdminDashboard:
        instant = now or datetime.now(UTC)
        active_since = instant - timedelta(days=30)
        first_day = instant.date() - timedelta(days=6)
        daily_since = datetime.combine(first_day, datetime.min.time(), tzinfo=UTC)
        next_day = datetime.combine(
            instant.date() + timedelta(days=1), datetime.min.time(), tzinfo=UTC
        )
        inventory = await self._repository.inventory(
            active_since=active_since,
            stage=stage,
            grade_level_id=grade_level_id,
            education_track=education_track,
            stream=stream,
            term=term,
        )
        daily = await self._repository.daily_activity(
            since=daily_since,
            through=next_day,
            stage=stage,
            grade_level_id=grade_level_id,
            education_track=education_track,
            stream=stream,
            term=term,
        )
        exam_perf = await self._repository.exam_performance_summary(
            stage=stage,
            grade_level_id=grade_level_id,
            education_track=education_track,
            stream=stream,
            term=term,
        )
        stages = await self._repository.stage_breakdown(
            active_since=active_since,
            stage=stage,
            grade_level_id=grade_level_id,
            education_track=education_track,
            stream=stream,
            term=term,
        )
        tracks = await self._repository.track_breakdown(
            active_since=active_since,
            stage=stage,
            grade_level_id=grade_level_id,
            education_track=education_track,
            stream=stream,
        )
        kinds = await self._repository.assessment_kind_breakdown(
            stage=stage,
            grade_level_id=grade_level_id,
            education_track=education_track,
            stream=stream,
            term=term,
        )
        audit = await self._repository.recent_activity()
        return AdminDashboard.model_validate(
            {
                "generated_at": instant,
                "active_window_start": active_since,
                "inventory": inventory,
                "daily_activity": daily,
                "recent_activity": audit,
                "exam_pass_rate": exam_perf["exam_pass_rate"],
                "average_exam_percentage": exam_perf["average_exam_percentage"],
                "stage_breakdown": stages,
                "track_breakdown": tracks,
                "assessment_kind_breakdown": kinds,
                "applied_filters": {
                    "stage": stage,
                    "grade_level_id": grade_level_id,
                    "education_track": education_track,
                    "stream": stream,
                    "term": term,
                },
            }
        )
