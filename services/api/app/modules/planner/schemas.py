from __future__ import annotations

from datetime import date, datetime
from typing import Literal
from uuid import UUID

from pydantic import BaseModel, ConfigDict, Field, field_validator, model_validator

Priority = Literal["low", "normal", "high"]
TaskStatus = Literal["pending", "completed"]
TaskBucket = Literal["range", "overdue", "completed"]


class TaskInput(BaseModel):
    model_config = ConfigDict(extra="forbid")

    title: str = Field(min_length=1, max_length=160)
    notes: str | None = Field(default=None, max_length=2000)
    subject_id: UUID | None = None
    chapter_id: UUID | None = None
    priority: Priority = "normal"
    estimated_minutes: int = Field(ge=5, le=480)
    due_date: date

    @field_validator("title")
    @classmethod
    def clean_title(cls, value: str) -> str:
        cleaned = " ".join(value.split())
        if not cleaned:
            raise ValueError("Title is required")
        return cleaned

    @model_validator(mode="after")
    def chapter_requires_subject(self) -> TaskInput:
        if self.chapter_id is not None and self.subject_id is None:
            raise ValueError("A chapter requires a subject")
        return self


class TaskView(BaseModel):
    id: UUID
    title: str
    notes: str | None
    subject_id: UUID | None
    chapter_id: UUID | None
    priority: Priority
    estimated_minutes: int
    due_date: date
    status: TaskStatus
    completed_at: datetime | None
    created_at: datetime
    updated_at: datetime


class TaskPage(BaseModel):
    items: list[TaskView]
    total: int
    limit: int
    offset: int


class CompletionInput(BaseModel):
    model_config = ConfigDict(extra="forbid")
    completed: bool


class StartSessionInput(BaseModel):
    model_config = ConfigDict(extra="forbid")
    task_id: UUID


class StudySessionView(BaseModel):
    id: UUID
    task_id: UUID | None
    started_at: datetime
    ended_at: datetime | None
    duration_seconds: int


class PlannerDashboard(BaseModel):
    today: date
    today_count: int
    overdue_count: int
    completed_count: int
    weekly_completed_count: int
    weekly_total_count: int
    weekly_progress_percent: int
    weekly_study_seconds: int
    active_session: StudySessionView | None
