from datetime import UTC, date, datetime, timedelta

from app.modules.planner.scheduling import (
    local_week_utc_bounds,
    overlap_seconds,
    progress_percent,
    week_bounds,
)


def test_week_starts_monday_and_covers_seven_days() -> None:
    assert week_bounds(date(2026, 10, 16)) == (date(2026, 10, 12), date(2026, 10, 19))
    assert week_bounds(date(2026, 10, 18)) == (date(2026, 10, 12), date(2026, 10, 19))
    assert week_bounds(date(2026, 10, 19)) == (date(2026, 10, 19), date(2026, 10, 26))


def test_local_week_boundaries_respect_client_offset() -> None:
    start, end = local_week_utc_bounds(date(2026, 10, 16), 120)
    assert start == datetime(2026, 10, 11, 22, tzinfo=UTC)
    assert end == datetime(2026, 10, 18, 22, tzinfo=UTC)


def test_measured_study_time_is_clipped_to_week() -> None:
    start = datetime(2026, 10, 12, tzinfo=UTC)
    end = start + timedelta(days=7)
    assert (
        overlap_seconds(start - timedelta(minutes=20), start + timedelta(minutes=30), start, end)
        == 1800
    )
    assert overlap_seconds(end + timedelta(minutes=1), end + timedelta(minutes=10), start, end) == 0


def test_weekly_progress_uses_completed_count_not_estimate() -> None:
    assert progress_percent(0, 0) == 0
    assert progress_percent(2, 3) == 67
    assert progress_percent(3, 3) == 100
