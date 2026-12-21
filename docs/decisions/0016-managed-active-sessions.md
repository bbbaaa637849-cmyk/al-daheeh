# 0016 - Managed active sessions and single-session timed exams

Status: accepted

## Context

Students need to see which devices are signed in, revoke an unfamiliar device, and keep
at most two active installations. Administrators need an auditable way to inspect the
active-session count and force a student to sign in again. A timed exam must not be
resumed concurrently from two independent login sessions.

The initial product request proposed Redis locks and WebSocket logout events. The local
MVP already stores refresh-token families in PostgreSQL, embeds the stable family ID in
access tokens, and validates that family for every protected request. Adding Redis and a
second realtime connection would introduce another required service and two competing
sources of session truth without a demonstrated throughput need.

## Decision

- Enrich the existing `auth_sessions` rows with an opaque installation ID, bounded device
  metadata, and a throttled `last_active_at` timestamp. Login and mobile refresh requests
  carry the metadata so an existing pre-feature session is upgraded on restoration.
  Device metadata is descriptive only and is never trusted for authorization.
- Treat a refresh-token family as one logical login session. Refresh rotation preserves
  that family, so it does not create a second visible device.
- Allow at most two active student installations. A login from the same installation
  replaces its previous family; a third installation revokes the oldest active family in
  the same transaction.
- Provide owner-scoped list, individual-revoke, and revoke-other-session endpoints, plus
  admin-only list and revoke-all endpoints. A student cannot revoke the current session
  through the individual-device endpoint and cannot inspect another account.
- Validate session revocation on every protected request. A revoked family returns the
  stable `session_revoked` problem code; Flutter clears only authentication credentials,
  returns to sign-in, and explains why the session ended. This gives deterministic logout
  on the next API interaction without polling or pretending that delivery is realtime.
- Bind every active timed quiz attempt to its starting session family. PostgreSQL advisory
  transaction locks serialize starts for one student, and reads/writes/submission from a
  different family return `quiz_active_on_another_session` until the attempt is finalized.
- Keep PostgreSQL as the sole session and exam-lock store for the local MVP. Redis,
  WebSockets, approximate geolocation, and background device-presence polling remain
  deferred until measured scale or latency requirements justify them.

## Consequences

The application has one authoritative revocation path and remains locally runnable with
its existing services. Forced logout is observed on the next protected request rather
than pushed to an idle client. Advisory locks are database-local and appropriate for the
modular monolith; a future distributed deployment must revisit the lock boundary before
splitting quiz services.

Device names are intentionally coarse (for example, `Android device`) because the mobile
app does not add a hardware-identification dependency. Installation identity is random,
stored in OS-backed secure storage, and carries no personal hardware identifier.
