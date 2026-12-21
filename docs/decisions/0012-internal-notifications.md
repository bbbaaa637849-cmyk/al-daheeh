# 0012 — Local-first internal notifications

Status: accepted (Phase 14)

## Context

Students need reminders and announcements before any paid or hosted notification
infrastructure is introduced. The initial release must preserve account privacy, work
when no worker is running, and allow a later Push channel without treating delivery to
an operating-system tray as already implemented.

## Decision

- Store campaigns, administrator-defined groups, group membership, and per-user inbox
  rows in PostgreSQL. Campaign type, audience, and target consistency are constrained in
  the database. Admin endpoints check role; inbox queries and updates include user ID.
- Materialize due campaigns and pending study-task reminders transactionally on inbox
  reads. Unique `(user_id, campaign_id)` and `(user_id, source_key)` constraints make
  concurrent polling idempotent. A deleted inbox row stays recorded to prevent replay.
- Queue first-publication content and quiz notices in the same transaction as publication.
  A failed publication therefore cannot leave a false notification. Only existing student
  accounts at the due time are eligible for a campaign.
- Use bilingual title/body columns, with an English fallback when Arabic is absent.
  All timestamps are stored UTC; clients show local time. The client only receives its
  own localized inbox rows. Admin campaign/group lists are bounded and paginated.
- Keep campaign creation separate from per-user materialization in a notification service.
  A future Push adapter may consume committed inbox rows; it must introduce consent,
  token ownership, retry/idempotency, platform permissions, and delivery tests before
  claiming external delivery.

## Consequences and alternatives

No paid provider, cron process, Redis, or OS notification permission is needed.
Announcements appear in the app when a student next opens the inbox or unread count,
not at an exact wall-clock moment while the app is closed. Group membership is evaluated
then, not snapshotted at scheduling time. If exact-time delivery becomes necessary,
a database-backed worker can materialize rows proactively without changing the API.
Cancelling a due campaign cannot recall already visible inbox rows. Archiving the tables
or changing this delivery model requires an explicit migration and privacy review.
