from __future__ import annotations

from datetime import date, datetime
from uuid import UUID

from pydantic import BaseModel, ConfigDict, Field


class AdminInventory(BaseModel):
    model_config = ConfigDict(extra="forbid")

    total_students: int = Field(ge=0)
    active_students: int = Field(ge=0)
    subjects: int = Field(ge=0)
    books: int = Field(ge=0)
    summaries: int = Field(ge=0)
    questions: int = Field(ge=0)
    quizzes: int = Field(ge=0)
    completed_quizzes: int = Field(ge=0)
    study_duration_seconds: int = Field(ge=0)
    indexed_ai_sources: int = Field(ge=0)


class AdminDailyActivity(BaseModel):
    model_config = ConfigDict(extra="forbid")

    day: date
    reading_updates: int = Field(ge=0)
    quiz_submissions: int = Field(ge=0)
    ai_responses: int = Field(ge=0)
    study_duration_seconds: int = Field(ge=0)


class AdminRecentActivity(BaseModel):
    model_config = ConfigDict(extra="forbid", from_attributes=True)

    id: UUID
    actor_id: UUID
    action: str
    route: str
    target_id: UUID | None
    occurred_at: datetime


class AdminStageBreakdown(BaseModel):
    model_config = ConfigDict(extra="forbid")

    stage: str
    total_students: int = Field(ge=0)
    active_students: int = Field(ge=0)
    completed_quizzes: int = Field(ge=0)
    average_exam_percentage: float | None = None
    exam_pass_rate: float | None = None


class AdminTrackBreakdown(BaseModel):
    model_config = ConfigDict(extra="forbid")

    education_track: str
    total_students: int = Field(ge=0)
    active_students: int = Field(ge=0)


class AdminAssessmentKindBreakdown(BaseModel):
    model_config = ConfigDict(extra="forbid")

    assessment_kind: str
    quizzes: int = Field(ge=0)
    completed_attempts: int = Field(ge=0)
    average_percentage: float | None = None
    pass_rate: float | None = None


class AdminDashboardFilters(BaseModel):
    model_config = ConfigDict(extra="forbid")

    stage: str | None = None
    grade_level_id: UUID | None = None
    education_track: str | None = None
    stream: str | None = None
    term: str | None = None


class AdminDashboard(BaseModel):
    model_config = ConfigDict(extra="forbid")

    generated_at: datetime
    active_window_start: datetime
    inventory: AdminInventory
    daily_activity: list[AdminDailyActivity]
    recent_activity: list[AdminRecentActivity]
    exam_pass_rate: float | None = None
    average_exam_percentage: float | None = None
    stage_breakdown: list[AdminStageBreakdown] = Field(default_factory=list)
    track_breakdown: list[AdminTrackBreakdown] = Field(default_factory=list)
    assessment_kind_breakdown: list[AdminAssessmentKindBreakdown] = Field(default_factory=list)
    applied_filters: AdminDashboardFilters = Field(default_factory=AdminDashboardFilters)
