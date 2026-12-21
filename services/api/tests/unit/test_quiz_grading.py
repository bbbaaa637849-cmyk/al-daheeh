from datetime import UTC, datetime, timedelta
from decimal import Decimal

from app.modules.assessments.grading import (
    QuizScoreItem,
    calculate_quiz_score,
    calculate_time_spent_seconds,
)


def test_quiz_score_counts_correct_wrong_and_unanswered_answers() -> None:
    score = calculate_quiz_score(
        [
            QuizScoreItem(marks=2, is_correct=True),
            QuizScoreItem(marks=3, is_correct=False),
            QuizScoreItem(marks=5, is_correct=None),
        ],
        passing_score_percentage=20,
    )

    assert score.awarded_marks == 2
    assert score.max_marks == 10
    assert score.percentage == Decimal("20.00")
    assert score.passed is True
    assert score.correct_answers == 1
    assert score.wrong_answers == 1
    assert score.unanswered_questions == 1


def test_quiz_passing_threshold_uses_exact_marks_before_display_rounding() -> None:
    items = [
        QuizScoreItem(marks=2, is_correct=True),
        QuizScoreItem(marks=1, is_correct=False),
    ]

    below = calculate_quiz_score(items, passing_score_percentage=67)
    passed = calculate_quiz_score(items, passing_score_percentage=66)

    assert below.percentage == Decimal("66.67")
    assert below.passed is False
    assert passed.passed is True


def test_time_spent_is_clamped_to_attempt_window() -> None:
    started = datetime(2026, 9, 14, 10, 0, tzinfo=UTC)
    deadline = started + timedelta(minutes=5)

    assert (
        calculate_time_spent_seconds(
            started_at=started,
            submitted_at=started + timedelta(seconds=73),
            deadline_at=deadline,
        )
        == 73
    )
    assert (
        calculate_time_spent_seconds(
            started_at=started,
            submitted_at=deadline + timedelta(minutes=10),
            deadline_at=deadline,
        )
        == 300
    )
    assert (
        calculate_time_spent_seconds(
            started_at=started,
            submitted_at=started - timedelta(seconds=1),
            deadline_at=deadline,
        )
        == 0
    )
