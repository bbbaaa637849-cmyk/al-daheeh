# Development guide

This guide describes the local MVP. The API and worker use PostgreSQL with pgvector;
the student and admin clients use the same `/api/v1` contract. No paid service is
required. Keep `.env`, signing keys, uploads, and local model data out of source
control.

## Prerequisites and first start

- PowerShell 7, Python 3.12, `uv`, Flutter/Dart, Android SDK, JDK 17, and Docker
  Desktop with a running engine. See the pinned dependency files in each package.
- From the repository root, copy `.env.example` to `.env`, then run
  `./scripts/bootstrap.ps1`. Review the local database URL and storage location.
- Run `./scripts/start-db.ps1`, then `./scripts/migrate.ps1` and
  `./scripts/dev-backend.ps1 -SkipDatabase` in a separate terminal.
- Check `http://127.0.0.1:8000/api/v1/health/ready`. The development OpenAPI UI
  is at `http://127.0.0.1:8000/docs`.
- Start `./scripts/dev-worker.ps1 -SkipDatabase` when testing document ingestion.
  AI generation and embeddings remain unavailable unless a local model is
  configured and running, or an optional generation provider is configured.

For optional hosted generation, set `AI_PROVIDER=openrouter`,
`OPENROUTER_MODEL=openrouter/free`, and `OPENROUTER_API_KEY` in the ignored backend
`.env`, then restart the API. Confirm the authenticated
`/api/v1/ai/capabilities` response before trying a conversation. This sends chat
and selected educational context to OpenRouter; embeddings/RAG still need their
separate local provider and worker. Keep the key out of Flutter and source control.

## Physical Android device

Enable USB debugging, connect the phone, and verify it with `adb devices -l`.
Run `adb reverse tcp:8000 tcp:8000` so the device can reach the development API.
Then, from `apps/mobile`, run:

```powershell
flutter devices
flutter run -d <physical-device-id> --dart-define=API_BASE_URL=http://127.0.0.1:8000/api/v1
```

Use the connected physical phone for this project's Android smoke tests. Reapply
`adb reverse` after reconnecting or rebooting the phone. The calculator works on
device; most educational data and mutations require the API and a network route.

## Admin Web

From the repository root, run `./scripts/dev-admin.ps1`; it binds the allow-listed
`http://127.0.0.1:8080` origin and supplies the local API URL. The admin refresh
cookie is origin checked and is intentionally
insecure only in local development. Test authenticated admin actions through an
actual admin account; a student account does not grant admin access.

## Quality gates

`./scripts/check.ps1` runs migrations, backend lint/type/tests, contract checks,
Dart and Flutter analyses/tests, and the admin Web build. It needs the local
PostgreSQL engine and enough free RAM for Argon2, Dart, and Gradle. Run the
commands sequentially on a constrained host. Do not substitute SQLite for the
PostgreSQL tests. Individual commands are documented in the script and README.

For a focused backend check from the repository root:

```powershell
uv run --project services/api ruff check services/api
uv run --project services/api ruff format --check services/api
uv run --project services/api mypy --config-file services/api/pyproject.toml services/api/app
uv run --project services/api pytest services/api/tests -q
uv run --project services/api alembic -c services/api/alembic.ini check
```

Update the normalized OpenAPI snapshot, API tests, shared Dart client, and client
tests together when a response or route changes. Add an Alembic revision for every
schema change. Keep the API call path `router -> schema -> service ->
repository/provider -> database/system`.

## Local data and troubleshooting

`var/` and `.tools/` hold ignored runtime data. Docker Compose owns the local
PostgreSQL volume. Do not delete those locations to reset an environment without
checking for user data and backups. If database tests fail to connect, check Docker
Engine, `./scripts/start-db.ps1`, and the readiness endpoint. If Argon2 or Flutter
fails with memory allocation errors, inspect Windows free memory and page-file
capacity before interpreting it as a product test failure. `docs/audits/` records
the latest measured limitations.
