from __future__ import annotations

from dataclasses import dataclass
from datetime import date
from typing import Protocol
from uuid import UUID


@dataclass(frozen=True)
class StudyPlanContext:
    user_id: UUID
    week_start: date
    available_minutes: int


@dataclass(frozen=True)
class SuggestedStudyTask:
    title: str
    due_date: date
    estimated_minutes: int
    subject_id: UUID | None


class StudyPlanSuggester(Protocol):
    async def suggest(self, context: StudyPlanContext) -> list[SuggestedStudyTask]: ...


class UnavailableStudyPlanSuggester:
    async def suggest(self, context: StudyPlanContext) -> list[SuggestedStudyTask]:
        raise RuntimeError("Study plan suggestions are not configured")
