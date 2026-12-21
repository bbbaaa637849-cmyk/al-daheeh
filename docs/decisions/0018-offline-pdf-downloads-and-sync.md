# ADR 0018: Offline PDF Downloads and Reading State Sync

## Status

Accepted.

## Context

Students need to read previously downloaded educational PDFs without an active network
connection while preserving reading progress and page bookmarks. Repository rules
(`AGENTS.md` §5 and §6) require offline behavior to be opt-in per feature with explicit
conflict resolution, idempotent client mutation IDs, account isolation, and automated tests.

## Decision

1. **Opt-in, Account-Scoped Local PDF Storage (`apps/mobile`)**:
   - Promote already-locked `path_provider` and `crypto` (BSD-3-Clause) to direct mobile
     dependencies.
   - Store downloaded PDFs under `<app_support>/offline_pdfs/<user_id>/<content_file_id>.pdf`
     using atomic temporary writes (`*.tmp` + rename).
   - Validate the `%PDF-` signature and verify SHA-256 against the catalog document's server
     hash on write and read.
   - Keep each account's index and pending sync queue under its own directory so signing in
     as another student never reveals another user's local downloads.

2. **Idempotent Offline Sync Contract (`services/api` + `packages/api_client`)**:
   - Add migration `20261202_20_offline_reading_sync.py` with `reading_sync_mutations`
     (`UNIQUE (user_id, client_mutation_id)`).
   - Add `POST /api/v1/me/reading/{content_file_id}/sync` accepting `client_mutation_id`,
     optional `last_page`, `furthest_page`, `client_updated_at`, and up to 100 ordered
     bookmark operations (`add` / `remove` with UTC timestamps).
   - **Conflict resolution**:
     - `furthest_page` merges monotonically (`GREATEST(server, client)`, clamped to `page_count`).
     - `last_page` updates only when `client_updated_at >= server.updated_at` (or no server
       progress row exists); otherwise the server's newer `last_page` wins.
     - Bookmark operations replay in timestamp order idempotently.
     - Retrying the same `client_mutation_id` returns authoritative server state with
       `applied: false` without double-applying mutations.
   - Authorization and publication checks run on every sync request; unpublished or removed
     documents return `404`.

3. **Explicit Scope Boundary**:
   - Only downloaded PDFs, their cached reading progress, and their page bookmarks work
     offline. General catalog browsing, notes creation, quizzes, planner writes, and AI chat
     continue to require API connectivity.
