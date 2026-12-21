# Project Development Rules

This is the authoritative repository guidance for humans and coding agents. The older
`AGENTS.md.txt` is retained as the original project brief; if it conflicts with this
file, this file and the architecture recorded in `README.md` take precedence.

## 1. Current phase

The repository has completed a **Phase 20: Production-Ready MVP Review** of the
implemented local MVP. The feature matrix, passed checks, and remaining public
deployment gates are documented in `docs/audits/phase-20-mvp-review.md`; this is not
a production certification. The repository has implemented **Phase 19: Performance
Optimization**. Focused repository and Flutter admin optimizations, measurements,
and hardware/data limitations are documented in
`docs/audits/phase-19-performance.md`. An optional backend-only OpenRouter
generation adapter was added after the user explicitly requested an external AI
provider; it remains disabled without a private key. The repository has completed
**Phase 18: Full Testing and Security Audit** on top of
Phase 16 and Phase 14. Phases 15 and 17 have not been requested or implemented. The Phase 1
foundation, Phase 2 identity slice, Phase 3 localized catalog/admin/file system, Phase 4
protected reader state, Phase 5 calculator, and Phase 6 user-owned AI conversations with
an optional local Ollama-compatible provider are implemented. Phase 7 adds authorized
document ingestion, replaceable embeddings/vector search, bounded educational context,
and persisted citations. Phase 8 adds immutable question revisions, authorized admin
CRUD/import APIs, protected student browsing, server-side practice grading, and a bilingual
mobile interface; Phase 13 supplies its Flutter Web admin panel. Phase 9 adds
immutable quiz revisions, authorized admin APIs, server-timed resumable attempts,
server-side scoring and result statistics, weak-topic review, and a bilingual student
flow; Phase 13 supplies its Flutter Web admin panel. Phase 10 adds private
study tasks, measured study sessions, daily/weekly views, and a derived planner dashboard.
Phase 11 adds private notes, saved questions, aggregate PDF bookmarks, searchable/paginated
saved content and recent views, and per-account on-device calculator history.
Phase 12 adds user-owned lesson completions and a cross-feature progress read model
derived only from stored events, with a device-local calculator usage count.
Phase 13 adds a responsive, bilingual Flutter Web administration workspace with
account/catalog/file/question/quiz/AI-source workflows, a stored-data-only dashboard,
and transaction-bound audit events. Its lists use backend search/filter/pagination.
Phase 14 adds private in-app notifications, idempotent study/content/quiz reminders,
admin-scheduled bilingual campaigns, selected-student groups, and a replaceable delivery
boundary. It does not implement OS Push or local device alerts.
Phase 16 introduces a shared Flutter design system for both applications, system-driven
light/dark themes, adaptive navigation, and reusable loading/empty/error presentation.
Its tokens and conventions are documented in `docs/decisions/0013-shared-design-system.md`.
Phase 18 adds bounded public-auth requests, early multipart PDF body limits, secure-cookie
production validation, offline-safe session restoration, and an Alembic constraint-name
repair. The test matrix, review evidence, and remaining production risks are documented
in `docs/audits/phase-18-testing-security.md`; the audit is not a production certification.
Do not add external AI providers, OCR, offline downloads, or other major product
features until their vertical slice is explicitly requested. Existing UI and endpoints
must continue to report real state rather than pretending an unfinished capability works.

The target is a locally runnable educational platform with no required paid service.

## 2. Non-negotiable constraints

- Use Flutter and Dart for the student mobile app.
- Use Python and FastAPI for the backend.
- Use PostgreSQL as the only application database.
- Prefer free, open-source, locally runnable components.
- Never require a paid API, hosted database, hosted authentication, or hosted storage
  for the first release.
- Keep every secret and privileged operation on the backend. Flutter builds must not
  contain database credentials, signing secrets, or private AI provider keys.
- Keep the design modular, testable, accessible, Arabic/English aware, and capable of
  correct RTL/LTR layout.
- Do not add a UI control, route, statistic, AI response, or calculator operation that
  is not backed by real, testable behavior.
- Do not copy Casio branding, industrial design, screen layout, assets, key legends, or
  trade dress. Functional inspiration does not permit visual imitation.

## 3. Architectural baseline

Use a monorepo with these top-level boundaries:

- `apps/mobile`: Flutter student application.
- `apps/admin`: separate Flutter Web admin application.
- `packages/calculator_engine`: pure Dart calculator parser and evaluation engine;
  it must not import Flutter.
- `packages/api_client`: shared typed HTTP primitives and DTO mapping for Dart clients.
- `services/api`: FastAPI modular monolith, migration code, and background worker.
- `contracts`: committed OpenAPI snapshots and cross-client fixtures.
- `infra`: local containers and environment templates.
- `docs`: architecture decision records and supporting documentation.
- `var`: ignored runtime data such as local uploads; never source code.

Do not split the backend into networked microservices during the MVP. Modules must have
clear internal boundaries so they can be extracted later only if evidence justifies it.

The canonical backend call path is:

```text
router -> request schema -> application service -> repository/provider -> database/system
```

Routers must not contain business rules or directly issue SQL. Services must not depend
on FastAPI request objects. Repositories must not decide authorization.

## 4. Backend module rules

Organize `services/api/app/modules` by business domain:

```text
auth, users, catalog, library, assessments, planner, progress,
calculator, ai, files, admin
```

Each module may expose `router.py`, `schemas.py`, `service.py`, `repository.py`,
`models.py`, `policies.py`, and module-specific tests as needed. Do not create all files
preemptively; add them when the module needs them.

Shared technical facilities belong in `app/core`, `app/db`, `app/providers`, and
`app/shared`. A module may import shared facilities and explicitly public interfaces from
another module, but must not reach into another module's repository or private models.

Use:

- SQLAlchemy 2.x-style mappings and sessions.
- Alembic for every schema change.
- Pydantic schemas at API boundaries.
- Type hints on public Python interfaces.
- UTC-aware timestamps.
- Database constraints for invariants that must survive concurrent requests.
- A database-backed worker queue for long PDF/RAG jobs in the local MVP; do not add
  Redis or a hosted queue without a demonstrated need.

Do not use SQLite as a substitute in integration tests. PostgreSQL-specific behavior,
including pgvector and transactional locking, must be tested against PostgreSQL.

## 5. Flutter rules

Organize each application feature-first. A feature may contain:

```text
domain/        entities, repository contracts, use cases
data/          API/local DTOs and repository implementations
presentation/  state, screens, and widgets
```

Use dependency injection at composition roots. Business/domain code must not import
widgets. Keep networking behind repositories. Use one state-management approach across
the app; the baseline choice is Riverpod unless an architecture decision record changes
it. Use `package:http` through the shared API client unless a proven requirement needs a
larger networking dependency.

Use `packages/design_system` for both Flutter app themes and recurring visual tokens.
Prefer semantic `ColorScheme` colors, `StudySpace`/`StudyRadius`/`StudyElevation`, and
`StudyStateView` for new UI rather than unrelated hard-coded styles. Both apps follow
system light/dark mode; feature-specific colors must remain legible in both modes.
Keep adaptive navigation and touch/keyboard targets accessible at enlarged text sizes.

Persist mobile refresh credentials only with OS-backed secure storage. Keep access
tokens in memory. Never log tokens or sensitive AI conversation content.

Offline behavior is opt-in per feature. Do not describe a feature as offline-capable
until conflict behavior, retry/idempotency, and tests exist.

## 6. API contract

- Prefix public endpoints with `/api/v1`.
- Exchange UTF-8 JSON unless streaming or uploading a file.
- Use documented pagination and bounded page sizes for collections.
- Return RFC 9457-style problem details with a stable machine-readable `code`.
- Propagate or create a request ID and return it in errors.
- Treat FastAPI's OpenAPI document as the server contract; commit a normalized snapshot
  under `contracts/` and fail contract checks when it changes unintentionally.
- Use `Authorization: Bearer <access-token>` for mobile API calls.
- Stream file responses and support byte ranges where the PDF reader needs them.
- Use idempotency keys/client mutation IDs for retryable writes that can be queued
  offline.

Do not silently change response fields. Update server tests, the OpenAPI snapshot, the
Dart API client, and client tests together.

## 7. Authentication and authorization

Authentication is local first-party authentication in the MVP:

- Hash passwords with Argon2id using reviewed parameters.
- Issue short-lived signed access JWTs containing only identity/session identifiers and
  coarse roles.
- Issue opaque, high-entropy refresh tokens. Store only their hashes in PostgreSQL.
- Rotate refresh tokens, detect reuse, and support per-session revocation.
- Use asymmetric JWT signing if operationally practical; signing keys remain backend
  configuration.
- Seed `student` and `admin` roles. Enforce role, ownership, publication state, and
  resource visibility on the server for every protected operation.

Mobile uses bearer access tokens and a refresh token in platform secure storage. Admin
Web uses a same-origin Secure, HttpOnly, SameSite refresh cookie and keeps the short-lived
access token in memory. Cookie-backed endpoints must validate `Origin` and apply CSRF
protection where relevant.

Do not expose password hashes, refresh hashes, answer keys, internal storage keys, or
authorization-only metadata through response schemas.

## 8. Database rules

The logical entities and relationships are defined in `README.md`. Follow these
conventions:

- UUID primary keys, generated by the application.
- `timestamptz` for instants; store UTC and format in the client.
- Lowercase normalized email with a unique constraint.
- Explicit foreign keys, delete behavior, uniqueness, and indexes.
- Status/check constraints rather than unrestricted state strings.
- Translation tables with a unique `(parent_id, locale)` pair.
- Published question and quiz versions are immutable. Corrections create new versions.
- JSONB is allowed only for type-dependent, validated payloads such as a submitted
  answer; stable relational data stays relational.
- Curated content is archived/published through explicit status, not blanket soft-delete
  columns. User privacy deletion is a separate audited workflow.
- Progress dashboards are derived from stored reading sessions, quiz attempts, and study
  sessions. Any future aggregate table is a rebuildable cache, never the source of truth.

Prevent cross-user access in queries as well as service policies. Tests must prove that
one student cannot read or modify another student's notes, plans, progress, files, quiz
attempts, or AI conversations.

## 9. Local file storage

All file access goes through a `StorageProvider` interface. The development provider
stores bytes below the configured `LOCAL_STORAGE_ROOT`; the database stores metadata and
an opaque storage key, never an absolute path supplied by a client.

For each upload:

1. Stream to an isolated temporary location while enforcing the size limit.
2. Compute SHA-256 and inspect file signature/MIME type.
3. Parse PDFs enough to reject malformed files; do not claim scanned PDFs are searchable.
4. Move accepted bytes atomically to a content-addressed object path.
5. Commit metadata and associations transactionally, or clean up the orphan.

Protected files are served through authorized API routes. Never mount the protected
storage root as public static content. Block path traversal, dangerous formats, and
unbounded in-memory reads. Runtime uploads, extracted text, and model data are ignored by
version control.

## 10. Calculator rules

`packages/calculator_engine` is the source of truth for on-device calculator behavior.
Its layers are tokenizer, parser, typed AST, evaluator, numeric domains, formatter, and
capability registry. It must be deterministic and independently testable without Flutter.

- Do not evaluate user expressions with Dart/Python `eval` or dynamic code execution.
- Make angle unit, display mode, precision, domain, and error states explicit.
- Keep exact values where supported and define rounding/display separately from
  computation.
- Validate domain, overflow, singularity, dimension, and convergence failures.
- UI keys are rendered only for capabilities marked implemented by the engine.
- Keep the engine original; use published mathematical definitions, not proprietary
  firmware behavior or copied tests/assets.

SymPy belongs behind the backend calculator module for heavier symbolic operations such
as solving or simplification. The basic calculator must remain useful offline and must
not send ordinary expressions to the server. Cross-engine conformance fixtures should
cover operations implemented on both sides.

## 11. AI and RAG rules

Flutter calls only the FastAPI AI module. The backend uses these interfaces:

```text
AIProvider
EmbeddingProvider
DocumentExtractor
Chunker
VectorRepository
Retriever
ContextBuilder
```

The first real generation adapter is local Ollama-compatible HTTP. Tests use a
deterministic fake that is clearly test-only. If no local provider is configured, expose
that capability as unavailable and return an honest service error; never fabricate an AI
answer.

The local RAG baseline uses PostgreSQL + pgvector and a configurable multilingual local
embedding model. Store the model identifier and embedding version. A model change requires
explicit re-embedding; never mix incompatible vector dimensions in one index.

Ingestion runs in the background worker:

```text
authorized file -> extract -> normalize -> chunk -> embed -> index
```

Retrieval must filter by publication and user authorization before context is built.
Answers cite stored chunk/page identifiers through structured citation records. Never
invent citations. Prefer the calculator/SymPy service for exact mathematics rather than
trusting language-model arithmetic.

## 12. Localization and accessibility

- Keep Flutter UI messages in ARB files and generate typed localizations.
- English is LTR and Arabic is RTL. Let locale drive `Directionality`.
- Use directional padding, alignment, borders, and navigation icons.
- Keep UI locale separate from preferred educational-content locale.
- Normalize Arabic-Indic digits for calculator input while keeping calculator decimal and
  parsing rules unambiguous.
- Store timestamps in UTC and localize presentation on the client.
- Test text scaling, screen-reader labels, contrast, keyboard navigation for Admin Web,
  and representative English/Arabic layouts.

No user-facing string should be embedded directly in a widget when it belongs in the
localization catalog.

## 13. Testing and quality gates

Every implemented behavior requires a proportionate test. Minimum gates are:

Backend:

- Unit tests for services, policies, parsers, and providers.
- PostgreSQL integration tests for repositories and migrations.
- API tests for validation, errors, pagination, authentication, and ownership.
- Security tests for file access, answer-key leakage, RAG filtering, and token rotation.

Flutter/Dart:

- Unit tests for domain logic and API serialization.
- Extensive table/property tests for the calculator engine.
- Widget tests for loading, success, empty, error, offline, and denied states.
- Golden/semantic tests for Arabic RTL and English LTR.
- Integration tests for critical user flows once those flows exist.

Cross-system:

- OpenAPI snapshot/compatibility checks.
- Shared JSON fixtures for client/server serialization.
- Calculator conformance fixtures where Dart and SymPy overlap.
- End-to-end smoke tests against local PostgreSQL and local file storage.

Before declaring work complete, run relevant tests, Python lint/type checks, `flutter
analyze`, and formatting checks. Report anything not run.

## 14. Dependencies and configuration

Prefer the standard library, then a small maintained open-source dependency. Before adding
one, record why built-in/current dependencies are insufficient, check its license and
maintenance, and avoid overlapping libraries. Pin direct dependencies and commit lockfiles
where the ecosystem expects them.

All configuration is environment-based and validated at startup. Maintain safe examples,
but never commit real secrets. Development defaults may target local services only; the
application must fail clearly when required secure production configuration is absent.

## 15. Workflow and completion

Before changing code, inspect the owning module, callers, API contract, migrations, and
tests. Keep changes focused and preserve unrelated user work. Record material architectural
changes as decision records under `docs/decisions` and update `README.md`.

A feature is complete only when its real UI/contract, backend behavior where needed,
authorization, validation, error states, migrations, tests, and documentation are complete
and verified. A stub, mock-only flow, hard-coded statistic, inert control, or TODO is not a
completed feature.

Implementation should continue in vertical slices after the completed foundation and
authentication slices: catalog/file delivery, reading, calculator, assessments,
planning/progress, and finally AI/RAG and the admin workflows that manage each released
capability.
