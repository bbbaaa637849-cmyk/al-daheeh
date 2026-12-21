from __future__ import annotations

from datetime import UTC, date, datetime, timedelta, timezone


def week_bounds(today: date) -> tuple[date, date]:
    start = today - timedelta(days=today.weekday())
    return start, start + timedelta(days=7)


def local_week_utc_bounds(today: date, utc_offset_minutes: int) -> tuple[datetime, datetime]:
    start, end = week_bounds(today)
    offset = timezone(timedelta(minutes=utc_offset_minutes))
    return (
        datetime.combine(start, datetime.min.time(), offset).astimezone(UTC),
        datetime.combine(end, datetime.min.time(), offset).astimezone(UTC),
    )


def overlap_seconds(
    started_at: datetime, ended_at: datetime, window_start: datetime, window_end: datetime
) -> int:
    start = max(started_at, window_start)
    end = min(ended_at, window_end)
    return max(0, int((end - start).total_seconds()))


def progress_percent(completed: int, total: int) -> int:
    return 0 if total == 0 else round(100 * completed / total)
