# 0011 — Admin dashboard read model and audit events

Status: accepted (Phase 13)

## Context

The first admin Web release managed catalog and files but lacked a unified operating
view, user-account management, and question/quiz editors. A dashboard must not invent
activity from placeholder values. Admin writes must be reviewable without copying
passwords, answer keys, or other sensitive request data into a second store.

## Decision

- Keep the Flutter Web admin application separate from the student app. Reuse the
  existing same-origin HttpOnly refresh-cookie flow and short-lived in-memory bearer
  access token. Every admin endpoint checks the current database role and account
  status; hiding a Web control is not authorization.
- Add a bounded, read-only admin projection over existing PostgreSQL event tables.
  Inventory counts persisted users and content. Active students have any recorded
  session or event in the last 30 days. Seven UTC daily buckets count the latest
  stored view record per student/content pair, submitted quiz attempts, and persisted
  assistant responses. These are explicitly not inferred page views, failed prompts,
  or online-presence claims. No aggregate table becomes a second source of truth.
- Add `admin_audit_events` with actor UUID, action, route template, optional target
  UUID, request ID, and server timestamp. The request-scoped admin principal is
  recorded after authorization; an ORM before-commit hook appends the event in the
  same transaction as the mutation. Never store bodies, email addresses, tokens,
  passwords, answer keys, or file paths in audit records. The actor UUID has no user
  foreign key so account privacy deletion cannot erase the audit event.
- Account CRUD is admin-only, cursor-paginated, and filtered in SQL. Protect the last
  active admin and reject self-disable, self-demotion, and self-deletion. Role/status
  changes revoke sessions. Hard deletion can fail on curated foreign-key references;
  disable is the safer access-removal workflow.
- Keep catalog and assessment mutations on their existing versioned/published APIs.
  The Web app uses server-side search, filters, bounded cursor pages, validated forms,
  and explicit destructive confirmations. It does not receive student answer keys
  outside authorized admin detail endpoints.

## Consequences

The dashboard is truthful, locally runnable, and requires no paid service. The audit
trail is compact and avoids duplicating sensitive payloads, but it records successful
admin mutations only; rejected requests remain ordinary request/error logs. The
cross-domain read projection and indexes need review when source event schemas change.
PostgreSQL API tests cover authorization, stored activity, account protections, search,
and audit safety; Flutter tests cover responsive navigation, pagination, confirmations,
and assessment editors.
