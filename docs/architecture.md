# Implemented MVP architecture

The repository contains a Flutter student app (`apps/mobile`), a separate Flutter
Web admin app (`apps/admin`), a shared Dart HTTP/DTO package (`packages/api_client`),
a pure-Dart offline calculator engine (`packages/calculator_engine`), and a shared
Flutter design system (`packages/design_system`). A FastAPI modular monolith in
`services/api` owns authorization, business operations, PostgreSQL persistence,
local file access, AI/RAG providers, and a database-backed ingestion worker.
`contracts` holds the normalized OpenAPI snapshot and shared fixtures; `infra`
holds the local pgvector Compose service. Runtime uploads under `var` are ignored.

## Request and data boundaries

All public routes are under `/api/v1`. Routers parse Pydantic requests, services
apply policy and business rules, and repositories/providers access PostgreSQL or
storage. PostgreSQL is the only application database. Alembic revisions own schema
changes. File metadata stores opaque keys; authorized routes stream the private
bytes and support PDF ranges. The admin Web app uses a short access token in
memory and a same-origin HttpOnly refresh cookie; the mobile app stores only its
refresh credential in OS secure storage and uses bearer access tokens.

The backend modules are `auth`, `users`, `catalog`, `library`, `assessments`,
`planner`, `progress`, `calculator`, `ai`, `files`, `notifications`, `admin`, and
`system`. Student-owned queries and service policies enforce account isolation.
Current database roles determine admin privileges; client navigation is not an
authorization boundary. Published question and quiz revisions are immutable.
Scoring, answer validation, attempt timing, and progress aggregates are computed
from stored server-side data.

## Learning flows

Catalog translations provide Arabic/English subjects, chapters, lessons, books,
and summaries. An authorized reader loads PDF byte ranges, saves resume progress
and bookmarks, and records reading activity. Student workspace data includes
private notes, favorites, saved questions, and recent content. The planner stores
tasks and measured study sessions. The progress dashboard derives real metrics
from those records and quiz/question activity. Notifications are stored inbox
rows with scheduled campaigns and idempotent reminders; materialization happens
when a student reads the inbox/count. No OS push or device alerts are implemented.

The calculator's ordinary expression path stays on device through a typed parser,
AST, evaluator, and formatter. Heavier symbolic operations use the backend
calculator module. AI conversations are owned per user and use a replaceable
provider interface. Optional local Ollama-compatible or backend-only OpenRouter
generation can answer when configured. OpenRouter transmits the selected chat and
educational context to a third-party model provider; it is disabled by default.
For RAG, an authorized document is extracted/chunked by the worker,
embedded into PostgreSQL/pgvector, filtered for visibility at retrieval, and
passed as bounded context with persisted citations. With no generation provider or
local embedding model configured, those capabilities remain unavailable rather
than simulated.

## Client behavior

Both Flutter apps use Riverpod and the shared design system. ARB localizations
drive English LTR and Arabic RTL interfaces, while educational-content locale is
separate. Light/dark themes follow the system. Explicit loading, empty, denied,
and error states accompany network features. The on-device calculator, secure
session restoration, and opt-in downloaded PDFs (with SHA-256 verification and idempotent
reading-progress/bookmark sync) work without a backend connection; general catalog,
quizzes, plans, and admin mutations are not claimed to work offline. Optional local
Arabic/English OCR (`OcrProvider` / `ocr_jobs`) makes scanned PDFs searchable and RAG-indexable
when configured, and reports honest unavailability otherwise. See the feature and test
matrix in `docs/audits/phase-20-mvp-review.md` and ADRs `0018`–`0020` for verified scope.
