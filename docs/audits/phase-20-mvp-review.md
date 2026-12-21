# Phase 20 — Production-ready MVP review

Review date: 2026-11-06. This is a repository and local-environment review, not a
public-production certification. The project remains a locally runnable MVP.
Checks below distinguish code/test evidence from live external-service proof.

## Final source structure

```text
apps/mobile/                  Flutter student app and feature tests
apps/admin/                   Flutter Web admin app and feature tests
packages/calculator_engine/   Pure-Dart calculator
packages/api_client/          Shared typed API client
packages/design_system/       Shared themes and components
services/api/app/             FastAPI modules, providers, worker
services/api/migrations/      Alembic schema history
services/api/tests/           API, integration, and unit tests
contracts/                    OpenAPI snapshot and shared fixtures
infra/                        Local PostgreSQL/pgvector Compose file
scripts/                      Bootstrap, run, migrate, and check commands
docs/                         Guides, decisions, and audit evidence
var/                          Ignored runtime files
```

## Feature inventory

| Requested area | Implemented scope and evidence | Boundary |
|---|---|---|
| Authentication; student/admin accounts | Local registration/login, Argon2id, access/refresh rotation, password reset, admin cookie and database-role checks; backend auth/API tests, mobile/admin auth tests | Live SMTP delivery needs target-relay validation |
| Subjects, chapters, lessons, books, summaries | Translated catalog and admin CRUD/publish/archival; catalog API and UI tests | Content must be populated by admins |
| PDF reader and reading progress | Protected ranged file API; mobile resume, page, zoom, search and bookmark tests; repository reading tests | Scanned PDFs are not OCR searchable |
| Advanced calculator | Pure-Dart expression/specialized engine and backend symbolic endpoints; 28 engine tests and cross-engine fixtures | Ordinary on-device math works offline; server symbolic calls need network |
| AI assistant architecture | User-owned conversations, capability reporting, optional local Ollama adapter and admin source management; AI API/provider/client/UI tests | No model is bundled or required; disabled provider returns unavailable |
| Educational RAG architecture | Authorized ingestion queue/worker, extraction, pgvector retrieval and stored citations; RAG API/component tests | Needs local embedding/generation models; no live-model proof in this review |
| Question bank and quizzes | Published immutable revisions, filters, practice grading, timed resumable attempts and backend scoring; assessment API/client/UI tests | Answer keys are released only after submission/review |
| Study planner | Private tasks, schedules, sessions and derived dashboard; scheduling/API/UI tests | Device alerts are not implemented |
| Notes, favorites, bookmarks | Private notes, PDF-page attachment, saved content/questions and recent views; workspace API/client/UI tests | Calculator history is account-scoped on device |
| Progress dashboard | Stored reading, lesson, question, quiz, planner and AI activity; progress API/repository/UI tests | No fake aggregate is displayed |
| Admin dashboard | Separate responsive Flutter Web app, stored-data overview and management flows; admin API and widget tests | Admin assignment remains an audited operational action |
| Notifications | Private inbox, reminders, groups and scheduled announcements; API/client/UI tests | In-app only; no OS push/local alert |
| Arabic/English, RTL/LTR, dark mode | ARB localizations, locale-aware layouts, shared design system; representative RTL/theme/widget tests | Not a complete device/accessibility certification |
| Offline support | Pure-Dart calculator and offline-safe restoration of stored refresh credential | General catalog, PDF, quiz and write flows require API access |

## Routes, migrations, configuration and boundaries

- FastAPI registers 86 `/api/v1` paths with 123 HTTP operations across auth, admin,
  catalog, files, reading/workspace, assessments, planner, progress, calculator,
  notifications, AI and health. The committed OpenAPI snapshot test passed. This
  verifies registration/contract drift; it does not individually live-smoke every
  operation. API tests exercise each major route family.
- Alembic has 15 committed revisions through `20261030_15`. `alembic check`
  found no model/schema drift; two PostgreSQL integration tests passed, including
  migration behavior. The local readiness endpoint reported a connected database.
- `.env.example` covers development settings without real secrets. Pydantic validates
  database URL, model/provider combinations, SMTP requirements, and secure admin
  cookies in production. The current local `.env` keeps mail, AI, and embeddings
  disabled; live password-reset mail and model responses were not demonstrated.
  Deployment requires distinct DB/keys/storage/HTTPS origins.
- Server role and ownership checks are covered by auth, admin, workspace, files,
  RAG, questions, quizzes, planner and progress API tests. Client visibility is not
  the permission boundary. Password hashes, refresh-token hashes, storage keys and
  unpublished answer keys stay out of student DTOs.
- Uvicorn started cleanly without reload in development configuration. Both
  `/api/v1/health/live` and `/api/v1/health/ready` returned `ok`; readiness reported
  a connected database. Production configuration has validation tests but was not
  started against production infrastructure.

## Phase 20 checks on this host

| Check | Result |
|---|---|
| Ruff lint / formatting | Passed; 177 Python files formatted |
| mypy with project config | Passed; 122 source files |
| Alembic drift | Passed; no new operations |
| PostgreSQL integration | 2 passed |
| OpenAPI snapshot | 1 passed |
| Full backend pytest | 117 passed after Docker was restored and memory was freed. Earlier runs failed with host memory allocation errors or while Docker had stopped; isolated integration rerun also passed. |
| Dart format | Passed; 168 files, 0 changes |
| Calculator engine | Analyze passed; 28 tests passed |
| Shared API client | Analyze passed; 35 tests passed |
| Shared design system | Analyze passed; 3 tests passed |
| Student Flutter | Analyze passed; 56 tests passed with `--concurrency=1` |
| Admin Flutter | Analyze passed; 17 tests passed with `--concurrency=1` |
| Admin Web release build | Passed; `flutter build web --no-pub` exited 0 |
| Android debug build | Passed; `flutter build apk --debug --no-pub` exited 0 |
| Android release signing check | Passed as a negative check: release build fails clearly when signing environment variables are absent; no signed release artifact was produced |
| Physical USB smoke | Deferred at the user's request until the phone is reconnected; `adb devices` listed no device |

The first mobile widget-test attempt used default parallelism and exhausted
`flutter_tester` memory. A sequential rerun passed all 56 tests. A full backend
attempt also hit host memory errors, and another ran while Docker had stopped;
the successful 117-test rerun followed restoration of the database and free RAM.
Keep adequate memory/page-file capacity for a reliable release gate.

## Critical fix and release gates

The Android Gradle release variant previously used the debug signing key. Phase 20
removed that path and requires four explicit signing environment variables for
release tasks. The Gradle heap maximum was reduced from 8 GB to 2 GB for this
8 GB host. Debug builds remain for physical-device development.

Before public production, resolve or verify: shared/edge auth abuse protection;
isolated PDF parsing with resource limits; real SMTP and optional model operation;
signed Android release build and iOS validation if distributed there; HTTPS/cookie
behavior on the deployed origin; external security review; real backup and restore;
privacy retention/account deletion; realistic database and PDF load measurements.
See `docs/deployment.md` and `docs/audits/phase-18-testing-security.md`.

## Technical debt and optional improvements

- Resource-heavy full-suite checks are fragile on this host. Use a CI runner with
  sufficient memory and retain sequential Flutter tests for local runs.
- This copied workspace has no `.git` metadata. Restore the repository remote/history
  before a release so the exact source revision and change diff can be audited.
- Capture realistic N+1/query/EXPLAIN and PDF memory metrics with seeded data.
- Add production observability, backup rehearsal and release signing workflow.
- Add device Push, OCR, offline downloads/mutations, or additional AI providers
  only as separately requested vertical slices with authorization and tests.

## Physical-device follow-up — 2026-11-14

The USB-connected RMX5020 (Android 16) appeared as an authorized `adb device`.
`adb reverse tcp:8000 tcp:8000` connected it to the local API. A fresh arm64 debug APK
with the current Flutter UI and loopback API URL built and installed successfully.
The app cold-launched in 6,145 ms, signed in with the existing test account, and showed
the real empty catalog state (the database currently has zero subjects/content items).
The assistant displayed the OpenRouter provider and hosted-data disclosure. A new
conversation submitted `2+2` through the phone and displayed a generated answer of `4`.
This verifies the USB phone → FastAPI → OpenRouter → phone generation path for one
benign request. It does not verify RAG, which remains disabled without embeddings,
nor general app performance or production readiness. No Android emulator was used.

Subsequent UI polish renamed the assistant `da7hee7`, replaced the provider banner
with a study-focused description, and made response language follow the student's
saved UI locale. The original device screenshot above predates that polish.
The follow-up build was installed on the same USB phone. Its Arabic assistant screen
showed the new name and description without provider/model details. A fresh `8+8`
conversation returned an Arabic step-by-step explanation in plain text. Earlier
stored answers retain their original language and formatting. The backend suite
passed 123 tests before the final plain-text instruction; the focused AI API suite
passed 8 tests after it. The focused assistant widget suite passed 9 tests,
the complete mobile suite passed 57 tests, `flutter analyze` reported no issues,
and the arm64 debug APK built successfully.
