# ADR 0020: Production Hardening Gates (Privacy Deletion, Shared DB Rate Limit, Isolated PDF Inspection, Backups)

## Status

Accepted.

## Context

The Phase 18 security audit and Phase 20 MVP review identified four concrete code and
operational blockers before controlled or public production exposure:
1. Missing audited self-service account privacy deletion workflow.
2. Process-local, direct-peer-only auth rate limiting without trusted-proxy support.
3. In-process PDF parsing without timeout/process isolation for pathological uploads.
4. Missing coordinated PostgreSQL + private storage backup/restore and production-env
   verification scripts.

## Decision

1. **Audited Privacy Account Deletion (`POST /api/v1/users/me/delete`)**:
   - Requires Argon2id verification of `current_password` plus explicit `"DELETE"`
     confirmation.
   - Prevents the last active administrator from self-deleting (`409 last_active_admin`).
   - Revokes all active sessions, persists a non-PII `privacy_deletion_audits` receipt
     (SHA-256 of deleted user UUID, role, optional reason, UTC timestamp), deletes the user
     row and cascading private data in one transaction, and cleans up unreferenced avatar
     bytes afterward.
   - Exposed in the mobile Profile & Settings screen (Arabic/English) with password
     confirmation and best-effort local offline-download cleanup.

2. **Shared PostgreSQL Auth Rate Limiter & Trusted Proxies (`20261202_22_production_hardening.py`)**:
   - Add `AUTH_RATE_LIMIT_BACKEND` (`memory` default for local dev/test, `database` for
     multi-worker deployments using `auth_rate_limit_events` + `pg_advisory_xact_lock`,
     requiring no Redis).
   - Add `TRUSTED_PROXY_CIDRS` so `X-Forwarded-For` is parsed right-to-left **only** when
     the direct TCP peer matches an explicitly configured trusted proxy CIDR; untrusted
     peers cannot spoof client IPs.

3. **Isolated Subprocess PDF Inspection (`app/modules/files/pdf_inspector.py`)**:
   - Validate uploaded PDF structure in a dedicated child subprocess (`python -m app.modules.files.pdf_inspector`)
     bounded by `PDF_PARSE_TIMEOUT_SECONDS` (default 15s) and POSIX `RLIMIT_CPU` / `RLIMIT_AS`
     when available on Linux/Unix hosts. Timeouts kill the child process cleanly and return
     `422 pdf_inspection_timeout`.

4. **Coordinated Backup, Restore, and Env Verification (`scripts/`)**:
   - Add `scripts/backup.ps1` (PostgreSQL `pg_dump` + private `var/storage` archive +
     SHA-256 `manifest.json` + Alembic revision).
   - Add `scripts/restore.ps1` (verifies all SHA-256 checksums before restoring database and
     storage).
   - Add `scripts/verify-production-env.ps1` (validates production security settings and
     optional Android release signing variables without printing secrets).

## Remaining External Gates

External infrastructure verification (live HTTPS reverse proxy, live SMTP relay, real
Android release keystore signing, external penetration test, and target-hardware load tests)
remain environment-specific release gates documented in `docs/deployment.md`.
