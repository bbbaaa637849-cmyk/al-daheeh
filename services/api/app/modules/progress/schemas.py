from datetime import date, datetime
from uuid import UUID

from pydantic import BaseModel, ConfigDict, Field


class LessonCompletionView(BaseModel):
    content_id: UUID
    completed: bool
    completed_at: datetime | None


class ProgressOverview(BaseModel):
    books_opened: int
    reading_documents: int
    reading_average_percent: float | None
    completed_lessons: int
    quiz_attempts: int
    quiz_average_percent: float | None
    questions_solved: int
    correct_answers: int
    wrong_answers: int
    study_sessions: int
    study_duration_seconds: int
    ai_usage_count: int


class SubjectProgress(BaseModel):
    subject_id: UUID
    subject_name: str
    completed_lessons: int
    available_lessons: int
    books_opened: int
    reading_documents: int
    reading_average_percent: float | None
    quiz_attempts: int
    quiz_average_percent: float | None
    questions_solved: int
    correct_answers: int
    wrong_answers: int
    study_duration_seconds: int


class StudyDay(BaseModel):
    day: date
    study_duration_seconds: int
    sessions: int


class QuizPerformanceItem(BaseModel):
    attempt_id: UUID
    quiz_id: UUID
    title: str
    percentage: float
    passed: bool
    submitted_at: datetime
    time_spent_seconds: int


class WeakTopic(BaseModel):
    subject_id: UUID
    chapter_id: UUID | None
    subject_name: str
    chapter_name: str | None
    questions_solved: int
    correct_answers: int
    wrong_answers: int
    accuracy_percent: float


class ProgressDashboard(BaseModel):
    model_config = ConfigDict(from_attributes=True)

    overview: ProgressOverview
    subjects: list[SubjectProgress]
    subjects_total: int
    subjects_next_offset: int | None
    week_start: date
    weekly_study: list[StudyDay]
    recent_quizzes: list[QuizPerformanceItem]
    weak_topics: list[WeakTopic] = Field(default_factory=list)
