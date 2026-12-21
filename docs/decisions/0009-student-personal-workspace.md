# 0009 — Student personal workspace

Status: accepted (Phase 11)

## Context

Students already had user-owned favorites, recent content, and per-file PDF bookmarks.
The workspace needed notes, saved questions, one place to revisit those resources, and
recent calculator expressions without weakening authorization or the offline calculator.

## Decision

- Reuse `favorites`, `recent_content_views`, and `page_bookmarks` rather than copying them.
  Add server-side search/filter and cursor pagination where needed.
- Store notes and saved-question links in PostgreSQL with user IDs, foreign keys, and
  database constraints. All reads and mutations are scoped by authenticated user ID.
- Validate PDF page attachments against the currently readable file, its content link,
  and current page count. A note attached to a deleted PDF association is removed by
  cascade; standalone/content notes remain private to their owner.
- Return only published, visible saved questions. The existing student question DTO
  remains answer-free; grading and explanations still occur after server submission.
- Keep ordinary calculator expressions out of the API. Store a bounded, per-account
  history locally with OS-backed secure storage and keep calculation usable when that
  storage is unavailable. This history is device-local, not synchronized.
- Keep the student workspace in the mobile app. No admin panel or paid service is added.

## Consequences

Saved server data follows the student's account across devices, but calculator history
does not. The workspace adds no private expression log on the server. PostgreSQL API
tests cover ownership, attachment validation, pagination/search, answer-key secrecy,
and migration. Flutter and Dart tests cover note editing and client serialization.
