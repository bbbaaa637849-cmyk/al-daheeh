# ADR 0007: SMTP-backed password recovery

Status: Accepted (2026-10-16)

## Context

Local accounts previously had no real recovery path. Recovery must not require a paid
identity provider or put mail credentials in Flutter. A numeric code is easier to enter
on mobile than a deep link, but needs short validity and online guessing controls.

## Decision

The backend sends a 10-digit, cryptographically random, one-use code through a configured
SMTP relay using Python's standard library. It stores only an HMAC-SHA256 digest keyed
from the backend's existing Ed25519 private key, never the code itself. Codes expire in
15 minutes. Requests are limited per account to one per minute and five per hour, and
five wrong submissions invalidate the code. The request response does not reveal account
existence. Confirmation changes the Argon2id password hash and revokes all sessions in
one database transaction. Flutter only collects email, code, and new password; it has no
SMTP credentials or score-like client authority.

SMTP is optional for local development. With no sender configured, recovery reports a
service-unavailable error. The sender uses TLS (STARTTLS or implicit TLS); unencrypted
SMTP is accepted only for a loopback test server without authentication. We do not add
an overlapping mail library for this narrow requirement.

## Consequences

Successful reset requests enqueue delivery as a FastAPI background task after the code
transaction commits. A relay failure is logged without the code or recipient, but the
request cannot prove delivery. Before public deployment, introduce a durable database-
backed delivery queue plus IP/edge-level abuse controls and operational monitoring.
Rotating the JWT private key invalidates outstanding codes, which is acceptable given
their short validity.
