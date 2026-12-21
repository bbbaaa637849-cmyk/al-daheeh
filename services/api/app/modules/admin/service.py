from __future__ import annotations

from datetime import UTC, datetime, timedelta

from app.modules.admin.repository import AdminDashboardRepository
from app.modules.admin.schemas import AdminDashboard


class AdminDashboardService:
    def __init__(self, repository: AdminDashboardRepository) -> None:
        self._repository = repository

    async def dashboard(self, *, now: datetime | None = None) -> AdminDashboard:
        instant = now or datetime.now(UTC)
        active_since = instant - timedelta(days=30)
        first_day = instant.date() - timedelta(days=6)
        daily_since = datetime.combine(first_day, datetime.min.time(), tzinfo=UTC)
        next_day = datetime.combine(
            instant.date() + timedelta(days=1), datetime.min.time(), tzinfo=UTC
        )
        inventory = await self._repository.inventory(active_since=active_since)
        daily = await self._repository.daily_activity(since=daily_since, through=next_day)
        audit = await self._repository.recent_activity()
        return AdminDashboard.model_validate(
            {
                "generated_at": instant,
                "active_window_start": active_since,
                "inventory": inventory,
                "daily_activity": daily,
                "recent_activity": audit,
            }
        )
