# 0010 — Student progress from recorded activity

Status: accepted (Phase 12)

## Context

The dashboard spans catalog, reading, assessments, planner, AI, and the device-local
calculator. A client-computed score or placeholder activity would misrepresent the
student's progress. The existing tables already record most events, but lesson completion
had no explicit source of truth.

## Decision

- Add a user-owned, unique `(user_id, content_id)` lesson completion row. Only a
  published lesson may be marked or reopened; repeated writes are idempotent.
- Keep a read-only `progress` repository inside the modular monolith. Its SQL projection
  joins the existing persisted events and scopes every source by the authenticated user.
  This is an intentional cross-domain read model, not a second write path or aggregate
  table. It does not import another module's repository or private ORM model. The public
  API remains the only contract for Flutter.
- Count a book once after its content detail has been opened. A PDF contributes to
  reading progress only after a page has been saved; average progress uses the furthest
  stored page divided by the file's validated page count. No reading-time inference is
  made from page changes.
- Keep historical lesson completions in the account-wide total after archival; the
  per-subject completion ratio considers only lessons currently published with a
  published chapter, so its numerator and denominator describe the same visible set.
- Count submitted quiz attempts and their stored percentages, and answered practice plus
  finalized quiz answers. Unanswered quiz questions are excluded from solved/correct/wrong.
  Weak topics are published subject/chapter groups with at least three graded answers,
  at least one wrong answer, and accuracy below 70%; show no weak-topic claim otherwise.
- Count finished study sessions and their measured intervals. The seven-day chart uses
  Monday–Sunday UTC days and clips sessions crossing day/week boundaries. Active sessions
  do not contribute until stopped. A session overlapping two days appears in each day's
  session count while its seconds are split, so daily counts need not sum to the distinct
  account-wide count. Subject study time includes only sessions attached to
  a task with that subject; account-wide time can therefore exceed the subject totals.
- Count persisted assistant responses as successful AI usage, not failed prompts or
  created conversations. The server does not receive ordinary calculator expressions.
  The app stores a cumulative successful-calculation counter alongside secure, bounded
  account-local history. Legacy history has no recoverable lifetime total, so its counter
  starts when Phase 12 tracking begins. Clearing recent expressions preserves the count;
  clearing app data or moving devices does not.
- Render missing averages as unavailable, not zero. A stored zero score is still shown
  as zero. Keep result lists bounded and add partial indexes for submitted quizzes,
  finished sessions, and assistant messages. Subject progress uses a bounded offset page
  with an explicit total/next offset; the mobile dashboard can load subsequent pages.

## Consequences

The dashboard remains accurate after reload and does not need a paid service. Server
statistics follow the account; calculator usage is device-local. Read-model queries
must be revisited when source schemas change. PostgreSQL API tests cover ownership,
aggregation, empty states, real timing, and grading; Flutter/Dart tests cover parsing,
screen states, RTL, and the local counter.
