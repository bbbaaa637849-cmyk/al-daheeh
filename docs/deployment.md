# Deployment guide and release boundary

This is an operational plan for a controlled MVP deployment, not a certification
for public production traffic. The Phase 20 review and the Phase 18 security audit
list gates that still need independent verification before public exposure.

## Components

Deploy one FastAPI API process group, one PostgreSQL 16-compatible database with
pgvector, durable private file storage, and a separate RAG worker process if
educational ingestion is enabled. Serve the compiled Flutter Web admin application
from an HTTPS origin. Distribute a signed Flutter mobile build with the intended
HTTPS API URL. The local Compose file provisions only the development database;
it is not a production deployment manifest.

At build time, set `--dart-define=API_BASE_URL=https://<your-origin>/api/v1` for
both Flutter clients. Prefer serving admin assets and proxying `/api/v1` on the
same HTTPS origin so the refresh cookie remains first-party. The development
default `http://127.0.0.1:8000/api/v1` must not be shipped in a release build.

Android release builds require an application signing keystore stored outside the
repository and four build environment variables: `ANDROID_KEYSTORE_PATH`,
`ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS`, and `ANDROID_KEY_PASSWORD`.
The Gradle release task fails when they are missing; it never signs a release with
the development debug key. Back up the release keystore and credentials securely.

## Configuration

Use `.env.example` as a key inventory, then supply environment-specific values
through a secret manager or protected environment file. Set `APP_ENV=production`,
an explicit `DATABASE_URL`, `CORS_ORIGINS` with only the deployed admin origin,
`ADMIN_COOKIE_SECURE=true`, private Ed25519 JWT signing key paths, and a durable
`LOCAL_STORAGE_ROOT` outside the release directory. Generate new signing keys for
the environment. Limit filesystem read permissions for keys and database/mail
secrets. Never put those values in Flutter defines, Web assets, logs, or the repo.

If password-reset email is required, configure `MAIL_PROVIDER=smtp` and the SMTP
fields; the provider validates required values at startup. If local AI is required,
configure `AI_PROVIDER=ollama`, `OLLAMA_MODEL`, and a reachable local endpoint.
Optional hosted generation uses `AI_PROVIDER=openrouter`, `OPENROUTER_MODEL`, and
a backend-only `OPENROUTER_API_KEY`; it sends conversation text and selected
educational context to OpenRouter and its routed provider. Review data-handling
policies before enabling it for student traffic, and use a separate capped key.
RAG additionally needs `EMBEDDING_PROVIDER=ollama`, its embedding model, pgvector,
and the worker. With providers disabled, the API reports the capability as
unavailable; it does not invent a response. A model change requires deliberate
re-embedding of existing content.

## Release procedure

1. Back up PostgreSQL and the private file store as one recoverable set. Record the
   current Alembic revision and application release identifier.
2. Run the full quality gate and review `docs/audits/phase-20-mvp-review.md`.
3. Apply Alembic migrations to the target database once, before routing traffic to
   the new API. Verify the database has the `vector` extension.
4. Start the API without `--reload`, binding it behind an HTTPS reverse proxy. The
   development script is for local use only. Start the worker separately when RAG
   ingestion is enabled.
5. Serve the admin Web build from its configured HTTPS origin. Verify secure
   HttpOnly refresh cookies, Origin/CSRF behavior, CORS, student/admin role
   separation, and mobile API access.
6. Check `/api/v1/health/live` and `/api/v1/health/ready`, then perform real
   student and admin smoke flows, a protected PDF byte-range request, and a
   backup-restore rehearsal before declaring the release healthy.

Store uploads only behind authorized API routes; do not publish the storage
directory from the reverse proxy. Send request IDs and errors to restricted logs
without tokens, passwords, email reset codes, or AI conversation content. Monitor
database capacity, worker backlog/failures, 5xx and auth-abuse rates, storage
growth, and backup success. Define retention and account-deletion procedures before
processing real student data at scale.

## Public deployment blockers

- Configure `AUTH_RATE_LIMIT_BACKEND=database` and explicit `TRUSTED_PROXY_CIDRS` for
  multi-worker deployments behind an HTTPS reverse proxy, alongside edge abuse monitoring.
- Isolated subprocess PDF validation (`PDF_INSPECT_ISOLATED=true`, `PDF_PARSE_TIMEOUT_SECONDS`)
  and POSIX resource limits guard uploads in the API; target Linux hosts should still run
  container memory/CPU cgroups before untrusted public uploads.
- Coordinated backups (`scripts/backup.ps1`), checksum-verified restores (`scripts/restore.ps1`),
  production env checks (`scripts/verify-production-env.ps1`), and audited self-service
  account deletion (`POST /api/v1/users/me/delete`) are implemented; live SMTP, optional
  OCR/AI runtimes, signed release builds, external security review, and target-hardware
  load measurements still require target-environment validation.

Until those gates are resolved, keep deployment limited to trusted local or pilot
environments. The source of truth for actual test evidence is the Phase 20 review,
not this runbook.

## Railway deployment

`railway.toml` builds the backend image from `infra/Dockerfile.api` and uses
`infra/start-api.sh` as the container entrypoint, which ensures storage and JWT key
directories exist, runs `alembic -c alembic.ini upgrade head`, and starts `uvicorn` on
`$PORT`. Mount a persistent Railway volume at `/app/var` with
`LOCAL_STORAGE_ROOT=/app/var/storage` (and persistent JWT key paths or
`JWT_PRIVATE_KEY_PEM` / `JWT_PUBLIC_KEY_PEM` environment variables), and provision
PostgreSQL using a `pgvector`-enabled instance (such as `pgvector/pgvector:pg16` with a
persistent volume on `/var/lib/postgresql/data` and `PGDATA=/var/lib/postgresql/data/pgdata`).
