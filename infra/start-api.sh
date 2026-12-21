#!/usr/bin/env sh
set -eu

STORAGE_ROOT="${LOCAL_STORAGE_ROOT:-/app/var/storage}"
PRIVATE_KEY_PATH="${JWT_PRIVATE_KEY_PATH:-/app/var/keys/jwt-private.pem}"
PUBLIC_KEY_PATH="${JWT_PUBLIC_KEY_PATH:-/app/var/keys/jwt-public.pem}"

mkdir -p "$STORAGE_ROOT" "$(dirname "$PRIVATE_KEY_PATH")" "$(dirname "$PUBLIC_KEY_PATH")"

uv run --frozen --no-dev python -c '
import os
from pathlib import Path
from cryptography.hazmat.primitives import serialization
from cryptography.hazmat.primitives.asymmetric.ed25519 import Ed25519PrivateKey

priv_path = Path(os.environ.get("JWT_PRIVATE_KEY_PATH", "/app/var/keys/jwt-private.pem"))
pub_path = Path(os.environ.get("JWT_PUBLIC_KEY_PATH", "/app/var/keys/jwt-public.pem"))
priv_pem = os.environ.get("JWT_PRIVATE_KEY_PEM", "").strip()
pub_pem = os.environ.get("JWT_PUBLIC_KEY_PEM", "").strip()

priv_path.parent.mkdir(parents=True, exist_ok=True)
pub_path.parent.mkdir(parents=True, exist_ok=True)

if priv_pem and pub_pem:
    priv_path.write_text(priv_pem.replace("\\n", "\n").rstrip() + "\n", encoding="utf-8")
    pub_path.write_text(pub_pem.replace("\\n", "\n").rstrip() + "\n", encoding="utf-8")
    os.chmod(priv_path, 0o600)
    os.chmod(pub_path, 0o644)
elif not priv_path.exists() or not pub_path.exists():
    key = Ed25519PrivateKey.generate()
    priv_path.write_bytes(
        key.private_bytes(
            encoding=serialization.Encoding.PEM,
            format=serialization.PrivateFormat.PKCS8,
            encryption_algorithm=serialization.NoEncryption(),
        )
    )
    pub_path.write_bytes(
        key.public_key().public_bytes(
            encoding=serialization.Encoding.PEM,
            format=serialization.PublicFormat.SubjectPublicKeyInfo,
        )
    )
    os.chmod(priv_path, 0o600)
    os.chmod(pub_path, 0o644)
'

if [ "${RUN_MIGRATIONS:-true}" != "false" ]; then
  attempt=1
  max_attempts="${MIGRATION_MAX_ATTEMPTS:-15}"
  until uv run --frozen --no-dev alembic -c alembic.ini upgrade head; do
    if [ "$attempt" -ge "$max_attempts" ]; then
      echo "Database migrations failed after $attempt attempts." >&2
      exit 1
    fi
    echo "Waiting for database before retrying migrations ($attempt/$max_attempts)..."
    attempt=$((attempt + 1))
    sleep 2
  done
fi

exec uv run --frozen --no-dev uvicorn app.main:app \
  --host 0.0.0.0 \
  --port "${PORT:-8000}" \
  --workers "${WEB_CONCURRENCY:-2}" \
  --proxy-headers \
  --forwarded-allow-ips="${FORWARDED_ALLOW_IPS:-*}"
