from __future__ import annotations

from datetime import datetime
from typing import Any

from sqlalchemy import select, text
from sqlalchemy.ext.asyncio import AsyncSession

from app.modules.admin.models import AdminAuditEvent


class AdminDashboardRepository:
    def __init__(self, session: AsyncSession) -> None:
        self._session = session

    async def inventory(self, *, active_since: datetime) -> dict[str, Any]:
        row = (
            (
                await self._session.execute(
                    text(
                        """
WITH active AS (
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
SELECT
  (SELECT count(*) FROM users u JOIN user_roles ur ON ur.user_id = u.id
   WHERE ur.role_id = '00000000-0000-0000-0000-000000000001') AS total_students,
  (SELECT count(*) FROM active a JOIN users u ON u.id = a.user_id
   JOIN user_roles ur ON ur.user_id = u.id
   WHERE ur.role_id = '00000000-0000-0000-0000-000000000001'
     AND u.status = 'active') AS active_students,
  (SELECT count(*) FROM subjects) AS subjects,
  (SELECT count(*) FROM content_items WHERE kind = 'book') AS books,
  (SELECT count(*) FROM content_items WHERE kind = 'summary') AS summaries,
  (SELECT count(*) FROM questions) AS questions,
  (SELECT count(*) FROM quizzes) AS quizzes,
  (SELECT count(*) FROM quiz_attempts WHERE status = 'submitted') AS completed_quizzes,
  (SELECT coalesce(sum(extract(epoch FROM ended_at - started_at)), 0)::bigint
   FROM study_sessions WHERE ended_at IS NOT NULL) AS study_duration_seconds,
  (SELECT count(DISTINCT d.content_id) FROM document_ingestions d
   JOIN content_items c ON c.id = d.content_id
   WHERE d.status = 'completed' AND c.status = 'published') AS indexed_ai_sources
"""
                    ),
                    {"since": active_since},
                )
            )
            .mappings()
            .one()
        )
        return dict(row)

    async def daily_activity(self, *, since: datetime, through: datetime) -> list[dict[str, Any]]:
        rows = (
            (
                await self._session.execute(
                    text(
                        """
WITH days AS (
  SELECT generate_series(CAST(:since AS date), CAST(:through AS date) - 1,
    interval '1 day')::date AS day
), reading AS (
  SELECT (last_viewed_at AT TIME ZONE 'UTC')::date AS day, count(*) AS n
  FROM recent_content_views WHERE last_viewed_at >= :since AND last_viewed_at < :through
  GROUP BY 1
), quizzes AS (
  SELECT (submitted_at AT TIME ZONE 'UTC')::date AS day, count(*) AS n
  FROM quiz_attempts WHERE status = 'submitted'
    AND submitted_at >= :since AND submitted_at < :through GROUP BY 1
), ai AS (
  SELECT (created_at AT TIME ZONE 'UTC')::date AS day, count(*) AS n
  FROM ai_messages WHERE role = 'assistant'
    AND created_at >= :since AND created_at < :through GROUP BY 1
), study AS (
  SELECT (ended_at AT TIME ZONE 'UTC')::date AS day,
    sum(extract(epoch FROM ended_at - started_at))::bigint AS seconds
  FROM study_sessions WHERE ended_at >= :since AND ended_at < :through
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
                    {"since": since, "through": through},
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
