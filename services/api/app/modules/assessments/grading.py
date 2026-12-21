from __future__ import annotations

import math
import re
from dataclasses import dataclass
from datetime import datetime
from decimal import ROUND_HALF_UP, Decimal, InvalidOperation
from typing import cast

from app.core.errors import InvalidRequestError
from app.modules.assessments.schemas import AnswerValue


def validate_answer(
    question_type: str,
    answer: AnswerValue,
    *,
    option_keys: set[str] | None = None,
) -> None:
    invalid = False
    if question_type == "multiple_choice":
        invalid = not isinstance(answer, str) or answer not in (option_keys or set())
    elif question_type == "true_false":
        invalid = not isinstance(answer, bool)
    elif question_type == "numerical":
        invalid = isinstance(answer, bool) or not isinstance(answer, (int, float))
        invalid = invalid or (isinstance(answer, (int, float)) and not math.isfinite(float(answer)))
    elif question_type == "short_answer":
        invalid = not isinstance(answer, str) or not answer.strip()
    else:
        invalid = True
    if invalid:
        raise InvalidRequestError(
            code="invalid_question_answer",
            detail=f"The submitted answer is invalid for question type '{question_type}'.",
        )


def grade_answer(question_type: str, answer: AnswerValue, correct_answer: object) -> bool:
    if question_type == "short_answer":
        return _normalize_short(cast(str, answer)) == _normalize_short(cast(str, correct_answer))
    if question_type == "numerical":
        try:
            return Decimal(str(answer)) == Decimal(str(correct_answer))
        except InvalidOperation:
            return False
    return answer == correct_answer


def practice_awarded_marks(
    question_type: str,
    answer: AnswerValue,
    correct_answer: object,
    marks: int,
    partial_credit_keywords: list[str],
) -> int:
    if grade_answer(question_type, answer, correct_answer):
        return marks
    if question_type != "short_answer" or marks < 2 or not partial_credit_keywords:
        return 0
    normalized = _normalize_short(cast(str, answer))
    matched = sum(
        re.search(r"(?<!\w)" + re.escape(_normalize_short(keyword)) + r"(?!\w)", normalized)
        is not None
        for keyword in partial_credit_keywords
    )
    if not matched:
        return 0
    return max(1, min(marks - 1, marks * matched // len(partial_credit_keywords)))


@dataclass(frozen=True, slots=True)
class QuizScoreItem:
    marks: int
    is_correct: bool | None


@dataclass(frozen=True, slots=True)
class QuizScore:
    awarded_marks: int
    max_marks: int
    percentage: Decimal
    passed: bool
    correct_answers: int
    wrong_answers: int
    unanswered_questions: int


def calculate_quiz_score(items: list[QuizScoreItem], *, passing_score_percentage: int) -> QuizScore:
    if not items:
        raise ValueError("A quiz score requires at least one question.")
    if not 0 <= passing_score_percentage <= 100:
        raise ValueError("Passing score percentage must be between 0 and 100.")
    if any(item.marks <= 0 for item in items):
        raise ValueError("Question marks must be positive.")

    max_marks = sum(item.marks for item in items)
    correct = sum(item.is_correct is True for item in items)
    wrong = sum(item.is_correct is False for item in items)
    unanswered = sum(item.is_correct is None for item in items)
    awarded = sum(item.marks for item in items if item.is_correct is True)
    raw_percentage = Decimal(awarded * 100) / Decimal(max_marks)
    percentage = raw_percentage.quantize(Decimal("0.01"), rounding=ROUND_HALF_UP)
    passed = awarded * 100 >= passing_score_percentage * max_marks
    return QuizScore(
        awarded_marks=awarded,
        max_marks=max_marks,
        percentage=percentage,
        passed=passed,
        correct_answers=correct,
        wrong_answers=wrong,
        unanswered_questions=unanswered,
    )


def calculate_time_spent_seconds(
    *, started_at: datetime, submitted_at: datetime, deadline_at: datetime
) -> int:
    effective_end = min(max(submitted_at, started_at), deadline_at)
    return max(0, int((effective_end - started_at).total_seconds()))


def _normalize_short(value: str) -> str:
    return " ".join(value.casefold().split())
