# Phase 18 — Testing and security audit

Date: 2026-10-30. Scope: current local FastAPI/PostgreSQL service, Flutter mobile and
admin clients, pure-Dart calculator, and optional local AI/RAG integration. This is a
code-and-test audit, not an independent penetration test or production certification.

## Findings fixed

| Finding | Change | Regression evidence |
|---|---|---|
| Public authentication routes could be called without an application-level request limit. | Added a bounded per-process, per-client sliding-window guard (default 20 requests/minute), shared across student/admin login, with RFC 9457-style 429 and `Retry-After`. Existing per-account reset-code cooldown and failed-code limits remain. | Unit clock/identity test and API 429/problem-details test. |
| Multipart parsing could spool an oversized PDF before the storage provider enforced its exact file limit. | File-upload routes now bound the complete request body, including streamed/chunked bodies, before parsing completes. The storage provider still enforces the exact PDF byte limit. | API tests for `Content-Length` and chunked uploads, both returning 413. |
| Production configuration could issue an admin refresh cookie without `Secure`. | Startup validation rejects `APP_ENV=production` unless `ADMIN_COOKIE_SECURE=true`. | Configuration test. |
| Temporary network failures during session restoration were treated as invalid credentials and could erase the mobile refresh token. | Only server-confirmed 401/403 clears local mobile credentials; network/5xx failures preserve them and show localized retry states. Admin restore likewise distinguishes a transient failure from a signed-out session. | Mobile/admin repository tests and retry widget tests. |
| A previous migration could create the admin audit check constraint with a doubled name, causing `alembic check` drift. | Migration `20261030_15` conditionally normalizes the name; it safely accepts databases already using the canonical name. | PostgreSQL migration test, test-database and local-database `alembic check`. |

## Review coverage

- Authentication: Argon2id hashes, generic credential errors, reset-code HMAC/expiry/
  attempt caps, EdDSA access JWT claims, DB-backed session checks, opaque hashed refresh
  tokens, rotation/reuse revocation, origin-checked HttpOnly/SameSite admin cookie.
- Authorization: role and owner checks at API/service/query boundaries; published-only
  content/file/RAG retrieval; server-side question/quiz scoring and answer-key isolation.
  Existing API tests exercise cross-account access and admin denial.
- Input/file handling: Pydantic bounds, bounded pagination, PDF signature/parse/page/byte
  validation, opaque storage keys, authorized byte-range responses, and early multipart
  body limits. API errors use request IDs and do not expose exception details.
- SQL injection: audited repository query construction and raw SQL statements; user
  inputs are bound parameters or SQLAlchemy expressions, with no user-controlled SQL
  interpolation found. PostgreSQL is used for API/integration tests.
- Flutter: Riverpod state, bearer/refresh handling, network error and retry states,
  Arabic RTL and English LTR, system dark mode, form validation, responsive navigation.
  Calculator remains on-device; other offline writes are not advertised.
- Calculator: pure parser/AST/evaluator, exact rationals where supported, domain and
  convergence errors, matrices/vectors/statistics/equations, and cross-engine fixtures.
- AI/RAG: disabled capability is honest, generation provider is replaceable, local
  provider failures are mapped, conversations are owner-scoped, retrieved chunks are
  filtered by publication before bounded context is built, citations reference stored
  chunks, and context is labeled untrusted reference material.
- Database: foreign keys, status/check/unique constraints, owner-lookup indexes,
  migration head, PostgreSQL integration tests, and Alembic model/schema drift check.

## Verification

| Check | Result |
|---|---|
| Backend Ruff formatting/lint and mypy strict source check | Passed |
| Backend unit, API, and PostgreSQL integration tests | 115 passed |
| Alembic check on test and local application databases | No drift |
| Calculator engine analysis/tests | Passed; 28 tests |
| Shared API client analysis/tests | Passed; 35 tests |
| Design system analysis/tests | Passed; 3 tests |
| Mobile Flutter analysis/tests | Passed; 56 tests |
| Admin Flutter analysis/tests | Passed; 15 tests |
| Dart formatting | Passed |
| Admin Flutter Web build | Passed |
| Mobile Android debug APK build | Passed |

## Boundaries before public production deployment

- The new auth limiter is intentionally process-local and keyed from the direct client
  address, not untrusted forwarding headers. Multi-instance/public deployments still
  need a shared edge or database limiter, trusted proxy configuration, and abuse metrics.
- PDF byte/page limits reduce exposure but do not sandbox hostile parser behavior or
  guarantee CPU/memory limits for pathological compressed files. Isolate parsing and
  enforce worker resource/time limits before accepting untrusted public uploads.
- Live SMTP delivery, a real local Ollama model, iOS/release signing, external security
  testing, backup/restore, and privacy/retention operations were not exercised here.
  Disabled providers are tested to fail honestly; they are not simulated as live.
