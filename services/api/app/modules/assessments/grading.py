from __future__ import annotations

import math
import re
from dataclasses import dataclass
from datetime import datetime
from decimal import ROUND_HALF_UP, Decimal, InvalidOperation
from typing import cast

from app.core.errors import InvalidRequestError
from app.modules.assessments.schemas import AnswerValue

_MARKS_QUANT = Decimal("0.01")
_ZERO = Decimal("0.00")

_ARABIC_DIACRITICS_RE = re.compile(
    r"[\u0610-\u061a\u0640\u064b-\u065f\u0670\u06d6-\u06dc\u06df-\u06e8\u06ea-\u06ed]"
)
_ARABIC_TRANSLATION_TABLE = str.maketrans(
    {
        "أ": "ا",
        "إ": "ا",
        "آ": "ا",
        "ٱ": "ا",
        "ة": "ه",
        "ى": "ي",
        "٠": "0",
        "١": "1",
        "٢": "2",
        "٣": "3",
        "٤": "4",
        "٥": "5",
        "٦": "6",
        "٧": "7",
        "٨": "8",
        "٩": "9",
        "۰": "0",
        "۱": "1",
        "۲": "2",
        "۳": "3",
        "۴": "4",
        "۵": "5",
        "۶": "6",
        "۷": "7",
        "۸": "8",
        "۹": "9",
        "٫": ".",
        "٬": "",
    }
)


def _as_marks_decimal(value: Decimal | int | float) -> Decimal:
    return Decimal(str(value)).quantize(_MARKS_QUANT, rounding=ROUND_HALF_UP)


def validate_answer(
    question_type: str,
    answer: AnswerValue,
    *,
    option_keys: set[str] | None = None,
) -> None:
    invalid = False
    if question_type == "multiple_choice":
        invalid = not isinstance(answer, str) or answer not in (option_keys or set())
    elif question_type == "multi_select":
        allowed = option_keys or set()
        invalid = (
            not isinstance(answer, list)
            or not answer
            or any(not isinstance(item, str) or item not in allowed for item in answer)
            or len(set(answer)) != len(answer)
        )
    elif question_type == "true_false":
        invalid = not isinstance(answer, bool)
    elif question_type == "numerical":
        invalid = isinstance(answer, bool) or not isinstance(answer, (int, float))
        invalid = invalid or (isinstance(answer, (int, float)) and not math.isfinite(float(answer)))
    elif question_type in {"short_answer", "essay"}:
        invalid = not isinstance(answer, str) or not answer.strip()
    else:
        invalid = True
    if invalid:
        raise InvalidRequestError(
            code="invalid_question_answer",
            detail=f"The submitted answer is invalid for question type '{question_type}'.",
        )


def grade_answer(
    question_type: str,
    answer: AnswerValue,
    correct_answer: object,
    *,
    numeric_tolerance: Decimal | float | None = None,
    partial_credit_keywords: list[str] | None = None,
) -> bool:
    if question_type == "short_answer":
        return _normalize_short(cast(str, answer)) == _normalize_short(cast(str, correct_answer))
    if question_type == "essay":
        normalized_answer = _normalize_short(cast(str, answer))
        if normalized_answer == _normalize_short(cast(str, correct_answer)):
            return True
        if partial_credit_keywords:
            matched = _count_matched_keywords(normalized_answer, partial_credit_keywords)
            return matched == len(partial_credit_keywords)
        return False
    if question_type == "multi_select":
        if not isinstance(answer, list) or not isinstance(correct_answer, list):
            return False
        return set(answer) == set(correct_answer)
    if question_type == "numerical":
        try:
            submitted = Decimal(str(answer))
            expected = Decimal(str(correct_answer))
            if numeric_tolerance is not None:
                tolerance = Decimal(str(numeric_tolerance))
                return abs(submitted - expected) <= tolerance
            return submitted == expected
        except InvalidOperation:
            return False
    return answer == correct_answer


def practice_awarded_marks(
    question_type: str,
    answer: AnswerValue,
    correct_answer: object,
    marks: Decimal | int | float,
    partial_credit_keywords: list[str],
    *,
    numeric_tolerance: Decimal | float | None = None,
) -> Decimal:
    full_marks = _as_marks_decimal(marks)
    if grade_answer(
        question_type,
        answer,
        correct_answer,
        numeric_tolerance=numeric_tolerance,
        partial_credit_keywords=partial_credit_keywords if question_type == "essay" else None,
    ):
        return full_marks

    if question_type == "multi_select":
        if not isinstance(answer, list) or not isinstance(correct_answer, list) or not correct_answer:
            return _ZERO
        submitted_set = set(answer)
        expected_set = set(correct_answer)
        if not submitted_set or not submitted_set.issubset(expected_set):
            return _ZERO
        proportional = (
            full_marks * Decimal(len(submitted_set)) / Decimal(len(expected_set))
        ).quantize(_MARKS_QUANT, rounding=ROUND_HALF_UP)
        if proportional >= full_marks:
            return max(_ZERO, full_marks - _MARKS_QUANT)
        return max(_ZERO, proportional)

    if question_type == "essay" and partial_credit_keywords:
        normalized = _normalize_short(cast(str, answer))
        matched = _count_matched_keywords(normalized, partial_credit_keywords)
        if not matched:
            return _ZERO
        proportional = (
            full_marks * Decimal(matched) / Decimal(len(partial_credit_keywords))
        ).quantize(_MARKS_QUANT, rounding=ROUND_HALF_UP)
        return min(full_marks, max(_ZERO, proportional))

    if question_type != "short_answer" or full_marks < Decimal("2") or not partial_credit_keywords:
        return _ZERO
    normalized = _normalize_short(cast(str, answer))
    matched = _count_matched_keywords(normalized, partial_credit_keywords)
    if not matched:
        return _ZERO
    if full_marks == full_marks.to_integral_value():
        int_marks = int(full_marks)
        return Decimal(
            max(1, min(int_marks - 1, int_marks * matched // len(partial_credit_keywords)))
        ).quantize(_MARKS_QUANT, rounding=ROUND_HALF_UP)
    proportional = (
        full_marks * Decimal(matched) / Decimal(len(partial_credit_keywords))
    ).quantize(_MARKS_QUANT, rounding=ROUND_HALF_UP)
    return min(full_marks - _MARKS_QUANT, max(_MARKS_QUANT, proportional))


@dataclass(frozen=True, slots=True)
class QuizScoreItem:
    marks: Decimal | int | float
    is_correct: bool | None
    awarded_marks: Decimal | int | float | None = None


@dataclass(frozen=True, slots=True)
class QuizScore:
    awarded_marks: Decimal
    max_marks: Decimal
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

    normalized_marks = [_as_marks_decimal(item.marks) for item in items]
    if any(value <= _ZERO for value in normalized_marks):
        raise ValueError("Question marks must be positive.")

    max_marks = sum(normalized_marks, _ZERO).quantize(_MARKS_QUANT, rounding=ROUND_HALF_UP)
    correct = sum(item.is_correct is True for item in items)
    wrong = sum(item.is_correct is False for item in items)
    unanswered = sum(item.is_correct is None for item in items)

    awarded = _ZERO
    for item, item_marks in zip(items, normalized_marks, strict=True):
        if item.awarded_marks is not None:
            earned = min(item_marks, max(_ZERO, _as_marks_decimal(item.awarded_marks)))
            awarded += earned
        elif item.is_correct is True:
            awarded += item_marks
    awarded = awarded.quantize(_MARKS_QUANT, rounding=ROUND_HALF_UP)

    raw_percentage = (awarded * Decimal("100")) / max_marks
    percentage = raw_percentage.quantize(_MARKS_QUANT, rounding=ROUND_HALF_UP)
    passed = awarded * Decimal("100") >= Decimal(passing_score_percentage) * max_marks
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


def _count_matched_keywords(normalized_answer: str, keywords: list[str]) -> int:
    matched = 0
    for keyword in keywords:
        normalized_keyword = _normalize_short(keyword)
        if not normalized_keyword:
            continue
        if (
            re.search(
                r"(?<!\w)" + re.escape(normalized_keyword) + r"(?!\w)",
                normalized_answer,
            )
            is not None
        ):
            matched += 1
    return matched


def _normalize_short(value: str) -> str:
    stripped = _ARABIC_DIACRITICS_RE.sub("", value)
    normalized = stripped.translate(_ARABIC_TRANSLATION_TABLE)
    return " ".join(normalized.casefold().split())
