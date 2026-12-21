# Phase 19 — Performance review

Date: 2026-11-06. Scope: FastAPI/PostgreSQL repositories and API paths, Flutter student
and admin startup/rendering, PDF delivery, search, and file handling. This is a focused
local review. Authenticated device-flow and PDF timings require a running API and
representative content.

## Changes and evidence

| Path | Before | After | Verification |
|---|---|---|---|
| Admin content search/filter refresh | Reloaded content plus subjects, categories, and chapters on every refresh: four API calls. | Reloads the content page while reusing the three lookup results for that panel visit: one API call. A failed lookup is retried on the next refresh. | Widget fake counts show four calls on first load and one on the next; full admin widget suite passes. |
| Admin named lists | Subjects and categories loaded an unrelated subjects page; chapter refresh reloaded the same subjects. | Non-chapter panels omit that request; chapter panels reuse its result. | Widget fake counts assert zero subjects calls for categories and one across two chapter loads. |
| Personal bookmark page | Each bookmark separately loaded its file association, stored file, and publication state. This made SQL work grow with the number of distinct files on a page. | One association/file query and one publication query per fetched page, followed by the existing per-file storage existence check. The service still filters unreadable or unpublished documents before titles are returned. | On local PostgreSQL, a two-document page used 12 SQL statements with the previous per-document path and 8 with batching. The optimized one- and two-document pages both used 8. The unit policy test and API publication check pass. |
| AI conversation list | Read every full message row and text for the listed conversations to compute count and latest preview. | Database aggregation and latest-sequence join return at most one row per conversation, with preview text bounded to 160 characters in SQL. | Existing API history flow expanded to check empty and latest previews; PostgreSQL run pending. |
| AI message append | Loaded all previous message objects only to determine the next sequence. | Reads one `max(sequence)` scalar while holding the existing conversation row lock. The unique sequence constraint remains the concurrency backstop. | Existing multi-exchange API flow expanded to check count and latest preview; PostgreSQL run pending. |

The admin request counts above come from executable widget fakes. The prior counts follow
the old `_load` call paths. The bookmark counts include authentication and title queries
and were measured with a SQLAlchemy `before_cursor_execute` listener; the prior path
was temporarily re-applied in the same test process for comparison, then removed. These
are query counts, not end-to-end latency measurements.

## Reviewed without a code change

- Mobile home tabs already load a section on first selection, so startup does not fetch
  every section. Riverpod data providers keep state separate from widget rendering.
- PDF metadata, reading progress, and bookmarks are fetched concurrently. The backend
  streams protected files and supports byte ranges. The mobile client currently buffers
  a bounded PDF in memory before `PdfViewer.data`. A disk-backed or range-reading client
  needs physical-device memory and load-time measurements plus token-refresh design;
  changing it without that evidence could break the reader or file authorization.
- Collection endpoints use bounded, cursor-based pages. The bookmark pagination loop
  still skips inaccessible documents and keeps the cursor tied to visible entries.
- Catalog, note, account, and assessment substring search uses leading-wildcard
  `ILIKE`. Existing B-tree indexes cannot accelerate every such pattern. A `pg_trgm`
  migration should be based on `EXPLAIN (ANALYZE, BUFFERS)` with representative data;
  no index was added without a measurable workload.
- No user-facing image-loading path was found in either Flutter application. Protected
  PDF/file access is the relevant large-asset path.

## Physical-device startup observation

An existing debug APK was installed on a USB-connected RMX5020 (Android 16, API 36).
The Arabic dark-mode sign-in screen rendered correctly. `adb shell am start -W` reported
11,314 ms on the first launch after installation and 5,833 / 5,763 / 5,666 ms on three
subsequent force-stop cold launches (median 5,763 ms). These are Android activity launch
times for a debug build, not first-frame or production Profile timing. The mobile app
also signed in successfully through `adb reverse` to the local API and rendered the
real empty-content state. The development database has no content or stored PDFs, so
device PDF timings could not be collected. A Profile build was attempted, but this
8 GiB Windows host ran out of worker/thread resources. Reducing Gradle workers and
process affinity still did not complete the build under the current system memory
pressure, so no runtime speedup is claimed for the mobile app. Temporary Gradle
settings were reverted.
Rapid force-stop loops during session restoration were not used for a final
authenticated-startup metric: they can interrupt refresh-token persistence between
server rotation and secure-storage completion. The app was signed in again afterward.

## Validation and remaining measurements

- Passed: 34 backend unit tests, OpenAPI snapshot test, 17 admin Flutter tests,
  56 mobile Flutter tests, admin and mobile `flutter analyze`, admin debug Web build,
  focused Python Ruff lint/format, Dart format, and focused strict mypy on five changed
  backend source files.
- Full mypy reported three pre-existing errors in configuration, notifications, and
  SymPy stubs; the changed backend files pass focused strict mypy.
- Docker Desktop initially failed to start its WSL engine; launching it elevated brought
  the local PostgreSQL container to Healthy. The full backend suite reported 116 passes
  and one Argon2 memory-allocation error during fixture setup on this memory-constrained
  host. The affected test passed when rerun alone. Representative `EXPLAIN` timings
  for search still require a realistic data set.
- Physical-device sign-in and authenticated home rendering were observed as above.
  Profile first-frame, authenticated screen frame, and PDF memory measurements remain
  unmeasured. An emulator was not used.
