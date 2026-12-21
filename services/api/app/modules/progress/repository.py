from __future__ import annotations

from datetime import UTC, datetime
from typing import Any
from uuid import UUID, uuid4

from sqlalchemy import delete, select, text
from sqlalchemy.dialects.postgresql import insert
from sqlalchemy.ext.asyncio import AsyncSession

from app.modules.progress.models import LessonCompletion

_ANSWERS = """
WITH answers AS (
    SELECT q.subject_id, q.chapter_id, p.is_correct
    FROM practice_question_attempts p
    JOIN questions q ON q.id = p.question_id
    WHERE p.user_id = :user_id
    UNION ALL
    SELECT q.subject_id, q.chapter_id, a.is_correct
    FROM quiz_attempts qa
    JOIN quiz_attempt_questions aq ON aq.attempt_id = qa.id
    JOIN quiz_attempt_answers a ON a.attempt_question_id = aq.id
    JOIN questions q ON q.id = aq.question_id
    WHERE qa.user_id = :user_id AND qa.status = 'submitted' AND a.is_correct IS NOT NULL
)
"""


class ProgressRepository:
    """Read-only cross-domain projection; every source query is scoped to one user."""

    def __init__(self, session: AsyncSession) -> None:
        self._session = session

    async def get_lesson_completion(
        self, *, user_id: UUID, content_id: UUID
    ) -> LessonCompletion | None:
        return (
            await self._session.scalars(
                select(LessonCompletion).where(
                    LessonCompletion.user_id == user_id,
                    LessonCompletion.content_id == content_id,
                )
            )
        ).first()

    async def mark_lesson_complete(self, *, user_id: UUID, content_id: UUID) -> None:
        await self._session.execute(
            insert(LessonCompletion)
            .values(id=uuid4(), user_id=user_id, content_id=content_id)
            .on_conflict_do_nothing(constraint="uq_lesson_completions_user_content")
        )

    async def remove_lesson_completion(self, *, user_id: UUID, content_id: UUID) -> None:
        await self._session.execute(
            delete(LessonCompletion).where(
                LessonCompletion.user_id == user_id,
                LessonCompletion.content_id == content_id,
            )
        )

    async def overview(self, user_id: UUID) -> dict[str, Any]:
        statement = text(
            _ANSWERS
            + """
SELECT
  (SELECT count(*) FROM recent_content_views v JOIN content_items c ON c.id = v.content_id
   WHERE v.user_id = :user_id AND c.kind = 'book') AS books_opened,
  (SELECT count(*) FROM reading_progress WHERE user_id = :user_id) AS reading_documents,
  (SELECT round(avg(100.0 * least(r.furthest_page, f.page_count) / f.page_count), 2)
   FROM reading_progress r JOIN content_files cf ON cf.id = r.content_file_id
   JOIN stored_files f ON f.id = cf.file_id WHERE r.user_id = :user_id) AS reading_average_percent,
  (SELECT count(*) FROM lesson_completions WHERE user_id = :user_id) AS completed_lessons,
  (SELECT count(*) FROM quiz_attempts
   WHERE user_id = :user_id AND status = 'submitted') AS quiz_attempts,
  (SELECT round(avg(percentage), 2) FROM quiz_attempts
   WHERE user_id = :user_id AND status = 'submitted') AS quiz_average_percent,
  (SELECT count(*) FROM answers) AS questions_solved,
  (SELECT count(*) FROM answers WHERE is_correct) AS correct_answers,
  (SELECT count(*) FROM answers WHERE NOT is_correct) AS wrong_answers,
  (SELECT count(*) FROM study_sessions
   WHERE user_id = :user_id AND ended_at IS NOT NULL) AS study_sessions,
  (SELECT coalesce(sum(extract(epoch FROM ended_at - started_at)), 0)::bigint
   FROM study_sessions WHERE user_id = :user_id AND ended_at IS NOT NULL) AS study_duration_seconds,
  (SELECT count(*) FROM ai_messages m JOIN ai_conversations c ON c.id = m.conversation_id
   WHERE c.user_id = :user_id AND m.role = 'assistant') AS ai_usage_count
"""
        )
        row = (await self._session.execute(statement, {"user_id": user_id})).mappings().one()
        return dict(row)

    async def subjects_total(self) -> int:
        result = await self._session.scalar(
            text("SELECT count(*) FROM subjects WHERE status = 'published'")
        )
        return int(result or 0)

    async def subjects(
        self, *, user_id: UUID, locale: str, limit: int, offset: int
    ) -> list[dict[str, Any]]:
        statement = text(
            _ANSWERS
            + """
, answer_stats AS (
  SELECT subject_id, count(*) AS solved,
         count(*) FILTER (WHERE is_correct) AS correct,
         count(*) FILTER (WHERE NOT is_correct) AS wrong
  FROM answers GROUP BY subject_id
), lesson_stats AS (
  SELECT c.subject_id, count(*) AS completed FROM lesson_completions lc
  JOIN content_items c ON c.id = lc.content_id
  LEFT JOIN chapters ch ON ch.id = c.chapter_id
  WHERE lc.user_id = :user_id AND c.status = 'published'
    AND (c.chapter_id IS NULL OR ch.status = 'published')
  GROUP BY c.subject_id
), available AS (
  SELECT c.subject_id, count(*) AS total FROM content_items c
  LEFT JOIN chapters ch ON ch.id = c.chapter_id
  WHERE c.kind = 'lesson' AND c.status = 'published'
    AND (c.chapter_id IS NULL OR ch.status = 'published')
  GROUP BY c.subject_id
), book_stats AS (
  SELECT c.subject_id, count(*) AS opened FROM recent_content_views v
  JOIN content_items c ON c.id = v.content_id
  WHERE v.user_id = :user_id AND c.kind = 'book' GROUP BY c.subject_id
), reading_stats AS (
  SELECT c.subject_id, count(*) AS documents,
         round(avg(100.0 * least(r.furthest_page, f.page_count) / f.page_count), 2)
           AS average
  FROM reading_progress r
  JOIN content_files cf ON cf.id = r.content_file_id
  JOIN content_items c ON c.id = cf.content_id
  JOIN stored_files f ON f.id = cf.file_id
  WHERE r.user_id = :user_id GROUP BY c.subject_id
), quiz_stats AS (
  SELECT q.subject_id, count(*) AS attempts, round(avg(qa.percentage), 2) AS average
  FROM quiz_attempts qa JOIN quizzes q ON q.id = qa.quiz_id
  WHERE qa.user_id = :user_id AND qa.status = 'submitted' GROUP BY q.subject_id
), study_stats AS (
  SELECT t.subject_id, sum(extract(epoch FROM ss.ended_at - ss.started_at))::bigint AS seconds
  FROM study_sessions ss JOIN study_tasks t ON t.id = ss.task_id
  WHERE ss.user_id = :user_id AND ss.ended_at IS NOT NULL AND t.subject_id IS NOT NULL
  GROUP BY t.subject_id
)
SELECT s.id AS subject_id, coalesce(st.name, en.name, s.id::text) AS subject_name,
       coalesce(ls.completed, 0) AS completed_lessons,
       coalesce(av.total, 0) AS available_lessons,
       coalesce(bs.opened, 0) AS books_opened,
       coalesce(rs.documents, 0) AS reading_documents,
       rs.average AS reading_average_percent,
       coalesce(qs.attempts, 0) AS quiz_attempts, qs.average AS quiz_average_percent,
       coalesce(ans.solved, 0) AS questions_solved,
       coalesce(ans.correct, 0) AS correct_answers,
       coalesce(ans.wrong, 0) AS wrong_answers,
       coalesce(ss.seconds, 0) AS study_duration_seconds
FROM subjects s
LEFT JOIN subject_translations st ON st.subject_id = s.id AND st.locale = :locale
LEFT JOIN subject_translations en ON en.subject_id = s.id AND en.locale = 'en'
LEFT JOIN answer_stats ans ON ans.subject_id = s.id
LEFT JOIN lesson_stats ls ON ls.subject_id = s.id
LEFT JOIN available av ON av.subject_id = s.id
LEFT JOIN book_stats bs ON bs.subject_id = s.id
LEFT JOIN reading_stats rs ON rs.subject_id = s.id
LEFT JOIN quiz_stats qs ON qs.subject_id = s.id
LEFT JOIN study_stats ss ON ss.subject_id = s.id
WHERE s.status = 'published'
ORDER BY subject_name, s.id LIMIT :limit OFFSET :offset
"""
        )
        rows = await self._session.execute(
            statement,
            {"user_id": user_id, "locale": locale, "limit": limit, "offset": offset},
        )
        return [dict(row) for row in rows.mappings()]

    async def weekly_study(self, *, user_id: UUID, week_start: datetime) -> list[dict[str, Any]]:
        statement = text("""
SELECT day_start::date AS day,
       coalesce(sum(extract(epoch FROM least(ss.ended_at, day_start + interval '1 day')
                      - greatest(ss.started_at, day_start)))
                FILTER (WHERE ss.id IS NOT NULL), 0)::bigint AS study_duration_seconds,
       count(ss.id) AS sessions
FROM generate_series(cast(:week_start AS timestamptz),
                     cast(:week_start AS timestamptz) + interval '6 day',
                     interval '1 day') AS days(day_start)
LEFT JOIN study_sessions ss ON ss.user_id = :user_id AND ss.ended_at IS NOT NULL
     AND ss.started_at < day_start + interval '1 day' AND ss.ended_at > day_start
GROUP BY day_start ORDER BY day_start
""")
        rows = await self._session.execute(
            statement, {"user_id": user_id, "week_start": week_start.astimezone(UTC)}
        )
        return [dict(row) for row in rows.mappings()]

    async def recent_quizzes(self, *, user_id: UUID, locale: str) -> list[dict[str, Any]]:
        statement = text("""
SELECT qa.id AS attempt_id, qa.quiz_id,
       coalesce(t.title, en.title, qa.quiz_id::text) AS title,
       qa.percentage, qa.passed, qa.submitted_at, qa.time_spent_seconds
FROM quiz_attempts qa
LEFT JOIN quiz_revision_translations t ON t.revision_id = qa.quiz_revision_id
  AND t.locale = :locale
LEFT JOIN quiz_revision_translations en ON en.revision_id = qa.quiz_revision_id
  AND en.locale = 'en'
WHERE qa.user_id = :user_id AND qa.status = 'submitted'
ORDER BY qa.submitted_at DESC, qa.id DESC LIMIT 10
""")
        rows = await self._session.execute(statement, {"user_id": user_id, "locale": locale})
        return [dict(row) for row in rows.mappings()]

    async def weak_topics(self, *, user_id: UUID, locale: str) -> list[dict[str, Any]]:
        statement = text(
            _ANSWERS
            + """
SELECT a.subject_id, a.chapter_id,
       coalesce(st.name, sen.name, a.subject_id::text) AS subject_name,
       coalesce(ct.name, cen.name) AS chapter_name,
       count(*) AS questions_solved,
       count(*) FILTER (WHERE a.is_correct) AS correct_answers,
       count(*) FILTER (WHERE NOT a.is_correct) AS wrong_answers,
       round(100.0 * count(*) FILTER (WHERE a.is_correct) / count(*), 2)
         AS accuracy_percent
FROM answers a
JOIN subjects s ON s.id = a.subject_id AND s.status = 'published'
LEFT JOIN chapters c ON c.id = a.chapter_id AND c.status = 'published'
LEFT JOIN subject_translations st ON st.subject_id = s.id AND st.locale = :locale
LEFT JOIN subject_translations sen ON sen.subject_id = s.id AND sen.locale = 'en'
LEFT JOIN chapter_translations ct ON ct.chapter_id = c.id AND ct.locale = :locale
LEFT JOIN chapter_translations cen ON cen.chapter_id = c.id AND cen.locale = 'en'
WHERE a.chapter_id IS NULL OR c.id IS NOT NULL
GROUP BY a.subject_id, a.chapter_id, st.name, sen.name, ct.name, cen.name
HAVING count(*) >= 3 AND count(*) FILTER (WHERE NOT a.is_correct) > 0
   AND count(*) FILTER (WHERE a.is_correct) * 100 < count(*) * 70
ORDER BY accuracy_percent, wrong_answers DESC, a.subject_id, a.chapter_id LIMIT 10
"""
        )
        rows = await self._session.execute(statement, {"user_id": user_id, "locale": locale})
        return [dict(row) for row in rows.mappings()]
