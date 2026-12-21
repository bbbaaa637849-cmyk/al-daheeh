# الدحيح (Al Daheeh)

Architecture baseline for a bilingual student mobile application with educational
content, a scientific calculator, assessments, planning, progress tracking, and an
AI-assisted learning workflow.

The student-facing product name is **الدحيح**, with an original open-book,
Arabic-letter, and learning-spark mark. Stable internal package names, API paths, and
application identifiers remain unchanged to preserve installed sessions and contracts.

> **Repository status:** Phase 20's MVP review is documented in
> `docs/audits/phase-20-mvp-review.md`. The code and local quality gates are reviewed,
> but public production deployment remains gated by the listed security and
> operational work. Phase 19's focused performance review and optimizations are
> implemented; measurements and hardware/data limitations are recorded in
> `docs/audits/phase-19-performance.md`. Phase 18 testing and security audit is implemented on top of
> Phases 16 and 14; Phases 15 and 17 have not been requested. The platform includes the
> Phase 1–5 foundation, identity,
> content/admin, PDF-reading, and calculator slices. The
> mobile app has authenticated conversations that can be scoped to a published subject
> or selected content. A database-backed worker extracts and chunks authorized text,
> Ollama-compatible local embeddings are stored in PostgreSQL/pgvector, and generated
> answers persist references only to retrieved chunks. Students can now browse and filter
> published questions, answer all four supported types, and receive server-validated
> results and explanations. Versioned quizzes now add secure timed attempts, resumable
> server-saved answers, backend-only scoring, result statistics, weak topics, and mistake
> review. Students can create and manage private study tasks, browse daily/weekly plans,
> record measured study sessions, and see a real planner dashboard. Students also have
> private notes, saved questions, PDF bookmarks, filtered favorites, recent content,
> and account-scoped on-device calculation history. Phase 12 adds lesson-completion
> tracking and a private cross-feature dashboard built only from saved activity. Phase 13
> adds a responsive Flutter Web admin workspace for account, catalog, file, question,
> quiz, and AI-source management, plus a database-derived overview and bounded audit log.
> Phase 14 adds private, bilingual in-app notifications, study/quiz/content reminders,
> and admin-scheduled announcements for all students or selected groups.
> Phase 16 gives both Flutter apps a shared light/dark design system, more usable adaptive
> navigation, and consistent form, button, card, dialog, loading, error, and empty states.
> The shared system now adopts the approved Student Learning UI/UX guide's royal-blue,
> sky-blue, cyan, turquoise, and deep-navy identity across the student and admin clients;
> the adoption decision and its behavior-preserving limits are recorded in
> `docs/decisions/0015-ui-ux-guide-adoption.md`.
> Phase 18 reviews the full stack, adds focused abuse and session-recovery protections,
> repairs migration drift, and records the evidence and remaining production risks.
> Active-session management now lets students review and revoke devices, lets an admin
> force a student logout, and binds an in-progress timed exam to the login session that
> started it. The local MVP keeps PostgreSQL as the sole source of truth; the decision and
> deferred realtime alternatives are recorded in
> `docs/decisions/0016-managed-active-sessions.md`.
> The mobile profile opens a bilingual, light/dark session screen with confirmation before
> revocation and loading, empty, and retry states. Device names and approximate locations
> come only from stored session metadata; the local backend currently records no location.
> Mobile startup now shows a short branded splash while restoring the real session. A
> first-run student sees three bilingual onboarding pages; their completion and locale
> choice are stored locally, and the final actions open the chosen authentication tab.
> Returning users and valid restored sessions bypass the introduction. The routing
> decision is recorded in `docs/decisions/0017-first-run-onboarding.md`.
> Opt-in offline PDF downloads with SHA-256 verification, account-scoped local storage,
> and idempotent conflict-aware progress/bookmark sync (`POST /api/v1/me/reading/{id}/sync`)
> are implemented (`docs/decisions/0018-offline-pdf-downloads-and-sync.md`).
> A replaceable local Arabic/English OCR pipeline (`OcrProvider`, `TesseractOcrProvider`,
> `ocr_jobs` PostgreSQL worker queue, authorized `/files/{id}/ocr-search`, and RAG
> integration for OCR-completed scanned PDFs) is implemented and reports honest
> unavailability when local OCR binaries are absent (`docs/decisions/0019-local-ocr-pipeline.md`).
> Production hardening gates add audited self-service account privacy deletion
> (`POST /api/v1/users/me/delete`), shared PostgreSQL auth rate limiting with explicit
> `TRUSTED_PROXY_CIDRS`, isolated subprocess PDF validation with timeout caps, and
> coordinated backup/restore/env-verification scripts (`docs/decisions/0020-production-hardening-gates.md`).
> OS push/local device alerts remain intentionally deferred.

Current guides: `docs/development.md` for local setup and testing,
`docs/deployment.md` for controlled deployment and release gates, and
`docs/architecture.md` for the implemented system boundaries.

## Product scope

The product will provide:

1. Books, PDFs, lessons, and summaries.
2. An original scientific calculator with capabilities inspired by the class of
   functions available on advanced school calculators.
3. A provider-independent educational AI assistant and permission-aware RAG.
4. A question bank, quizzes, server-side grading, and historical attempts.
5. A study planner and progress derived from real activity.
6. Notes, bookmarks, favorites, reading progress, and reading history.
7. A separately delivered admin dashboard.
8. English and Arabic UI/content with correct LTR/RTL behavior.

Both Flutter clients keep matching Arabic and English message keys in their JSON-formatted
ARB catalogs (`apps/mobile/l10n` and `apps/admin/l10n`); `flutter gen-l10n` generates
typed accessors. Arabic is the first-launch UI language. The student app reads the
locally saved language before its first Flutter frame and also stores profile language
changes locally. The web admin reads its saved language from browser `localStorage`
before startup and sets the page's `lang` and `dir` attributes as it changes. Locale
drives directional layout and Material's directional navigation icons. Cairo is used
for Arabic and the locally bundled, OFL-licensed Inter for English. Mathematical
expressions and calculator controls retain their own fixed reading order. No CSS
translation files are needed because the admin interface is Flutter Web.

The first release must not require a paid service. It must run on a developer machine
using open-source components and local storage. External providers may be added later
only behind existing interfaces and only when explicitly requested.

## Architecture at a glance

The system is a monorepo with two clients, a modular-monolith API, one PostgreSQL
database, a local filesystem adapter, and an optional local model runtime.

```text
┌──────────────────────┐       HTTPS/JSON       ┌──────────────────────────┐
│ Flutter mobile app   │ ─────────────────────► │ FastAPI modular monolith │
│                      │ ◄───────────────────── │ /api/v1                  │
│ Pure-Dart calculator │   JSON / byte ranges   │                          │
└──────────────────────┘                        │ Domain services          │
                                                │ Policies + repositories  │
┌──────────────────────┐       same API         │ Background worker        │
│ Flutter Web admin    │ ─────────────────────► │                          │
└──────────────────────┘                        └──────┬──────────┬────────┘
                                                       │          │
                                      SQL/pgvector     │          │ provider interface
                                                       ▼          ▼
                                                ┌────────────┐  ┌────────────────┐
                                                │ PostgreSQL │  │ Local files    │
                                                │ + pgvector │  │ Local AI model │
                                                └────────────┘  └────────────────┘
```

This is deliberately not a microservice architecture. Domain boundaries exist inside
the backend, but one deployment and one transaction boundary keep the local MVP simple.
The PDF/RAG worker is a second process using the same backend package and a
database-backed queue, so Redis or a hosted broker is not required.

## Key technical decisions

| Area | Decision | Reason |
|---|---|---|
| Repository | Monorepo | Keeps contracts, clients, tests, and infrastructure synchronized. |
| Backend | FastAPI modular monolith | Clear domains without premature distributed-system cost. |
| Persistence | PostgreSQL; pgvector for RAG | One free local data platform, real relational constraints, and permission-filtered vector search. |
| ORM/migrations | SQLAlchemy 2.x + Alembic | Explicit sessions, mature PostgreSQL support, reproducible schema changes. |
| Mobile | Flutter, feature-first layers, Riverpod | Bilingual cross-platform UI with explicit, testable state. |
| Admin | Separate Flutter Web application | Keeps admin routes and UI out of the student build while reusing Dart contracts/design primitives. |
| Client HTTP | Small shared client built on `package:http` | Avoids a large generated/network stack until requirements justify it. |
| API contract | FastAPI OpenAPI + committed normalized snapshot | Detects accidental contract drift while keeping the server authoritative. |
| Authentication | Argon2id passwords, short access JWT, rotated opaque refresh tokens | No hosted identity dependency; supports revocation and session isolation. |
| File storage | `StorageProvider` with content-addressed local implementation | Safe local operation and later object-storage portability. |
| PDF reader | `pdfrx` behind a mobile viewer adapter | MIT-licensed local rendering with navigation, zoom, and optional text search without a paid service. |
| Calculator | Pure Dart parser/AST/evaluator; optional SymPy backend operations | Fast/offline common calculations and a separately testable symbolic service. |
| AI generation | `AIProvider`; first real adapter uses a local Ollama-compatible endpoint | No key in Flutter and no paid dependency. |
| Embeddings | `EmbeddingProvider`; local multilingual model | Arabic/English retrieval without a paid embedding API. |
| Long jobs | PostgreSQL-backed worker queue | Reliable local ingestion without adding Redis/Celery infrastructure. |
| Localization | Flutter ARB/gen-l10n; relational content translations | Typed UI messages and independently managed Arabic/English educational content. |
| Progress | Derived from immutable/validated activity records | Prevents invented or client-trusted statistics. |

Resolved dependency versions are committed in `services/api/uv.lock` and the Dart/Flutter
`pubspec.lock` files. A dependency is not approved merely because it appears in this
architectural description; license, maintenance, platform support, and need must still be
checked before addition.

## Phase 1 foundation

The implemented slice is deliberately small but fully functional:

- `apps/mobile` is a Material 3 Flutter shell using Riverpod composition, generated ARB
  localization for English and Arabic, locale-driven LTR/RTL layout, and a real backend
  connection state with loading, success, failure, and retry behavior.
- `packages/api_client` is a Flutter-independent Dart package built on `package:http`.
  It validates the API base URI, applies timeouts, parses typed health responses, and maps
  HTTP problem details and network failures to explicit exceptions.
- `services/api` is a FastAPI application factory with validated environment settings,
  versioned routing, request IDs, JSON logs, CORS for explicit local development origins,
  RFC 9457-style problem responses, and SQLAlchemy's async PostgreSQL engine.
- `GET /api/v1/health/live` reports the real API process identity and version.
- `GET /api/v1/health/ready` executes `SELECT 1` against PostgreSQL and returns a real
  `503 application/problem+json` response when the database is unavailable.
- `infra/compose.yaml` runs PostgreSQL 16 with pgvector locally. No hosted or paid service
  is required.
- `contracts/openapi.json` is the committed server-contract snapshot and is checked by
  the backend tests.
- `scripts/bootstrap.ps1`, `start-db.ps1`, `dev-backend.ps1`, and `check.ps1` provide the
  local dependency, runtime, and verification entry points.

## Phase 2 authentication and users

The implemented identity slice is real and locally runnable:

- FastAPI exposes student registration, login, refresh-token rotation, logout, protected
  profile read/update, and an admin-only bounded user list under `/api/v1`.
- Passwords are hashed with Argon2id. Unknown-user login performs dummy verification and
  authentication failures use a generic response rather than revealing account existence.
- Access tokens are 15-minute Ed25519-signed JWTs. Opaque 30-day refresh tokens are
  generated from secure randomness; only SHA-256 hashes are stored in PostgreSQL.
- Every refresh generation is represented by an `auth_sessions` row. Refresh is locked
  transactionally, rotates the token, and revokes the entire token family if a consumed
  token is reused. Logout revokes that family.
- A refresh-token family is also the visible device-session identity. Student login and
  mobile refresh requests send an opaque secure-storage installation ID and bounded
  platform metadata, allowing legacy sessions to be upgraded on restore; at most two
  student installations stay active, while the student and admin interfaces expose real
  authorized session inspection and revocation.
- Every protected request checks that its session family is still active. Revoked sessions
  return `session_revoked`, which clears mobile authentication state and shows an explicit
  sign-in-again message on the next API interaction.
- `student` and `admin` roles are seeded by the migration. Public registration always
  receives only `student`; admin authorization reads current database roles rather than
  trusting a possibly stale JWT claim.
- Flutter keeps the access token only in memory and writes only the refresh token through
  OS-backed secure storage. Startup restores the session by rotating the stored refresh
  token; concurrent protected-request failures use one single-flight refresh.
- The Flutter authentication/profile UI is feature-first, validated on both client and
  server, localized from ARB files in English and Arabic, and locale-driven for LTR/RTL.
- Alembic migration `20260826_01_identity` creates the identity schema, constraints,
  indexes, foreign keys, and roles. PostgreSQL is used by migration and API tests—SQLite
  is not used as a substitute.

## Phase 3 educational content

The content slice is locally runnable and backed by real PostgreSQL/file state:

- Localized subjects, educational categories, chapters, lessons, books, and summaries
  have draft/published/archived lifecycle states and English/Arabic translation rows.
- Authenticated students can browse the published hierarchy, search localized titles,
  descriptions, and bodies, filter by type/subject/chapter/category, favorite books and
  summaries, and read their own recently viewed list.
- A separate Flutter Web admin application performs subject/category/chapter/content
  create, edit, archive, search, publish/unpublish, and PDF upload/replace/delete actions.
  Its responsive curriculum workspace combines real subject/chapter filtering, book
  records, validated PDF selection, upload/replacement, and publication controls in one
  compact Arabic/English workflow.
- Admin Web refresh credentials are stored only in a Strict HttpOnly cookie. The access
  JWT remains in memory; cookie endpoints require an allow-listed `Origin`.
- PDF uploads are streamed to quarantine with byte limits and SHA-256 calculation, then
  MIME/signature/structure/page-count validated with `pypdf` before atomic promotion to
  content-addressed local storage. Protected downloads support HTTP byte ranges.
- Alembic migration `20260827_02_educational_content` creates the catalog, file,
  favorite, and recent-view schema. Repository/API tests run against PostgreSQL rather
  than SQLite.

Phase 3 adds only focused open-source dependencies: `pypdf` (BSD-3-Clause) for strict PDF
structure/page inspection, `python-multipart` (Apache-2.0) for FastAPI's streamed form
uploads, Flutter's `file_selector` plugin (BSD-3-Clause) for the real Admin Web chooser,
and Dart's `http_parser` (BSD-3-Clause) to label multipart PDF bytes correctly. Built-in
facilities do not provide those four protocol/parser capabilities; their resolved versions
are pinned in the existing lockfiles.

## Phase 4 PDF reader and reading progress

The reading slice is real, authenticated, and locally runnable:

- Tapping a catalog document opens a mobile PDF reader backed by `pdfrx`. It renders
  downloaded bytes locally and provides previous/next navigation, a localized page
  indicator, pinch/control zoom, and page-aware toolbar state. In dark mode it filters
  the rendered page to a navy reading surface and preserves the toolbar colors; embedded
  images and diagrams are transformed with the page. Reader controls hide during page
  interaction and return on a tap.
- PDFs marked `text_available` by validated ingestion expose in-document text search and
  highlighted next/previous matches. Scanned or otherwise textless PDFs remain readable,
  but the UI disables search and explains why; no OCR capability is claimed.
- The mobile client downloads through the shared authenticated API client, participates in
  single-flight access-token refresh, enforces a 50 MiB client safety ceiling, verifies the
  `application/pdf` response type and `%PDF-` signature, and shows real loading/retry/error
  states. The backend development upload limit remains the tighter default ceiling.
- PostgreSQL stores one `reading_progress` row per user/content-file association and one
  unique `page_bookmarks` row per user/content-file/page. The last page enables resume;
  the monotonic furthest page produces the displayed percentage.
- Every progress/bookmark operation revalidates the content-file association, physical
  local object, publication visibility, authenticated user, and page bounds. Repository
  queries include the user ID, and deleting an association cascades its reading state.
- Alembic migration `20260827_03_reading_progress` creates the new constrained tables.
  Backend PostgreSQL API tests cover persistence, isolation, visibility, invalid pages,
  missing bytes, and bookmark idempotency/removal. Mobile tests use a viewer adapter fake
  while the production adapter uses the real renderer.

`pdfrx` and its resolved transitive dependencies are free/open source; the direct package
is MIT licensed. The selection and its full-buffering trade-off are recorded in
`docs/decisions/0001-pdfrx-mobile-reader.md`.

## Phase 5 advanced scientific calculator

The implemented calculator uses original Material UI and original code; it does not copy
another manufacturer's branding, assets, layout, or key arrangement.

- The mobile scientific mode uses an original physical-instrument-inspired dark shell,
  LCD-style result area, and five-column accessible keypad. Shift/Alpha banks, cursor
  movement, angle/display settings, `Ans`, `DEL`, `AC`, and the mode chooser all invoke
  real engine behavior; the visual design is not a reproduction of commercial trade dress.
- `packages/calculator_engine` is a Flutter-independent Dart package containing the
  tokenizer, Pratt parser, typed AST, exact rational and complex numeric domains,
  evaluator, formatter, capability registry, and bounded specialized solvers.
- Basic, scientific, fraction, and complex expressions work completely on-device. The
  implemented functions include precedence/parentheses, percentages, powers/roots,
  scientific notation, trigonometric/inverse/hyperbolic functions, logarithms, factorial,
  combinations/permutations, reviewed constants, explicit degree/radian state, and exact
  fraction/mixed-fraction display where representable.
- Statistics, matrices up to 10×10, 2D/3D vectors, polynomial roots through degree five,
  square linear systems up to six variables, numerical derivatives, Simpson integration,
  and bracketed bisection roots have real pure-Dart implementations with typed failures.
- Exact polynomial and unique linear-system actions use authenticated, structured
  `/api/v1/calculator/*` requests. The server accepts only bounded integer/rational
  coefficient arrays and variable names; it never parses arbitrary user Python or SymPy
  expressions. Basic expressions are never sent to the backend.
- Calculation history is an honest in-memory session history. It is not described as
  persistent. Arabic-Indic digits are normalized for expression and structured numeric
  input, and the full UI is localized in English and Arabic with locale-driven direction.
- Shared fixtures under `contracts/fixtures/calculator_conformance.json` run through both
  Dart and SymPy tests. No database schema change was required for this phase.

SymPy 1.14 is the only new backend runtime dependency. It is a maintained open-source BSD
project and provides exact polynomial/linear algebra that the Python standard library and
the existing dependencies do not. The decision and bounded input contract are recorded in
`docs/decisions/0002-bounded-sympy-calculator.md`.

## Phase 6 AI assistant architecture

The implemented assistant is a real provider-agnostic vertical slice; it never substitutes
a canned answer when a local model is absent:

- `AIProvider` is a backend protocol over structured system instructions, ordered chat
  messages, optional request-bound context, bounded generation settings, availability,
  response text, provider/model identity, and optional token counts.
- `OllamaAIProvider` is the first real local adapter. It checks the configured model through
  Ollama's local model-list endpoint and sends non-streaming chat requests only when the
  student asks a question. An optional backend-only OpenRouter adapter can use its
  free-model router after a private API key is configured. `UnavailableAIProvider`
  reports an honest unavailable state.
  The deterministic fake exists only below `services/api/tests` and cannot become a
  runtime fallback.
- PostgreSQL stores user-owned conversation sessions and ordered user/assistant messages.
  Queries include the authenticated user ID, system instructions remain backend-only, and
  provider/model metadata is stored only with assistant messages.
- Conversation purposes prepare real system behavior for general questions, concept
  explanations, summaries, practice questions, mistake explanations, step-by-step
  mathematics, and content analysis. User-supplied context is bounded, labeled as
  untrusted educational reference material, used for that generation only, and is not
  persisted as a separate message.
- The authenticated API provides capability discovery, cursor-paginated history, session
  creation/detail, message exchange, and message clearing. Invalid local-provider output
  and unavailability map to stable problem responses; a failed generation persists no
  fake user/assistant exchange.
- The localized Flutter assistant opens a general conversation directly from **New
  conversation**, without asking the student to choose a conversation type. Its welcome
  screen also accepts a question directly, while quick actions choose a matching purpose
  and send their prompt. The chat includes searchable history, loading/empty/error and
  unavailable states, request-bound pasted context, source previews and note saving,
  sending, response copy, and clear confirmation. The student interface displays only
  the da7hee7 identity, never provider or model details. English follows LTR and Arabic
  follows locale-driven RTL.
- Alembic migration `20260827_04_ai_conversations` creates the constrained conversation and
  message tables. Provider unit tests, PostgreSQL API/integration tests, Dart serialization
  tests, and English/Arabic widget tests cover the slice.

`httpx` is the only newly required backend runtime dependency. The standard library and
the existing ASGI test-only HTTP dependency do not provide a maintained asynchronous HTTP
client for a local Ollama server. It is open source, version-bounded in `pyproject.toml`,
and resolved in `uv.lock`. The decision and provider boundary are recorded in
`docs/decisions/0003-local-ollama-ai-provider.md`.

## Phase 7 educational RAG

The implemented retrieval slice connects published educational content to the existing
assistant without granting the model or clients direct filesystem access:

- `DocumentExtractor`, `Chunker`, `EmbeddingProvider`, `VectorRepository`, and
  `ContextBuilder` are replaceable boundaries. The initial extractor uses `pypdf`, the
  initial embedding adapter uses Ollama's local embedding API, and the initial vector
  repository uses PostgreSQL/pgvector exact cosine search.
- Admin-only routes enqueue every non-empty localized body and every validated,
  text-searchable PDF associated with a content item. Processing is idempotent for an
  unchanged source/version; forced processing creates a new ingestion and marks the old
  completed generation as superseded only after the replacement succeeds.
- `background_jobs` provides leases, bounded retries, and `FOR UPDATE SKIP LOCKED`
  claiming. `python -m app.workers.rag` is a separate local process; it never requires
  Redis, a hosted queue, or a paid service.
- Every ingestion records the source hash, locale, extractor/chunker versions, embedding
  provider/model/digest/dimensions, status, chunk count, and a safe error summary. Model
  identity is part of every retrieval query, so incompatible vector dimensions are not
  mixed.
- Student RAG scope is exactly one published subject or 1–10 published content items.
  Publication and hierarchy visibility are filtered in SQL before vector results become
  model context. Replaced/deleted PDFs cease to match through their current association.
- Retrieved context is relevance-thresholded, deduplicated, and bounded before it reaches
  `AIProvider`. Empty or weak retrieval returns `rag_context_insufficient`; unavailable
  embeddings return an honest 503. Neither path generates or persists a pretend answer.
- Assistant messages persist citation snapshots containing only real retrieved chunk and
  page references. Removing embeddings nulls the chunk link while retaining the source
  title/excerpt already shown with historical answers; citations are never synthesized.
- Mobile offers subject/content source selection, a direct “ask about this content” action,
  and localized citation display. Admin
  Web exposes processing, forced re-processing, deletion, current status, chunk counts,
  and ingestion errors in English and Arabic.

Alembic migration `20260905_05_educational_rag` creates the pgvector extension and the
ingestion, model, chunk, embedding, job, and citation tables. `pgvector` is an MIT-licensed
Python integration package and PostgreSQL extension; it is pinned in `uv.lock`. The
decision is recorded in `docs/decisions/0004-local-pgvector-rag.md`.

## Phase 8 Question Bank

The implemented Question Bank is a versioned, authorized vertical slice:

- Every question has stable subject/chapter/lesson classification and points to an
  immutable current revision containing difficulty, type, marks, grading data,
  localized prompt/explanation, and localized options.
- Supported types are multiple choice, true/false, numerical, and short answer. Both
  authoring payloads and student submissions are strictly validated for their type.
- Authenticated students can browse cursor-paginated published questions and filter by
  subject, chapter, lesson, difficulty, or type. Parent catalog publication is checked in
  SQL, so a question cannot remain visible through unpublished content.
- Student list/detail schemas never contain `correct_answer` or `explanation`. The server
  grades the submitted answer against the requested published revision, stores the
  user-owned practice attempt, and only then returns the correct answer and explanation.
- Short-answer revisions may define up to ten private rubric phrases for deterministic
  partial credit in practice submissions. The rubric stays in admin responses and is
  never included in student question payloads. Numerical revisions may carry a visible
  unit label; the answer value remains server-side until submission.
- Database admins have authorized create/read/update/delete and bounded JSON/CSV import
  endpoints. Updates append a revision; deletion archives a question once attempts exist,
  preserving historical grading. Phase 13 provides the Admin Web Question Bank editor
  and a real UTF-8 JSON/CSV file chooser for these APIs; unsupported spreadsheet formats
  are not presented as available.
- The bilingual mobile screen provides subject/chapter/difficulty/type filters,
  incremental pagination, and full-screen controls for all four question types. Choices
  remain neutral before grading, short answers are capped at 250 characters, and numeric
  entry accepts Arabic-Indic digits. The scientific calculator opens over a numerical
  question without discarding its draft. Graded feedback, explanations, saving to the
  personal workspace, and next-question navigation follow a real submission response.

Alembic migration `20260913_06_question_bank` creates the six Question Bank tables and
their constraints. PostgreSQL API tests cover authorization, answer-key secrecy,
pagination/filters, all four graders, revision history, imports, and catalog hierarchy.
Migration `20261127_19` adds the optional numerical unit and private short-answer
partial-credit rubric to immutable revisions.
The decision is recorded in `docs/decisions/0005-versioned-question-bank.md`.

## Phase 9 Quiz and Exam System

The implemented quiz slice composes published Question Bank revisions into secure,
versioned assessments:

- Authorized admin APIs create, edit, categorize, publish/unpublish, delete, and replace a
  quiz's ordered question set. Time limit, selected-question count, question/option
  randomization, passing percentage, and bilingual title/description are revisioned.
- Publishing freezes the exact question revisions used by future attempts. Editing appends
  a new quiz revision, while already-started and completed attempts retain their original
  composition and grading rules.
- Authenticated students browse cursor-paginated published quizzes, start or resume one
  active attempt per quiz, navigate between questions, and save or clear answers on the
  server. Attempt ordering is snapshotted so randomization remains stable after resume.
- The student quiz list uses the existing `/api/v1/quizzes` route with subject, title
  search (`q`), and `status` filters. `available` excludes quizzes the current student
  has submitted; `completed` returns that student's latest submitted attempt ID and
  percentage for result review. These fields are never derived from another account.
  `upcoming` returns published quizzes with a future revisioned `starts_at`
  timestamp. Admins can set or clear that time in the quiz editor; the server
  rejects early starts with `quiz_not_started` even if a client bypasses the UI.
- A pre-exam instructions screen requires acknowledgement before the server-backed
  start request. Network failures and cross-device active-attempt conflicts have
  separate user actions; the existing server deadline supplies the active timer.
- Active-attempt payloads contain neither correct answers, explanations, correctness, nor
  scores. Submission locks the attempt, validates every saved answer against its exact
  question revision, and calculates marks, percentage, passing state, and answer counts on
  the backend. Duplicate submissions are rejected.
- Backend UTC timestamps enforce the deadline. Expired attempts are finalized from the
  answers already saved on the server; client clocks and client-calculated scores are never
  trusted.
- The bilingual mobile flow includes an accessible countdown, question navigation,
  answered-state progress, explicit submission confirmation, result statistics, weak-topic
  guidance, and post-submission explanations. Phase 13 provides responsive Admin Web quiz
  curation with title search, subject/chapter and publication filters, question previews,
  real publish toggles, and the existing validated quiz editor.

Alembic migration `20260914_07_quiz_exam_system` creates the seven quiz and attempt tables.
Migration `20261127_18_quiz_start_schedule` adds the optional quiz start time.
PostgreSQL API and unit tests cover authorization, answer-key secrecy, versioned
publication, ownership, active-attempt uniqueness, duplicate submission, exact scoring,
passing thresholds, and deadline/time-spent behavior. The decision is recorded in
`docs/decisions/0006-versioned-timed-quizzes.md`.

## Phase 10 Student Study Planner

Authenticated students can create, edit, complete/reopen, and delete their own tasks.
Tasks have a due date, validated priority and estimated minutes, and optional published
subject/chapter associations. Daily, weekly, overdue, and completed views are paginated.
The planner dashboard shows pending tasks due today, overdue tasks, all-time completed
tasks, weekly completion progress, and measured weekly study time. Starting/stopping a
session uses server timestamps; estimated time is never presented as actual time. A
database constraint prevents simultaneous active sessions for one student. Deleting a
task retains completed study duration. Arabic and English UI follow the app locale and
RTL/LTR direction. The internal `StudyPlanSuggester` interface prepares for future AI
suggestions but does not expose an unfinished control or require an external provider.
OS-level local alerts are deferred pending per-platform permissions and scheduling tests;
Phase 14 adds in-app reminders without device notification permissions.

Alembic migration `20261016_09_study_planner` adds the two tables. PostgreSQL API and
pure scheduling tests cover ownership, catalog links, daily/weekly boundaries,
pagination, completion, interval clipping, and study-session timing. The design is
recorded in `docs/decisions/0008-private-study-planner.md`.

## Phase 11 Student Personal Workspace

The mobile workspace brings together saved books and summaries (existing favorites),
recently viewed content, private notes, PDF page bookmarks, saved published questions,
and recent calculator expressions. Notes can stand alone, attach to published educational
content, or anchor to a validated PDF page. Students can create, edit, delete, and search
their notes. Saved questions can be practiced without exposing answer keys before
submission. Bookmarks open their original PDF page. Lists are bounded and cursor-paginated;
content, note, and question lists support search. Every server query scopes private rows
to the authenticated user; unavailable published resources are excluded from saved lists.

Basic calculator expressions remain on-device and are never sent to the backend. Their
most recent 100 entries are stored in OS-backed secure storage under the current account
ID, so they can be revisited after restarting the app on that device. They do not sync
between devices. Migration `20261016_10_personal_workspace` adds `personal_notes` and
`saved_questions`; existing favorites, recent views, and page bookmarks are reused.
The design is recorded in `docs/decisions/0009-student-personal-workspace.md`.

## Phase 12 Student Progress Dashboard

`GET /api/v1/me/progress/dashboard` returns account-scoped overview counts, published
subject progress, seven UTC daily study buckets, the 10 most recent submitted quiz
results, and weak topics supported by at least three graded answers. It derives every
number from stored book-detail views, PDF page progress, lesson completions, practice
submissions, submitted quiz attempts/answers, finished study sessions, and persisted AI
assistant responses. Empty data returns real zeros; an average with no observations is
`null`, not a fabricated score. The weekly chart clips sessions at UTC day boundaries.
Subject progress is returned in pages (`subject_limit` 1–100, default 25, and
`subject_offset` 0–10000) with a total and next offset; mobile loads additional pages
only when requested. Quiz and weak-topic lists are capped at 10, and the week is fixed
at seven days.

Students can mark a published lesson complete or reopen it from the lesson screen;
`GET/PUT/DELETE /api/v1/me/lessons/{content_id}/completion` is idempotent and scoped to
the authenticated student. The dashboard is reached from the mobile home screen, with
English/Arabic labels and locale-driven LTR/RTL layout. The successful-calculation count
is recorded in account-scoped secure device storage, not sent to the API. Existing
pre-Phase-12 calculator history cannot reveal the complete prior usage total, so this
counter begins with this phase. Clearing the recent-expression list preserves the count.
Migration `20261016_11_student_progress` adds lesson completions and read indexes. The
follow-up migration `20261016_12_timestamp_constraints` aligns older activity timestamp
constraints with their existing ORM invariants without inventing historical times. The
cross-domain read-model choice and exact metric definitions are recorded in
`docs/decisions/0010-student-progress-read-model.md`.

## Phase 14 Internal Notification System

PostgreSQL stores administrator-defined student groups, scheduled campaigns, and
per-account inbox rows. The student app shows a paginated, Arabic/English notification
center with an unread badge, mark-one/all-read, and deletion. All inbox mutations are
scoped to the authenticated account; deleted rows stay hidden and cannot be recreated by
concurrent reads. The admin Web app can manage selected-student groups and create a
bilingual announcement, system message, or quiz reminder for all students or a group,
with a UTC-aware schedule and confirmation before cancelling a future campaign.

First publication of educational content or a quiz queues a transaction-bound campaign.
Due study tasks produce one idempotent reminder per task. Due campaigns and task
reminders are materialized when an authenticated student reads the inbox or unread count;
there is no always-running process and no claim of device Push delivery. A student
registered after a campaign's due time does not receive it. Group membership is evaluated
at inbox materialization time, so changing a group before a student next opens the inbox
can change whether that pending campaign is delivered. The stored inbox and service
boundary can later support an opt-in Push adapter without changing student API semantics.
Migration `20261030_14_notifications` and the design record
`docs/decisions/0012-internal-notifications.md` cover constraints and limitations.

## Phase 16 UI/UX Polish

`packages/design_system` is the single source for color palettes, typography hierarchy,
spacing (4/8/12/16/24/32/48), corner radii (14/20/26/30), elevation, and Material
component conventions. Both apps use its light and dark themes. Admin Web follows the
operating system; the student app saves a `light`, `dark`, or `system` choice and loads it
before its first Flutter frame. Surfaces, cards, inputs, buttons, dialogs, bottom sheets, navigation,
chips, and snackbars use these tokens. Existing feature-specific hero colors still use
semantic `ColorScheme` values so they retain contrast in both modes.
The student dark palette uses a `#0B132B` canvas, `#1E293B` cards, `#334155` borders,
cyan/turquoise accents and light text. Android's native launch background uses the dark
canvas on Android and iOS, and system status/navigation icons follow the effective theme.

The student app keeps five primary destinations visible on phones and puts Workspace
and Profile in a labeled More sheet; wider layouts use a full navigation rail. The
admin app uses a labeled, scrollable rail on wide screens and a selected-state drawer on
narrow screens. Shared `StudyStateView` presents localized loading, error/retry, and
empty states without changing the underlying data or authorization flow. Form and
action targets are at least 44–48 logical pixels; directional padding and locale-driven
layout remain intact. The design choice is recorded in
`docs/decisions/0013-shared-design-system.md` and covered by light/dark, RTL, text-scale,
navigation, and existing feature widget tests.

## Phase 18 Testing and Security Audit

The audit covers authentication, authorization, validation, file boundaries, SQL query
construction, error handling, Flutter session/navigation behavior, calculator edge cases,
AI/RAG isolation, and PostgreSQL schema consistency. Focused fixes add a per-process,
per-client limit to public auth endpoints (`AUTH_RATE_LIMIT_PER_MINUTE`, default 20),
reject oversized multipart PDF bodies before parsing completes, require Secure admin
refresh cookies in production, preserve mobile refresh credentials during temporary
network failures, and surface retry states in both clients. Migration `20261030_15`
normalizes the admin audit constraint name on databases where the earlier migration
generated a duplicate prefix.

Full results and the boundary between local-MVP protections and production hardening
are recorded in `docs/audits/phase-18-testing-security.md`. This is not a penetration
test or a claim that an untrusted public deployment is ready without edge controls.

## Original target directory structure

The tree below records the original target and includes directories that have not
been created. For the actual Phase 20 structure, use `docs/architecture.md` and
`docs/audits/phase-20-mvp-review.md`.

```text
student-learning-platform/
├── AGENTS.md
├── README.md
├── .editorconfig
├── .env.example
├── .gitignore
├── apps/
│   ├── mobile/
│   │   ├── lib/
│   │   │   ├── app/                 # bootstrap, routing, theme
│   │   │   ├── core/                # networking, errors, l10n, secure storage
│   │   │   └── features/
│   │   │       ├── auth/
│   │   │       ├── catalog/
│   │   │       ├── reader/
│   │   │       ├── calculator/
│   │   │       ├── assistant/
│   │   │       ├── questions/
│   │   │       ├── quizzes/
│   │   │       ├── planner/
│   │   │       ├── progress/
│   │   │       ├── notes/
│   │   │       └── profile/
│   │   ├── l10n/                    # app_en.arb, app_ar.arb
│   │   ├── test/
│   │   └── integration_test/
│   └── admin/
│       ├── lib/
│       │   ├── app/
│       │   ├── core/
│       │   └── features/            # implemented auth/content/management/notifications
│       ├── l10n/
│       └── test/
├── packages/
│   ├── design_system/               # shared Flutter theme, tokens, status views
│   ├── calculator_engine/           # pure Dart; no Flutter import
│   │   ├── lib/src/
│   │   │   ├── tokenizer/
│   │   │   ├── parser/
│   │   │   ├── evaluation/
│   │   │   ├── numeric/
│   │   │   └── specialized/
│   │   └── test/
│   └── api_client/                   # HTTP, auth refresh, DTOs, problem details
│       ├── lib/src/
│       └── test/
├── services/
│   └── api/
│       ├── app/
│       │   ├── main.py
│       │   ├── core/                # config, security, logging, errors
│       │   ├── db/                  # session, base metadata, transaction helpers
│       │   ├── shared/              # pagination and stable shared value objects
│       │   ├── providers/           # storage, AI, embedding, extraction interfaces
│       │   ├── modules/
│       │   │   ├── auth/
│       │   │   ├── users/
│       │   │   ├── catalog/
│       │   │   ├── library/
│       │   │   ├── assessments/
│       │   │   ├── planner/
│       │   │   ├── progress/
│       │   │   ├── calculator/
│       │   │   ├── ai/
│       │   │   ├── files/
│       │   │   └── admin/
│       │   └── workers/             # DB queue runner and ingestion handlers
│       ├── migrations/
│       ├── tests/
│       │   ├── unit/
│       │   ├── integration/
│       │   ├── api/
│       │   └── security/
│       └── pyproject.toml
├── contracts/
│   ├── openapi.json
│   └── fixtures/                    # shared JSON and calculator vectors
├── docs/
│   ├── decisions/                   # ADRs for material architecture changes
│   ├── api/
│   ├── data/
│   └── security/
├── infra/
│   ├── compose.yaml                 # PostgreSQL/pgvector; optional profiles
│   └── docker/
├── scripts/                         # repeatable developer commands
└── var/                             # ignored local runtime state
    ├── storage/
    │   ├── objects/
    │   ├── quarantine/
    │   └── tmp/
    └── models/
```

Within a Flutter feature, use `domain`, `data`, and `presentation` folders only when the
feature has code for those layers. Do not create empty ceremonial layers. Within a
backend module, add `router.py`, `schemas.py`, `service.py`, `repository.py`, `models.py`,
and `policies.py` only as responsibilities appear.

## Backend and API architecture

### Request flow

```text
FastAPI router
  -> Pydantic request validation
  -> authenticated principal + policy check
  -> application service / transaction boundary
  -> repository or provider interface
  -> PostgreSQL, local storage, SymPy, or local AI adapter
  -> explicit response schema
```

- Routes translate HTTP into application calls; they contain no grading, ownership, or
  storage logic.
- Services own use-case rules and transaction boundaries.
- Policies make role, ownership, publication, and visibility checks explicit.
- Repositories encapsulate queries but do not decide whether a caller is allowed.
- Providers isolate replaceable systems: file bytes, model inference, embeddings, PDF
  extraction, and time/ID generation in tests.
- Module imports point to public interfaces, never another module's repository internals.

### API module structure

All public endpoints use `/api/v1`. The `system`, `auth`, `users`, `catalog`, `files`,
favorites/recent history, PDF reading state, calculator, AI conversation, Question Bank,
quiz, planner, progress, and content-admin routes are implemented. Other route groups below are architectural
plans, not available features.

| Module | Example route groups | Responsibility |
|---|---|---|
| `auth` | `/auth/register`, `/auth/login`, `/auth/refresh`, `/auth/logout` | Local credentials, access/refresh lifecycle, session revocation. |
| `users` | `/users/me`, `/users` | Protected profile/locale updates and an admin-only paginated user list. |
| `catalog` | `/subjects`, `/chapters`, `/content` | Published subject hierarchy and localized content metadata. |
| `files` | `/files/{id}/content` | Authorized streaming downloads and HTTP byte ranges. |
| `library` | `/me/favorites`, `/me/recent-content`, `/me/notes`, `/me/bookmarks`, `/me/reading/{content_file_id}` | Private searchable/paginated saved content, notes, recent views, and PDF progress/bookmarks. |
| `assessments` | `/questions`, `/quizzes`, `/quiz-attempts` | Published Question Bank, practice grading, versioned quizzes, server-timed attempts, answer persistence, and backend result calculation. |
| `planner` | `/me/study-tasks`, `/me/study-sessions`, `/me/study-planner/dashboard` | Implemented private tasks, measured study sessions, and derived planner dashboard. |
| `progress` | `/me/progress/dashboard`, `/me/lessons/{id}/completion` | Private activity-derived overview, subject/weekly/quiz/weak-topic views, and lesson completion. |
| `calculator` | `/calculator/polynomials/solve`, `/calculator/linear-systems/solve` | Implemented authenticated, bounded exact SymPy operations; never basic expression evaluation. |
| `ai` | `/ai/capabilities`, `/ai/conversations`, `/ai/conversations/{id}/messages` | Implemented private sessions, bounded context injection, local-provider generation, and honest availability; retrieval/citations remain planned. |
| `admin` | `/admin/dashboard`, `/admin/users`, `/admin/subjects`, `/admin/categories`, `/admin/chapters`, `/admin/content`, `/admin/questions`, `/admin/quizzes`, `/admin/auth` | Database-derived overview, account and content/question/quiz curation, audit events, and Web session transport. |
| `system` | `/health/live`, `/health/ready` | Process and PostgreSQL health; AI provider availability is exposed by the authenticated AI module. |

Admin write routes call the same domain services used elsewhere; they are not a second
implementation of content or assessment rules.

### HTTP contract

- UTF-8 JSON is the default. Uploads use multipart; file bodies are streamed.
- Collection endpoints use cursor pagination with a server-enforced maximum size.
- Filters and sort keys are allow-listed. Unbounded list endpoints are forbidden.
- Success responses use explicit resource schemas. Collections use
  `{ "items": [...], "next_cursor": "..." }`; a universal nested `data` envelope is
  avoided because it adds little value.
- Errors use `application/problem+json` in the shape below:

```json
{
  "type": "https://local.invalid/problems/validation",
  "title": "Request validation failed",
  "status": 422,
  "code": "validation_error",
  "detail": "One or more fields are invalid.",
  "request_id": "...",
  "errors": [{"field": "email", "code": "invalid_format"}]
}
```

Production uses HTTPS. Local development may use HTTP only on loopback/private developer
networks. Local CORS permits explicit Flutter development origins, never `*` with
credentials. The mobile API base URL is supplied with `--dart-define`; common defaults
are `10.0.2.2` for the Android emulator and `localhost` for iOS simulator/desktop.

FastAPI's generated OpenAPI document is normalized and committed at
`contracts/openapi.json`. CI compares it to the server output. Dart DTOs remain small and
handwritten initially; shared fixtures and contract tests prevent drift. Code generation
can replace this only through an ADR when the contract becomes large enough to justify
the toolchain.

## Authentication architecture

The MVP uses first-party email/password accounts—no paid identity provider.

### Passwords and sessions

- Normalize email consistently and enforce uniqueness in PostgreSQL.
- Hash passwords with Argon2id. Store no reversible password material.
- Return a short-lived access JWT (target: 10–15 minutes). Its claims contain subject,
  session ID, roles, issued/expiry times, issuer, and audience—not profile data.
- Return a random opaque refresh token (target: 30 days). Store only its hash with a
  session/family record, rotate it on every use, and revoke the family on detected reuse.
- Logout revokes the current token family. A future explicit “logout all devices” route
  will revoke every family for the user.
- Authorization checks the current database status for sensitive/admin actions so a
  disabled account or revoked admin role does not remain privileged for the JWT lifetime.

### Client handling

- Mobile keeps the access token in memory and the refresh token in OS-backed secure
  storage. The shared API client performs a single-flight refresh so concurrent 401s do
  not race token rotation.
- Admin Web uses a Strict HttpOnly refresh cookie and an in-memory access token. Its
  cookie-backed login/refresh/logout routes validate `Origin`; production configuration
  must enable the Secure cookie flag and deploy the client/API behind HTTPS.
- The backend, never the UI, enforces roles, resource ownership, publication state, and
  source visibility.

Password recovery uses a backend-only SMTP sender. The mobile sign-in screen requests a
10-digit code by email, then submits it with a new password. The code expires after 15
minutes, is single-use, and is stored as a keyed hash. Requests have a 60-second
per-account cooldown and a five-per-hour limit; five incorrect attempts invalidate a
code. The request endpoint returns the same accepted response for existing and unknown
accounts. A successful reset changes the Argon2id hash and revokes every active session.
When SMTP is disabled, the endpoint honestly reports that email delivery is unavailable.
Configure `MAIL_PROVIDER=smtp`, `SMTP_HOST`, `SMTP_PORT`, `SMTP_SECURITY`,
`SMTP_FROM_EMAIL`, and (when the relay requires login) `SMTP_USERNAME` and
`SMTP_PASSWORD` in the ignored local `.env`; only use `SMTP_SECURITY=none` with a
loopback test server. Restart the API after changing the configuration.

## Database architecture

### Conventions

- PostgreSQL UUID primary keys generated by application code.
- `timestamptz` instants stored in UTC; client-local dates are formatted at the edge.
- `created_at` and `updated_at` where meaningful; immutable records have only creation
  time plus explicit revocation/completion fields.
- Foreign keys and database uniqueness/check constraints enforce invariants under
  concurrency.
- Stable relational fields stay relational. JSONB is limited to validated, type-specific
  payloads such as a student's submitted answer.
- Translation rows are unique by `(parent_id, locale)` and locales are initially `en`
  and `ar`.
- Published question revisions and quiz versions never change. Editing creates a new
  version, preserving historical grading.
- Curated resources have explicit draft/published/archived states. Blanket soft deletion
  is not used.

### Entities by domain

Identity, catalog/file/favorites/recent-view, PDF progress/page bookmarks, AI
conversation/message, RAG, Question Bank, and quiz rows are implemented by the Phase 2–4
and Phase 6–10 migrations. Remaining rows describe approved future schemas and do not imply
that those tables currently exist.

| Domain | Entity | Purpose and key relationships |
|---|---|---|
| Identity | `users` | Account, normalized email, password hash, status, preferred UI/content locales. |
| Identity | `roles` | Seeded role names (`student`, `admin`). |
| Identity | `user_roles` | Many-to-many `users` ↔ `roles`; unique pair. |
| Identity | `auth_sessions` | User device/session, refresh-token hash/family, expiry, rotation, and revocation. |
| Catalog | `subjects` | Stable subject identity, order, state. |
| Catalog | `subject_translations` | Localized subject name/description. |
| Catalog | `educational_categories` | Independent localized classification/filter with order and state. |
| Catalog | `educational_category_translations` | Localized category name/description. |
| Catalog | `chapters` | Ordered child of one subject. |
| Catalog | `chapter_translations` | Localized chapter name/description. |
| Catalog | `content_items` | A book, lesson, or summary linked to subject and optional chapter; publication metadata. |
| Catalog | `content_translations` | Localized title, description, and optional structured/Markdown body. |
| Files | `stored_files` | Immutable metadata: opaque key, MIME, bytes, SHA-256, state, optional PDF page count. |
| Files | `content_files` | Associates content with a file, locale, purpose (`primary_pdf` or `attachment`), and order. |
| Library | `favorites` | Unique user/content pair. |
| Library | `recent_content_views` | Unique user/content view counter and latest viewed time. |
| Library | `page_bookmarks` | Unique private user/content-file/page bookmark with creation time. |
| Library | `personal_notes` | Private user text, optionally anchored to content/file/page. |
| Library | `reading_progress` | One private user/content-file row with last and monotonic furthest page for resume and percentage. |
| Progress | `lesson_completions` | Unique private user/lesson completion event; only a published lesson can be marked. |
| Library | `reading_sessions` (planned) | Future append-oriented reading activity for real duration metrics. |
| Questions | `questions` | Stable question identity and subject/chapter classification. |
| Questions | `question_revisions` | Immutable version, type, difficulty, grading specification, author, state. |
| Questions | `question_revision_translations` | Localized prompt, explanation, and accessibility text. |
| Questions | `question_options` | Stable ordered options belonging to a question revision; correctness is never in student schemas. |
| Questions | `question_option_translations` | Localized option text. |
| Questions | `practice_question_attempts` | User-owned submitted answer, exact revision, server result, marks, and submission time. |
| Questions | `saved_questions` | Unique private user/question link, restricted to published questions in student views. |
| Quizzes | `quizzes` | Stable quiz identity. |
| Quizzes | `quiz_revisions` | Immutable composition settings, time limit, question count, randomization flags, pass rule, and version number. |
| Quizzes | `quiz_revision_translations` | Localized quiz title and description belonging to one revision. |
| Quizzes | `quiz_revision_questions` | Ordered exact question revision available to a quiz revision. |
| Quizzes | `quiz_attempts` | Private user + quiz/revision lifecycle, authoritative server timestamps, and finalized score statistics. |
| Quizzes | `quiz_attempt_questions` | Stable randomized question/option order snapshotted when the attempt starts. |
| Quizzes | `quiz_attempt_answers` | One validated answer per attempt question, with awarded marks and correctness written only at finalization. |
| Planner | `study_tasks` | Private user task optionally linked to a published subject/chapter, with due date, priority, estimate, and status. |
| Planner | `study_sessions` | Measured private study interval; its task link becomes null if the task is deleted. |
| AI | `ai_conversations` | User-owned session, purpose, title, and backend-only system instruction. |
| AI | `ai_messages` | Ordered user/assistant messages with assistant provider/model and optional token metadata. |
| AI | `ai_message_citations` | Generated message ↔ retrieved document chunk, page span, and display order. |
| RAG | `document_ingestions` | File extraction/indexing attempt, parser/model versions, status, and safe error summary. |
| RAG | `document_chunks` | File/ingestion text chunk, ordinal, page range, content hash, and authorization lineage. |
| RAG | `embedding_models` | Name/provider/dimension/version metadata for a compatible vector index. |
| RAG | `chunk_embeddings` | Unique chunk/model pgvector value used for exact cosine search. |
| Operations | `background_jobs` | Locally reliable ingestion jobs, attempts, lease, status, and deduplication key. |
| Operations | `admin_audit_events` | Append-only successful admin mutation, actor, route, target, request ID, and timestamp without request bodies or PII. |

The planner and progress dashboards derive values from stored tasks, sessions, quiz
attempts, and reading state. The admin overview also queries existing event tables.
Aggregate tables, if needed, must remain rebuildable caches rather than authoritative
data.

### Relationship map

```text
users ──< user_roles >── roles
users ──< auth_sessions

subjects ──< chapters
educational_categories ──< educational_category_translations
subjects/chapters/educational_categories ──< content_items ──< content_translations
content_items ──< content_files >── stored_files
users ──< favorites/recent_content_views >── content_items
users ──< page_bookmarks/reading_progress >── content_files
users ──< personal_notes >── content/files
users ──< saved_questions >── questions

subjects/chapters ──< questions ──< question_revisions
question_revisions ──< question_revision_translations
question_revisions ──< question_options ──< question_option_translations

quizzes ──< quiz_revisions ──< quiz_revision_translations
quiz_revisions ──< quiz_revision_questions >── question_revisions
users ──< quiz_attempts >── quiz_revisions
quiz_attempts ──< quiz_attempt_questions ──< quiz_attempt_answers

users ──< study_tasks ──< study_sessions
users ──< ai_conversations ──< ai_messages ──< ai_message_citations
content_items/content_translations/content_files ──< document_ingestions
stored_files ──< document_ingestions ──< document_chunks ──< chunk_embeddings
embedding_models ──< document_ingestions/chunk_embeddings
document_chunks ──< ai_message_citations
```

### Delete and retention behavior

- Published content, question revisions, quiz versions, and completed attempts are
  restricted from hard deletion; they are archived or retained for history.
- The assistant clear operation deletes one authenticated user's messages and their
  citations while retaining
  the named conversation. Deleting a user cascades that user's AI rows; a broader audited
  privacy/export/retention workflow remains required before production.
- User-owned notes and planner/session records require an explicit privacy workflow
  before production; normal task deletion retains measured session history.
- Phase 3 removes a file row and its local bytes only after its content reference count
  reaches zero. Phase 7 ingestions reference the current content-file association and a
  stored-file snapshot; replacement invalidates queued work and prevents stale vectors
  from retrieval. Orphan-byte cleanup remains governed by the file service.
- AI message and audit retention periods must be defined before production based on the
  target jurisdiction and student age group.

The first migrations should create only the domains in the active implementation slice.
The table list above is the target logical model, not permission to create unused tables.

## Local file and PDF architecture

`StorageProvider` defines streaming write, streaming read/range read, existence, and
delete operations. The first implementation is `LocalStorageProvider`; a later S3-style
adapter must be replaceable without changing content or library services.

Local storage layout:

```text
LOCAL_STORAGE_ROOT/
├── quarantine/          # validation in progress, never served
└── objects/
    └── ab/cd/<sha256>   # opaque content-addressed object, no user filename
```

Upload processing streams bytes, enforces size, computes SHA-256, checks signature/MIME,
parses PDF structure, and atomically promotes the object. The original display filename
lives only in database metadata. Protected bytes are always served through an authorized
route; the filesystem is never exposed as a public directory.

The file endpoint supports HTTP byte ranges, `ETag` based on content hash, and correct
content disposition. The current mobile reader performs one authenticated, bounded full
download before local rendering; direct range-backed rendering is a future optimization,
not an advertised offline mode. Reading progress references the content-file association
and page number. Scanned PDFs remain readable but are marked “text unavailable” until a
real OCR pipeline is implemented; search and RAG are not falsely advertised for them.

## Calculator architecture

The calculator has two independent execution paths:

```text
Flutter calculator UI
  -> feature controller/state
  -> packages/calculator_engine (pure Dart)
     -> tokenizer -> parser -> typed AST -> evaluator -> formatter

Explicit exact polynomial/linear action
  -> authenticated FastAPI /calculator/*
  -> bounded structured rational coefficients
  -> SymPy service
  -> structured result
```

The pure-Dart package handles normal calculator behavior offline. It owns explicit angle
units, numeric domains, precision, formatting, typed errors, and all ten registered modes.
It never uses dynamic `eval`. The presentation layer maps input to tested engine methods;
it does not reimplement mathematics. Only capability-registry modes render. Exact backend
requests are structured and bounded rather than arbitrary expression strings. The UI is
original and does not reuse Casio artwork, branding, physical layout, key arrangement, or
trade dress.

## AI provider and RAG architecture

### Provider abstraction

The backend owns AI orchestration:

```text
Flutter -> AI API -> AIService -> AIProvider
                            ├── OllamaProvider (local, real)
                            ├── ExternalProvider (future, backend-only)
                            └── DeterministicFakeProvider (tests only)
```

`AIProvider` accepts structured messages, bounded generation settings, backend system
instructions, and optional request-bound context. It returns structured text, optional
token counts, and provider/model identifiers. Timeouts and response-size limits are
backend configuration, and no provider-specific response crosses the API boundary.

When a local model is not configured or healthy, `/ai/capabilities` reports generation as
unavailable and generation requests fail clearly. Conversation history remains usable.
A canned “AI” answer is never a runtime fallback.

### Implemented RAG pipeline

The Phase 7 pipeline is:

```text
admin publishes authorized file
  -> background_jobs
  -> extract text with page provenance
  -> normalize without losing Arabic/English meaning
  -> deterministic chunking
  -> local multilingual embeddings
  -> PostgreSQL/pgvector

student question
  -> resolve caller and accessible sources
  -> embed query
  -> vector + metadata retrieval within that authorized set
  -> rerank/deduplicate
  -> build bounded context with chunk/page IDs
  -> AIProvider
  -> persist response + structured citations
```

Every chunk retains its authorized content/file lineage, ingestion version, page range,
and content hash. Retrieval
filters authorization before context construction, not after model generation. Embedding
records include a model/version/dimension identity; switching models creates a controlled
re-index, and incompatible vectors are never mixed.

The local baseline uses a configurable Ollama-compatible embedding endpoint and generation
endpoint. Model files are runtime assets, not Git content. Exact cosine search is used in
the initial local data volume; add an approximate pgvector index only after one fixed model
dimension and measured corpus size justify it. Selection and redistribution licenses must
be reviewed for each configured model. Exact arithmetic is delegated to the
calculator/SymPy path when possible. Citations are created only from retrieved chunk
records.

## Arabic, English, and RTL

UI localization uses Flutter's ARB/gen-l10n workflow:

```text
apps/mobile/l10n/app_en.arb
apps/mobile/l10n/app_ar.arb
apps/admin/l10n/app_en.arb
apps/admin/l10n/app_ar.arb
```

- `MaterialApp` locale controls direction automatically.
- Layout code uses `EdgeInsetsDirectional`, `AlignmentDirectional`, start/end border
  radii, and mirror-aware navigation icons.
- UI locale and preferred content locale are separate user settings.
- Content APIs choose an explicit requested locale, then an explicit documented fallback;
  they never return the wrong language silently.
- PostgreSQL stores instants in UTC. Flutter uses locale-aware date, time, number, and
  plural formatting.
- Calculator input normalizes Arabic-Indic and Eastern Arabic-Indic digits to its internal
  grammar while display formatting remains a user/locale decision.
- Golden and semantics tests cover representative Arabic RTL and English LTR screens,
  long translations, text scaling, and mixed-direction scientific notation.

## Testing strategy

### Backend

- `pytest` unit tests for application services, authorization policies, grading,
  ingestion stages, and provider adapters.
- API tests through FastAPI's ASGI test client for status codes, schemas, problem details,
  token lifecycle, pagination, and upload limits.
- Repository and migration tests against an isolated PostgreSQL/pgvector database; SQLite
  is not an acceptable test double.
- Security matrices proving cross-user isolation, student/admin separation, correct-answer
  secrecy, file authorization, path safety, refresh reuse detection, and RAG source
  filtering.
- Provider contract tests shared by local and future storage/AI/embedding implementations.

### Flutter and Dart

- Pure unit and table-driven tests for domain code and DTO serialization.
- Parser, evaluator, edge-case, property, and golden-vector tests for the calculator.
- Widget tests for loading, success, empty, error, offline, and permission-denied states.
- Golden/semantics tests in both locales and directions.
- Integration tests for login/refresh, content reading/resume, quiz submission, and private
  data isolation as those slices are implemented.

### Contract and end-to-end

- Normalize and compare FastAPI's OpenAPI output to `contracts/openapi.json`.
- Run shared request/response fixtures through Python and Dart serializers.
- Use shared calculator fixtures for operations implemented by both Dart and SymPy.
- Run smoke tests with real PostgreSQL, local filesystem storage, API, worker, and both
  client targets. AI tests use deterministic local adapters; an Ollama smoke profile is
  optional because model hardware varies.

Expected quality gates are Python formatting/lint/type checks, backend tests, migration
checks, Dart formatting, `flutter analyze`, Dart/Flutter tests, contract checks, and a
secret scan. Every completion report must say which gates were actually run.

## Local setup

### Prerequisites

- Git.
- PowerShell 7.
- Flutter stable with Dart 3.6 or newer.
- Android SDK plus JDK 17 for Android builds (Android Studio's bundled JBR is suitable);
  `ANDROID_HOME` and `JAVA_HOME` must point to existing installations.
- Python 3.12 and [uv](https://docs.astral.sh/uv/).
- Docker Desktop/Compose for the default PostgreSQL 16 + pgvector workflow.

No cloud account or paid subscription is required.

### Bootstrap and environment

From the repository root:

```powershell
Copy-Item .env.example .env
.\scripts\bootstrap.ps1
```

The bootstrap script installs the locked Python and Dart dependencies. It keeps package
caches under the ignored `.tools` directory and never writes application secrets into a
Flutter build. `.env.example` contains only local-development defaults:

```text
APP_ENV=development
APP_NAME=Student Learning API
APP_VERSION=0.1.0
LOG_LEVEL=INFO
API_V1_PREFIX=/api/v1
CORS_ORIGINS=[...explicit local origins...]
POSTGRES_DB=student_learning
POSTGRES_USER=student_app
POSTGRES_PASSWORD=student_dev_password
POSTGRES_PORT=5432
DATABASE_URL=postgresql+asyncpg://...@localhost:5432/student_learning
JWT_PRIVATE_KEY_PATH=.tools/keys/jwt-private.pem
JWT_PUBLIC_KEY_PATH=.tools/keys/jwt-public.pem
JWT_ISSUER=student-learning-api
JWT_AUDIENCE=student-learning-mobile
ACCESS_TOKEN_TTL_MINUTES=15
REFRESH_TOKEN_TTL_DAYS=30
LOCAL_STORAGE_ROOT=var/storage
MAX_PDF_UPLOAD_BYTES=26214400
MAX_AVATAR_UPLOAD_BYTES=5242880
MAX_ACTIVE_STUDENT_SESSIONS=2
MAX_PDF_PAGES=2000
ADMIN_REFRESH_COOKIE_NAME=student_admin_refresh
ADMIN_COOKIE_SECURE=false
AI_PROVIDER=disabled
OLLAMA_BASE_URL=http://127.0.0.1:11434
# OLLAMA_MODEL=replace-with-an-installed-local-model
AI_REQUEST_TIMEOUT_SECONDS=90
AI_HEALTH_TIMEOUT_SECONDS=3
AI_HISTORY_MESSAGE_LIMIT=40
AI_MAX_MESSAGES_PER_CONVERSATION=200
AI_MAX_OUTPUT_TOKENS=1024
AI_MAX_RESPONSE_CHARACTERS=16000
EMBEDDING_PROVIDER=disabled
# OLLAMA_EMBEDDING_MODEL=replace-with-an-installed-local-embedding-model
EMBEDDING_REQUEST_TIMEOUT_SECONDS=90
EMBEDDING_HEALTH_TIMEOUT_SECONDS=3
RAG_EMBEDDING_BATCH_SIZE=16
RAG_CHUNK_SIZE_CHARACTERS=1200
RAG_CHUNK_OVERLAP_CHARACTERS=200
RAG_RETRIEVAL_TOP_K=6
RAG_MINIMUM_SIMILARITY=0.25
RAG_MAX_CONTEXT_CHARACTERS=9000
RAG_WORKER_POLL_SECONDS=2
RAG_WORKER_LEASE_SECONDS=300
RAG_WORKER_MAX_ATTEMPTS=3
RAG_WORKER_RETRY_DELAY_SECONDS=15
```

`.env` and `.tools/keys` are ignored. Bootstrap creates a local Ed25519 development key
pair when none exists; private signing key material is never compiled into Flutter. Do not
reuse development keys in another environment. On a workspace inside OneDrive, keep
future large PDFs and model files in a nonsynchronized runtime location to avoid file
locking and unnecessary synchronization.

### Start PostgreSQL and the API

Start the database:

```powershell
.\scripts\start-db.ps1
```

When Docker is installed, this starts `infra/compose.yaml` and waits for its health check.
For a workspace that already has PostgreSQL binaries extracted below
`.tools/postgresql/pgsql`, the script can use the ignored portable local fallback for
Phases 1–6. Phase 7 migrations require the PostgreSQL server itself to have the `vector`
extension installed; the current plain portable bundle does not include it. Use the
provided `pgvector/pgvector:pg16` Compose service or install the extension into that exact
PostgreSQL distribution before migrating. The repository does not commit or silently
download database binaries. The command is safe to repeat: it connects to an existing
configured database instead of trying to recreate it.

Run the API in a second terminal:

```powershell
.\scripts\dev-backend.ps1 -SkipDatabase
```

`dev-backend.ps1` applies Alembic migrations before starting Uvicorn. To apply only the
migrations, run `./scripts/migrate.ps1` from PowerShell.

Useful local URLs:

- Liveness: `http://127.0.0.1:8000/api/v1/health/live`
- PostgreSQL readiness: `http://127.0.0.1:8000/api/v1/health/ready`
- Development OpenAPI UI: `http://127.0.0.1:8000/docs`

Implemented authentication/content route groups:

| Method | Route | Access |
|---|---|---|
| `POST` | `/api/v1/auth/register` | Public; creates a student and signs in. |
| `POST` | `/api/v1/auth/login` | Public. |
| `POST` | `/api/v1/auth/refresh` | Public transport; requires a valid opaque refresh token. |
| `POST` | `/api/v1/auth/logout` | Bearer access token; revokes its token family. |
| `GET` / `PATCH` | `/api/v1/users/me` | Authenticated user. |
| `GET` | `/api/v1/users?limit=25&cursor=...` | Current database `admin` role only. |
| `GET` | `/api/v1/admin/dashboard` | Current database `admin` role only; persisted inventory, seven UTC days of activity, and bounded audit events. |
| `GET` / `POST` | `/api/v1/admin/users` | Admin-only account search/filter/page and validated creation. |
| `GET` / `PATCH` / `DELETE` | `/api/v1/admin/users/{id}` | Admin-only account detail, role/status/locale update, or protected deletion. |
| `POST` | `/api/v1/admin/auth/login` | Allowed Admin Web origin and database `admin` role; sets HttpOnly refresh cookie. |
| `POST` | `/api/v1/admin/auth/refresh` | Allowed Admin Web origin and valid refresh cookie. |
| `POST` | `/api/v1/admin/auth/logout` | Admin bearer token plus allowed origin; revokes session and clears cookie. |
| `GET` | `/api/v1/subjects`, `/api/v1/categories` | Authenticated student/admin; published localized rows, cursor-paginated. |
| `GET` | `/api/v1/subjects/{id}`, `/api/v1/subjects/{id}/chapters`, `/api/v1/chapters/{id}/lessons` | Authenticated; published hierarchy only. |
| `GET` | `/api/v1/content`, `/api/v1/content/{id}` | Authenticated; localized published search/filter/detail; detail records a view. |
| `GET` / `PUT` / `DELETE` | `/api/v1/me/favorites...` | Current user's book/summary favorites only. |
| `GET` | `/api/v1/me/recent-content` | Current user's bounded recent content. |
| `POST` / `GET` / `PUT` / `DELETE` | `/api/v1/me/notes...` | Current user's searchable notes, with optional validated content/PDF-page attachment. |
| `GET` | `/api/v1/me/bookmarks` | Current user's cursor-paginated visible PDF bookmarks. |
| `GET` / `PUT` / `DELETE` | `/api/v1/me/saved-questions...` | Current user's saved published questions; answer keys remain hidden until practice submission. |
| CRUD | `/api/v1/admin/subjects`, `/categories`, `/chapters`, `/content` | Database `admin` role only. Deletes archive curated rows. |
| `POST` / `PUT` / `DELETE` | `/api/v1/admin/content/{id}/files...` | Admin-only validated PDF upload/replace/delete. |
| `GET` | `/api/v1/files/{file_id}/content` | Authenticated authorized streaming response with byte-range support. |
| `GET` / `PUT` | `/api/v1/me/reading/{content_file_id}/progress` | Current user's authorized PDF resume position and furthest-page percentage. |
| `GET` | `/api/v1/me/reading/{content_file_id}/bookmarks` | Current user's page bookmarks for an authorized PDF. |
| `PUT` / `DELETE` | `/api/v1/me/reading/{content_file_id}/bookmarks/{page}` | Idempotently add or remove a bounded page bookmark. |
| `GET` | `/api/v1/ai/capabilities` | Authenticated; reports the configured provider/model's real availability. |
| `POST` / `GET` | `/api/v1/ai/conversations` | Authenticated; create or cursor-page the current user's sessions. |
| `GET` | `/api/v1/ai/conversations/{conversation_id}` | Authenticated owner only; returns ordered messages. |
| `POST` | `/api/v1/ai/conversations/{conversation_id}/messages` | Authenticated owner only; generates and atomically persists one exchange. |
| `DELETE` | `/api/v1/ai/conversations/{conversation_id}/messages` | Authenticated owner only; clears messages but retains the session. |
| `POST` | `/api/v1/ai/conversations/{conversation_id}/messages` with `rag_scope` | Authenticated owner; retrieves only published selected content/subject and returns persisted citations. |
| `GET` | `/api/v1/admin/rag/content/{content_id}` | Current database `admin` role only; latest bounded processing history and errors. |
| `POST` | `/api/v1/admin/rag/content/{content_id}/ingestions` | Admin-only; enqueue normal or forced processing. |
| `DELETE` | `/api/v1/admin/rag/content/{content_id}` | Admin-only; remove queued jobs, chunks, and embeddings for the content. |
| `GET` | `/api/v1/questions` and `/api/v1/questions/{id}` | Authenticated; published localized questions, filters, and cursor pagination without answer keys. |
| `POST` | `/api/v1/questions/{id}/submissions` | Authenticated; server-validates and grades one revision, persists the user's attempt, then releases feedback. |
| CRUD | `/api/v1/admin/questions` | Current database `admin` role only; immutable revision creation and safe archival deletion. |
| `POST` | `/api/v1/admin/questions/import` | Admin-only bounded JSON/CSV structured import. |
| `POST` | `/api/v1/auth/password-reset/request` | Public; generic 202 response, sends one-use code to an active account when SMTP is configured. |
| `POST` | `/api/v1/auth/password-reset/confirm` | Public; validates code and new password, then revokes all sessions. |

The API validates configuration at startup. Readiness remains unavailable until a real
PostgreSQL connection succeeds.

### Optional local AI generation and educational retrieval

Phase 6 needs no AI process to start: `AI_PROVIDER=disabled` is the safe default, and the
mobile assistant reports generation as unavailable while conversation history remains
real. To enable local generation, install Ollama for the development machine, install a
model whose license and hardware needs you have reviewed, then set these values in the
backend-only `.env`:

```text
AI_PROVIDER=ollama
OLLAMA_BASE_URL=http://127.0.0.1:11434
OLLAMA_MODEL=<exact installed model name>
EMBEDDING_PROVIDER=ollama
OLLAMA_EMBEDDING_MODEL=<exact installed embedding model name>
```

Restart the API and start the ingestion worker in another terminal:

```powershell
.\scripts\dev-worker.ps1 -SkipDatabase
```

`GET /api/v1/ai/capabilities` must report both `available: true` and
`rag_available: true` before generation with educational sources is enabled. Use Admin
Web's “Manage AI search” action to enqueue content; the API and worker must run together
until its status is completed. `-Once` processes at most one available job for diagnostics.
The backend calls Ollama locally; Flutter receives no provider key, base URL, or privileged
configuration. Ollama/model installation and a hardware-specific live benchmark are not
performed by bootstrap or the mandatory test suite. Automated providers are deterministic
test-only fakes and mock HTTP transports; persistence, vector retrieval, permissions, and
worker claims are tested against PostgreSQL/pgvector.

### Optional OpenRouter generation

To use a hosted provider instead of local generation, create an OpenRouter API key,
store it only in the ignored backend `.env`, and set:

```text
AI_PROVIDER=openrouter
OPENROUTER_MODEL=openrouter/free
OPENROUTER_API_KEY=<private key>
```

Restart the API, then check `/api/v1/ai/capabilities`. The `openrouter/free` route
uses free models but has account and provider rate limits; it is optional and not
required for the local MVP. The backend sends the selected conversation messages
and any supplied educational/RAG context to OpenRouter and its routed model provider.
Do not enable this path for private student material without reviewing those data
flows and the selected model's policies. Embeddings and document ingestion remain
separate: OpenRouter generation alone does not make RAG available. See
`docs/decisions/0014-optional-openrouter-generation.md`.

### Flutter mobile

```powershell
Set-Location apps/mobile
flutter run --dart-define=API_BASE_URL=http://127.0.0.1:8000/api/v1
```

For a physical USB-connected phone, run `adb reverse tcp:8000 tcp:8000`, then use
`--dart-define=API_BASE_URL=http://127.0.0.1:8000/api/v1` and select the device ID
with `flutter run -d`. Reapply the reverse mapping after reconnecting. A phone using
LAN access instead needs an explicit LAN address and matching backend bind/firewall
configuration. Do not
compile a developer LAN address into a production build. For Flutter Web on port 8080,
both `localhost` and `127.0.0.1` origins are included in the safe development example.

### Flutter Web admin

Register a normal account through the mobile/API first, then grant that existing local
development user the admin role:

```powershell
.\scripts\grant-admin.ps1 -Email admin@example.com
```

Start the admin application in a third terminal. The script deliberately uses the
allow-listed `http://127.0.0.1:8080` origin required by the cookie endpoints:

```powershell
.\scripts\dev-admin.ps1
```

Open `http://127.0.0.1:8080` and sign in with that account. The grant helper is disabled
when `APP_ENV=production`; production role assignment requires an audited workflow.

The responsive admin workspace has an overview and separate sections for students,
admins, subjects, categories, chapters, lessons, books, summaries, files, questions,
quizzes, and AI sources. Lists use server-side search/filtering and cursor pagination.
The current web shell places its navigation on the right in Arabic, switches to an RTL
drawer and quick navigation bar below 960 px, and offers a live light/dark switch and
Arabic/English controls. The PDF workspace keeps its editor beside the curriculum on
wide screens and opens it in a bottom sheet on smaller screens. The account list omits
student email addresses; an administrator can inspect a student's real active devices
and revoke all sessions after confirmation. The PWA manifest and project icon are in
`apps/admin/web/manifest.webmanifest` and `apps/admin/web/icons/`; a production host must
serve the build over HTTPS for browser installation and secure admin cookies.
Create/edit forms validate inputs; publishing, archival, deletion, file replacement,
and AI-source removal/reprocessing require confirmation where destructive. Account
deletion is permanent and can be rejected when referenced by curated content; disabling
an account is the safer access-removal action. The overview counts persisted rows and
events only: “active students” means a student with a recorded session or activity in
the previous 30 days, while daily reading activity counts the latest stored content-view
record per student/content pair, not every page turn. AI usage counts persisted assistant
responses. Recent admin activity records actor/route/target IDs, not request bodies,
passwords, or email addresses.
The four overview cards report active students, submitted quiz attempts, hours from
completed study sessions, and distinct published content with completed document
ingestion. The weekly chart uses actual completed study-session seconds and submitted
quiz attempts. No demo numbers are displayed.

### Tests

With PostgreSQL/pgvector available, run every current-phase quality gate from the repository root:

```powershell
.\scripts\check.ps1
```

Use `-SkipDatabase` only when the database was already started. The script fails fast and
runs Alembic migration/drift checks, Ruff formatting/lint, mypy, backend tests against an
isolated migrated PostgreSQL test database, calculator-engine analysis/tests, API-client
analysis/tests, mobile and admin Flutter analysis/widget tests, and a Flutter Web admin
release build. The backend suite also compares generated OpenAPI to the committed contract
snapshot.

## Implementation sequence

No major feature should be built horizontally across many unfinished modules. Implement
and verify vertical slices in this order:

1. **Complete — project foundation:** manifests and lockfiles, formatting/lint/type
   checks, local PostgreSQL, configuration validation, real health endpoints, typed API
   client, bilingual Flutter shell, OpenAPI snapshot, and test harnesses. The migration
   harness begins with the first application schema rather than an empty migration.
2. **Complete — student authentication and user management:** Argon2id credentials,
   student/admin roles, Ed25519 JWT access tokens, rotating refresh families, protected
   profiles/admin listing, secure mobile persistence, bilingual UI, and isolation tests.
3. **Complete — catalog and local file delivery:** bilingual admin CRUD/publication,
   student browse/search/filter/favorites/recent views, validated content-addressed local
   PDFs, secure range reads, and Admin Web cookie transport.
4. **Complete — PDF reader and reading state:** authenticated local rendering, page
   navigation/zoom/conditional text search, last-page resume, furthest-page percentage,
   and private page bookmarks. Notes and offline downloads remain future work.
5. **Complete — advanced scientific calculator:** ten capability-registry modes, exact
   rationals and complex arithmetic, bounded specialized solvers, original bilingual UI,
   session history, and structured authenticated SymPy polynomial/linear endpoints.
6. **Complete — AI assistant architecture:** provider-agnostic backend orchestration,
   optional local Ollama generation, honest capability discovery, private PostgreSQL
   conversations, purpose/system/context behavior, typed client, and bilingual chat UI.
7. **Complete — educational RAG:** versioned ingestion jobs, safe PDF/body extraction,
   deterministic chunking, replaceable local embeddings/vector store, publication-filtered
   retrieval, bounded context, real citations, and bilingual student/admin controls.
8. **Complete — Question Bank:** immutable revisions, admin CRUD/import APIs, protected
   browsing/filtering, four answer types, server-side grading, practice attempts, answer-key
   secrecy, and bilingual student UI and admin Web management.
9. **Complete — quizzes and exams:** immutable quiz composition, authorized admin APIs,
   timed/resumable attempts, stable randomization, server-only scores, duplicate-submission
   protection, result statistics, weak topics, mistake review, and bilingual student UI.
10. **Complete — student study planner:** private tasks, daily/weekly/overdue/completed
    views, measured sessions, and a derived planner dashboard. Cross-feature progress
    analytics remain future work.
11. **Complete — student personal workspace:** private notes, saved questions, PDF
    bookmarks, favorites, recent views, and device-local account-scoped calculator history.
12. **Complete — student progress dashboard:** private stored-activity metrics, lesson
    completion, subject/weekly/quiz views, evidence-based weak topics, and a local
    calculator counter.
13. **Complete — admin dashboard:** responsive bilingual Web management, admin-only
    account/catalog/assessment/AI-source workflows, server-paginated search and filters,
    real activity metrics, and transaction-bound audit events.
14. Production-readiness hardening: privacy/retention, recovery, backups, observability,
   deployment, abuse controls, and accessibility review.

The admin workflow for a capability is part of that capability's slice, not a disconnected
dashboard shell.

## Risks and open architectural problems

| Risk | Impact | Mitigation / decision point |
|---|---|---|
| Local LLM hardware varies widely | AI generation may be slow or unavailable on some developer/student machines. | Capability discovery, timeouts, small reviewed models, retrieval-only mode; do not fake output. Benchmark before choosing the default model. |
| Arabic/English embedding quality | Weak Arabic retrieval can make RAG misleading. | Build a bilingual evaluation set, benchmark candidate local models, retain page provenance, and ship search/generation only after quality thresholds are defined. |
| Scanned/malformed PDFs | Text search and RAG cannot work from image-only documents without OCR. | Detect and label text availability. Add an open-source OCR pipeline later as a real, separately tested capability. |
| Scientific-calculator scope | fx-991-class behavior is large and numerical edge cases are easy to mishandle. | Capability registry, formal per-mode specifications, conformance/property tests, phased release, and no inactive fake keys. |
| Calculator intellectual property | Copying branding/layout could create legal and product-design risk. | Original visual system and interaction model; use mathematical specifications only. Obtain legal review before commercial release. |
| Refresh-token complexity | Rotation races or insecure web storage can compromise sessions. | Single-flight client refresh, hashed token families, reuse tests, HttpOnly web refresh cookie, explicit CSRF/origin controls. |
| Public authentication abuse | Registration/login can be brute-forced or spammed if this local build is exposed publicly. | Phase 18 adds a per-process client limit and per-account reset-code throttling already exists. Keep local binds private; add shared edge/database rate limits, audit events, and account abuse controls before public deployment. |
| Question edits after attempts | Historical scores can become unreproducible. | Immutable question revisions and quiz versions; attempts point to the exact published version. |
| File authorization and deduplication | A shared physical object could be exposed through the wrong association. | Authorize via database resource associations on every read; never authorize by storage key/hash. |
| Database-backed job throughput | Polling jobs will eventually have scaling limits. | Adequate for local MVP; use leases and `SKIP LOCKED`. Extract behind an interface only when measured load justifies a broker. |
| pgvector availability on Windows | A plain portable PostgreSQL bundle cannot apply the Phase 7 migration without the server extension. | Prefer the pinned Compose image. A native Windows install must build/install pgvector into the same PostgreSQL distribution before migration. Never fall back silently to arrays or fake retrieval. |
| pgvector model dimension changes | Replacing embeddings can invalidate or mix results. | Store and query one exact provider/model/version/dimension identity, require explicit reprocessing, and add dimension-specific indexes only with a measured migration plan. |
| Offline synchronization | Notes/progress can conflict or duplicate when queued. | Keep v1 online-first except explicit downloads/calculator. Add client mutation IDs and documented per-entity conflict rules before advertising offline writes. |
| Password-reset mail delivery | SMTP misconfiguration or relay outages can prevent recovery. | Validate credentials and delivery before launch; use a durable mail queue and stronger per-address/IP abuse controls before public exposure. |
| Student privacy and minors | AI conversations, activity, and analytics may be sensitive and regulated. | Minimize collected data; define retention/deletion, consent, audit, and jurisdictional requirements before production. |
| Untrusted RAG content and prompt injection | A document can contain instructions that try to override assistant behavior or leak unrelated context. | Treat retrieved text as quoted data, constrain tools, isolate source permissions before retrieval, test adversarial documents, and display verifiable citations. |
| Hostile or pathological PDFs | Parsers can consume excessive resources or encounter malicious structures. | Enforce byte/page/time limits, process ingestion in a constrained worker, keep parsers patched, and consider sandboxing before accepting untrusted public uploads. |
| Mobile PDF memory use | The Phase 4 reader buffers one authorized PDF before rendering, so large documents increase startup time and memory pressure. | Server upload limits and a 50 MiB client ceiling bound exposure. Keep the viewer adapter/API IDs stable and evaluate authenticated range-backed rendering with measured devices before raising limits. |
| Files/models in OneDrive workspace | Sync can lock large files, duplicate storage, or degrade performance. | Keep storage/model roots configurable and use a nonsynchronized local path for serious development datasets. |

## Architecture change process

`AGENTS.md` contains binding development rules. This README is the architecture baseline.
A material change—database replacement, new state-management library, microservice split,
hosted provider, authentication transport, code generator, or storage strategy—requires a
short ADR under `docs/decisions` describing context, decision, alternatives, consequences,
and rollback/migration considerations.

Phase 14 added internal notifications, Phase 16 polished both clients, and Phase 18
audited and hardened existing behavior. Production-readiness work remains a separate
deployment, privacy, and operations phase.
