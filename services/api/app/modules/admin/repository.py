from __future__ import annotations

from datetime import datetime
from typing import Any
from uuid import UUID

from sqlalchemy import select, text
from sqlalchemy.ext.asyncio import AsyncSession

from app.modules.admin.models import AdminAuditEvent

_ACTIVE_USERS_CTE = """
active AS (
  SELECT user_id FROM auth_sessions WHERE created_at >= :since OR rotated_at >= :since
  UNION
  SELECT user_id FROM recent_content_views WHERE last_viewed_at >= :since
  UNION
  SELECT user_id FROM reading_progress WHERE updated_at >= :since
  UNION
  SELECT user_id FROM quiz_attempts WHERE started_at >= :since
  UNION
  SELECT user_id FROM practice_question_attempts WHERE submitted_at >= :since
  UNION
  SELECT user_id FROM study_sessions WHERE started_at >= :since
  UNION
  SELECT c.user_id FROM ai_messages m
    JOIN ai_conversations c ON c.id = m.conversation_id
    WHERE m.role = 'assistant' AND m.created_at >= :since
)
"""

_FILTERED_STUDENTS_CTE = """
filtered_students AS (
  SELECT u.id, u.status, u.stage, u.education_track
  FROM users u
  JOIN user_roles ur ON ur.user_id = u.id
  WHERE ur.role_id = '00000000-0000-0000-0000-000000000001'
    AND (CAST(:stage AS text) IS NULL OR u.stage = CAST(:stage AS text))
    AND (CAST(:grade_level_id AS uuid) IS NULL OR u.grade_level_id = CAST(:grade_level_id AS uuid))
    AND (CAST(:education_track AS text) IS NULL OR u.education_track = CAST(:education_track AS text))
    AND (CAST(:stream AS text) IS NULL OR u.stream = CAST(:stream AS text))
)
"""

_FILTERED_SUBJECTS_CTE = """
filtered_subjects AS (
  SELECT s.id
  FROM subjects s
  WHERE (
    CAST(:stage AS text) IS NULL
    AND CAST(:grade_level_id AS uuid) IS NULL
    AND CAST(:education_track AS text) IS NULL
    AND CAST(:stream AS text) IS NULL
    AND CAST(:term AS text) IS NULL
  ) OR EXISTS (
    SELECT 1
    FROM grade_subjects gs
    JOIN grade_levels gl ON gl.id = gs.grade_level_id
    WHERE gs.subject_id = s.id
      AND (CAST(:stage AS text) IS NULL OR gl.stage = CAST(:stage AS text))
      AND (CAST(:grade_level_id AS uuid) IS NULL OR gs.grade_level_id = CAST(:grade_level_id AS uuid))
      AND (CAST(:education_track AS text) IS NULL OR gs.education_track = CAST(:education_track AS text))
      AND (CAST(:stream AS text) IS NULL OR gs.stream = CAST(:stream AS text))
      AND (CAST(:term AS text) IS NULL OR gs.term = CAST(:term AS text))
  )
)
"""

_FILTERED_QUIZZES_CTE = """
filtered_quizzes AS (
  SELECT q.id, q.assessment_kind
  FROM quizzes q
  WHERE q.subject_id IN (SELECT id FROM filtered_subjects)
    AND (CAST(:term AS text) IS NULL OR q.term IS NULL OR q.term = CAST(:term AS text))
    AND (CAST(:grade_level_id AS uuid) IS NULL OR q.grade_level_id IS NULL OR q.grade_level_id = CAST(:grade_level_id AS uuid))
    AND (CAST(:education_track AS text) IS NULL OR q.education_track IS NULL OR q.education_track = CAST(:education_track AS text))
    AND (CAST(:stream AS text) IS NULL OR q.stream IS NULL OR q.stream = CAST(:stream AS text))
)
"""


class AdminDashboardRepository:
    def __init__(self, session: AsyncSession) -> None:
        self._session = session

    async def inventory(
        self,
        *,
        active_since: datetime,
        stage: str | None = None,
        grade_level_id: UUID | None = None,
        education_track: str | None = None,
        stream: str | None = None,
        term: str | None = None,
    ) -> dict[str, Any]:
        params = {
            "since": active_since,
            "stage": stage,
            "grade_level_id": grade_level_id,
            "education_track": education_track,
            "stream": stream,
            "term": term,
        }
        has_student_filter = any(
            v is not None for v in (stage, grade_level_id, education_track, stream)
        )
        has_content_filter = has_student_filter or term is not None
        row = (
            (
                await self._session.execute(
                    text(
                        f"""
WITH {_ACTIVE_USERS_CTE},
{_FILTERED_STUDENTS_CTE},
{_FILTERED_SUBJECTS_CTE},
{_FILTERED_QUIZZES_CTE}
SELECT
  (SELECT count(*) FROM filtered_students) AS total_students,
  (SELECT count(*) FROM active a JOIN filtered_students fs ON fs.id = a.user_id
   WHERE fs.status = 'active') AS active_students,
  (SELECT count(*) FROM filtered_subjects) AS subjects,
  (SELECT count(*) FROM content_items c
   WHERE c.kind = 'book'
     AND (NOT :has_content_filter OR (
       c.subject_id IN (SELECT id FROM filtered_subjects)
       AND (CAST(:term AS text) IS NULL OR c.term IS NULL OR c.term = CAST(:term AS text))
     ))) AS books,
  (SELECT count(*) FROM content_items c
   WHERE c.kind = 'summary'
     AND (NOT :has_content_filter OR (
       c.subject_id IN (SELECT id FROM filtered_subjects)
       AND (CAST(:term AS text) IS NULL OR c.term IS NULL OR c.term = CAST(:term AS text))
     ))) AS summaries,
  (SELECT count(*) FROM questions q
   WHERE NOT :has_content_filter OR q.subject_id IN (SELECT id FROM filtered_subjects)) AS questions,
  (SELECT count(*) FROM filtered_quizzes) AS quizzes,
  (SELECT count(*) FROM quiz_attempts qa
   WHERE qa.status = 'submitted'
     AND (NOT :has_student_filter OR qa.user_id IN (SELECT id FROM filtered_students))
     AND (NOT :has_content_filter OR qa.quiz_id IN (SELECT id FROM filtered_quizzes))) AS completed_quizzes,
  (SELECT coalesce(sum(extract(epoch FROM ended_at - started_at)), 0)::bigint
   FROM study_sessions ss
   WHERE ss.ended_at IS NOT NULL
     AND (NOT :has_student_filter OR ss.user_id IN (SELECT id FROM filtered_students))) AS study_duration_seconds,
  (SELECT count(DISTINCT d.content_id) FROM document_ingestions d
   JOIN content_items c ON c.id = d.content_id
   WHERE d.status = 'completed' AND c.status = 'published'
     AND (NOT :has_content_filter OR c.subject_id IN (SELECT id FROM filtered_subjects))) AS indexed_ai_sources
"""
                    ),
                    {
                        **params,
                        "has_student_filter": has_student_filter,
                        "has_content_filter": has_content_filter,
                    },
                )
            )
            .mappings()
            .one()
        )
        return dict(row)

    async def daily_activity(
        self,
        *,
        since: datetime,
        through: datetime,
        stage: str | None = None,
        grade_level_id: UUID | None = None,
        education_track: str | None = None,
        stream: str | None = None,
        term: str | None = None,
    ) -> list[dict[str, Any]]:
        has_student_filter = any(
            v is not None for v in (stage, grade_level_id, education_track, stream)
        )
        has_content_filter = has_student_filter or term is not None
        rows = (
            (
                await self._session.execute(
                    text(
                        f"""
WITH {_FILTERED_STUDENTS_CTE},
{_FILTERED_SUBJECTS_CTE},
{_FILTERED_QUIZZES_CTE},
days AS (
  SELECT generate_series(CAST(:since AS date), CAST(:through AS date) - 1,
    interval '1 day')::date AS day
), reading AS (
  SELECT (last_viewed_at AT TIME ZONE 'UTC')::date AS day, count(*) AS n
  FROM recent_content_views r
  WHERE r.last_viewed_at >= :since AND r.last_viewed_at < :through
    AND (NOT :has_student_filter OR r.user_id IN (SELECT id FROM filtered_students))
  GROUP BY 1
), quizzes AS (
  SELECT (submitted_at AT TIME ZONE 'UTC')::date AS day, count(*) AS n
  FROM quiz_attempts qa
  WHERE qa.status = 'submitted'
    AND qa.submitted_at >= :since AND qa.submitted_at < :through
    AND (NOT :has_student_filter OR qa.user_id IN (SELECT id FROM filtered_students))
    AND (NOT :has_content_filter OR qa.quiz_id IN (SELECT id FROM filtered_quizzes))
  GROUP BY 1
), ai AS (
  SELECT (m.created_at AT TIME ZONE 'UTC')::date AS day, count(*) AS n
  FROM ai_messages m
  JOIN ai_conversations c ON c.id = m.conversation_id
  WHERE m.role = 'assistant'
    AND m.created_at >= :since AND m.created_at < :through
    AND (NOT :has_student_filter OR c.user_id IN (SELECT id FROM filtered_students))
  GROUP BY 1
), study AS (
  SELECT (ended_at AT TIME ZONE 'UTC')::date AS day,
    sum(extract(epoch FROM ended_at - started_at))::bigint AS seconds
  FROM study_sessions ss
  WHERE ss.ended_at >= :since AND ss.ended_at < :through
    AND (NOT :has_student_filter OR ss.user_id IN (SELECT id FROM filtered_students))
  GROUP BY 1
)
SELECT d.day, coalesce(r.n, 0) AS reading_updates,
  coalesce(q.n, 0) AS quiz_submissions, coalesce(a.n, 0) AS ai_responses,
  coalesce(s.seconds, 0) AS study_duration_seconds
FROM days d LEFT JOIN reading r USING (day)
  LEFT JOIN quizzes q USING (day) LEFT JOIN ai a USING (day)
  LEFT JOIN study s USING (day)
ORDER BY d.day
"""
                    ),
                    {
                        "since": since,
                        "through": through,
                        "stage": stage,
                        "grade_level_id": grade_level_id,
                        "education_track": education_track,
                        "stream": stream,
                        "term": term,
                        "has_student_filter": has_student_filter,
                        "has_content_filter": has_content_filter,
                    },
                )
            )
            .mappings()
            .all()
        )
        return [dict(row) for row in rows]

    async def exam_performance_summary(
        self,
        *,
        stage: str | None = None,
        grade_level_id: UUID | None = None,
        education_track: str | None = None,
        stream: str | None = None,
        term: str | None = None,
    ) -> dict[str, float | None]:
        has_student_filter = any(
            v is not None for v in (stage, grade_level_id, education_track, stream)
        )
        has_content_filter = has_student_filter or term is not None
        row = (
            (
                await self._session.execute(
                    text(
                        f"""
WITH {_FILTERED_STUDENTS_CTE},
{_FILTERED_SUBJECTS_CTE},
{_FILTERED_QUIZZES_CTE}
SELECT
  round(avg(qa.percentage)::numeric, 2)::float AS average_exam_percentage,
  CASE
    WHEN count(*) = 0 THEN NULL
    ELSE round((100.0 * count(*) FILTER (WHERE qa.passed IS TRUE) / count(*))::numeric, 2)::float
  END AS exam_pass_rate
FROM quiz_attempts qa
WHERE qa.status = 'submitted'
  AND (NOT :has_student_filter OR qa.user_id IN (SELECT id FROM filtered_students))
  AND (NOT :has_content_filter OR qa.quiz_id IN (SELECT id FROM filtered_quizzes))
"""
                    ),
                    {
                        "stage": stage,
                        "grade_level_id": grade_level_id,
                        "education_track": education_track,
                        "stream": stream,
                        "term": term,
                        "has_student_filter": has_student_filter,
                        "has_content_filter": has_content_filter,
                    },
                )
            )
            .mappings()
            .one()
        )
        return {
            "average_exam_percentage": row["average_exam_percentage"],
            "exam_pass_rate": row["exam_pass_rate"],
        }

    async def stage_breakdown(
        self,
        *,
        active_since: datetime,
        stage: str | None = None,
        grade_level_id: UUID | None = None,
        education_track: str | None = None,
        stream: str | None = None,
        term: str | None = None,
    ) -> list[dict[str, Any]]:
        has_content_filter = any(
            v is not None for v in (stage, grade_level_id, education_track, stream, term)
        )
        rows = (
            (
                await self._session.execute(
                    text(
                        f"""
WITH {_ACTIVE_USERS_CTE},
{_FILTERED_STUDENTS_CTE},
{_FILTERED_SUBJECTS_CTE},
{_FILTERED_QUIZZES_CTE},
student_stats AS (
  SELECT
    coalesce(fs.stage, 'unassigned') AS stage,
    count(*) AS total_students,
    count(*) FILTER (
      WHERE fs.status = 'active' AND fs.id IN (SELECT user_id FROM active)
    ) AS active_students
  FROM filtered_students fs
  GROUP BY 1
),
attempt_stats AS (
  SELECT
    coalesce(fs.stage, 'unassigned') AS stage,
    count(qa.id) AS completed_quizzes,
    round(avg(qa.percentage)::numeric, 2)::float AS average_exam_percentage,
    CASE
      WHEN count(qa.id) = 0 THEN NULL
      ELSE round((100.0 * count(qa.id) FILTER (WHERE qa.passed IS TRUE) / count(qa.id))::numeric, 2)::float
    END AS exam_pass_rate
  FROM quiz_attempts qa
  JOIN filtered_students fs ON fs.id = qa.user_id
  WHERE qa.status = 'submitted'
    AND (NOT :has_content_filter OR qa.quiz_id IN (SELECT id FROM filtered_quizzes))
  GROUP BY 1
)
SELECT
  s.stage,
  s.total_students,
  s.active_students,
  coalesce(a.completed_quizzes, 0) AS completed_quizzes,
  a.average_exam_percentage,
  a.exam_pass_rate
FROM student_stats s
LEFT JOIN attempt_stats a USING (stage)
ORDER BY CASE s.stage
  WHEN 'primary' THEN 1
  WHEN 'preparatory' THEN 2
  WHEN 'secondary' THEN 3
  ELSE 4
END
"""
                    ),
                    {
                        "since": active_since,
                        "stage": stage,
                        "grade_level_id": grade_level_id,
                        "education_track": education_track,
                        "stream": stream,
                        "term": term,
                        "has_content_filter": has_content_filter,
                    },
                )
            )
            .mappings()
            .all()
        )
        return [dict(row) for row in rows]

    async def track_breakdown(
        self,
        *,
        active_since: datetime,
        stage: str | None = None,
        grade_level_id: UUID | None = None,
        education_track: str | None = None,
        stream: str | None = None,
    ) -> list[dict[str, Any]]:
        rows = (
            (
                await self._session.execute(
                    text(
                        f"""
WITH {_ACTIVE_USERS_CTE},
{_FILTERED_STUDENTS_CTE}
SELECT
  coalesce(fs.education_track, 'unassigned') AS education_track,
  count(*) AS total_students,
  count(*) FILTER (
    WHERE fs.status = 'active' AND fs.id IN (SELECT user_id FROM active)
  ) AS active_students
FROM filtered_students fs
GROUP BY 1
ORDER BY CASE coalesce(fs.education_track, 'unassigned')
  WHEN 'general' THEN 1
  WHEN 'languages' THEN 2
  WHEN 'azhar' THEN 3
  WHEN 'technical' THEN 4
  ELSE 5
END
"""
                    ),
                    {
                        "since": active_since,
                        "stage": stage,
                        "grade_level_id": grade_level_id,
                        "education_track": education_track,
                        "stream": stream,
                    },
                )
            )
            .mappings()
            .all()
        )
        return [dict(row) for row in rows]

    async def assessment_kind_breakdown(
        self,
        *,
        stage: str | None = None,
        grade_level_id: UUID | None = None,
        education_track: str | None = None,
        stream: str | None = None,
        term: str | None = None,
    ) -> list[dict[str, Any]]:
        has_student_filter = any(
            v is not None for v in (stage, grade_level_id, education_track, stream)
        )
        rows = (
            (
                await self._session.execute(
                    text(
                        f"""
WITH {_FILTERED_STUDENTS_CTE},
{_FILTERED_SUBJECTS_CTE},
{_FILTERED_QUIZZES_CTE},
quiz_counts AS (
  SELECT fq.assessment_kind, count(*) AS quizzes
  FROM filtered_quizzes fq
  GROUP BY 1
),
attempt_counts AS (
  SELECT
    fq.assessment_kind,
    count(qa.id) AS completed_attempts,
    round(avg(qa.percentage)::numeric, 2)::float AS average_percentage,
    CASE
      WHEN count(qa.id) = 0 THEN NULL
      ELSE round((100.0 * count(qa.id) FILTER (WHERE qa.passed IS TRUE) / count(qa.id))::numeric, 2)::float
    END AS pass_rate
  FROM filtered_quizzes fq
  JOIN quiz_attempts qa ON qa.quiz_id = fq.id
  WHERE qa.status = 'submitted'
    AND (NOT :has_student_filter OR qa.user_id IN (SELECT id FROM filtered_students))
  GROUP BY 1
)
SELECT
  qc.assessment_kind,
  qc.quizzes,
  coalesce(ac.completed_attempts, 0) AS completed_attempts,
  ac.average_percentage,
  ac.pass_rate
FROM quiz_counts qc
LEFT JOIN attempt_counts ac USING (assessment_kind)
ORDER BY CASE qc.assessment_kind
  WHEN 'lesson_quiz' THEN 1
  WHEN 'unit_exam' THEN 2
  WHEN 'monthly_exam' THEN 3
  WHEN 'midterm_exam' THEN 4
  WHEN 'final_exam' THEN 5
  WHEN 'comprehensive_mock' THEN 6
  ELSE 7
END
"""
                    ),
                    {
                        "stage": stage,
                        "grade_level_id": grade_level_id,
                        "education_track": education_track,
                        "stream": stream,
                        "term": term,
                        "has_student_filter": has_student_filter,
                    },
                )
            )
            .mappings()
            .all()
        )
        return [dict(row) for row in rows]

    async def recent_activity(self, *, limit: int = 20) -> list[AdminAuditEvent]:
        return list(
            (
                await self._session.scalars(
                    select(AdminAuditEvent)
                    .order_by(AdminAuditEvent.occurred_at.desc(), AdminAuditEvent.id.desc())
                    .limit(limit)
                )
            ).all()
        )
