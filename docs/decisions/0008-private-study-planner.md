# ADR 0008: Private study tasks and measured sessions

Status: Accepted (2026-10-16)

## Context

Phase 10 needs daily/weekly tasks, progress, and an honest study-duration metric without
a hosted calendar, paid AI, or fabricated activity. The student device knows its local
calendar day; the backend remains responsible for ownership and measured time.

## Decision

Store private `study_tasks` and `study_sessions` in PostgreSQL. A task has a required
local due date (not an instant), title, priority, estimate, optional published
subject/chapter, and pending/completed state. Chapter membership is checked through the
catalog service. Every repository query scopes by the authenticated user. Completion is
idempotent. Deleting a task retains completed session history with a null task link.

The dashboard receives the device's local `today` date and current UTC offset. It
computes Monday–Sunday progress from tasks due in that week and measured duration from
server-started/server-stopped session intervals clipped to the corresponding UTC window.
A PostgreSQL partial unique index permits only one active session per student. Estimates
are never counted as actual study time. API collections use bounded offset pagination.

`StudyPlanSuggester` is an internal provider interface for a future opt-in feature. No
AI suggestion is exposed until a real implementation and tests exist. Local
notifications are not part of this slice: dependable scheduling requires platform
permissions, background behavior, and dedicated device tests.

## Consequences

The current UTC offset is a practical local-calendar approximation during daylight-
saving transitions; a future timezone-aware calendar may accept an IANA timezone ID.
Sessions left running count elapsed server time until stopped, so a future session
correction workflow may be needed. No external service is required.
