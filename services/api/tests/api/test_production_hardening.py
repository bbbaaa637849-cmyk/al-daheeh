from __future__ import annotations

import hashlib
from io import BytesIO
from pathlib import Path
from uuid import UUID

import httpx
import pytest
from fastapi import FastAPI
from pypdf import PdfWriter
from sqlalchemy import select
from starlette.requests import Request

from app.core.config import Settings
from app.core.errors import InvalidRequestError, TooManyRequestsError
from app.core.rate_limit import (
    DatabaseAuthRateLimiter,
    extract_client_ip,
    parse_trusted_networks,
)
from app.main import create_app
from app.modules.files.service import _inspect_pdf_isolated
from app.modules.users.models import ADMIN_ROLE_ID, PrivacyDeletionAudit, UserRole


def _bearer(token: str) -> dict[str, str]:
    return {"Authorization": f"Bearer {token}"}


async def _register(client: httpx.AsyncClient, email: str) -> dict[str, object]:
    response = await client.post(
        "/api/v1/auth/register",
        json={
            "email": email,
            "display_name": "Privacy Tester",
            "password": "correct horse battery staple",
            "password_confirmation": "correct horse battery staple",
            "preferred_ui_locale": "en",
            "preferred_content_locale": "en",
        },
    )
    assert response.status_code == 201, response.text
    return response.json()


def _fake_request(*, peer: str, forwarded_for: str | None = None) -> Request:
    headers = []
    if forwarded_for is not None:
        headers.append((b"x-forwarded-for", forwarded_for.encode("ascii")))
    scope = {
        "type": "http",
        "method": "POST",
        "path": "/api/v1/auth/login",
        "headers": headers,
        "client": (peer, 12345),
    }
    return Request(scope)


def test_trusted_proxy_extraction_blocks_untrusted_spoofing() -> None:
    trusted = parse_trusted_networks(["10.0.0.0/8", "127.0.0.1/32"])

    untrusted_req = _fake_request(peer="203.0.113.5", forwarded_for="198.51.100.77")
    assert extract_client_ip(untrusted_req, trusted) == "203.0.113.5"

    trusted_req = _fake_request(peer="10.0.0.15", forwarded_for="198.51.100.77, 10.0.0.2")
    assert extract_client_ip(trusted_req, trusted) == "198.51.100.77"

    no_proxies_req = _fake_request(peer="127.0.0.1", forwarded_for="198.51.100.77")
    assert extract_client_ip(no_proxies_req, ()) == "127.0.0.1"


async def test_database_rate_limiter_enforces_limit_across_instances(
    client: httpx.AsyncClient, test_app: FastAPI
) -> None:
    del client
    session_factory = test_app.state.database.session_factory
    worker_a = DatabaseAuthRateLimiter(max_attempts=2, window_seconds=60)
    worker_b = DatabaseAuthRateLimiter(max_attempts=2, window_seconds=60)

    await worker_a.check_with_session(
        session_factory=session_factory,
        client_host="198.51.100.10",
        route="/api/v1/auth/login",
    )
    await worker_b.check_with_session(
        session_factory=session_factory,
        client_host="198.51.100.10",
        route="/api/v1/auth/login",
    )
    with pytest.raises(TooManyRequestsError):
        await worker_a.check_with_session(
            session_factory=session_factory,
            client_host="198.51.100.10",
            route="/api/v1/auth/login",
        )


async def test_isolated_pdf_inspector_validates_and_rejects_malformed(tmp_path: Path) -> None:
    good_pdf = tmp_path / "good.pdf"
    writer = PdfWriter()
    writer.add_blank_page(width=200, height=200)
    writer.add_blank_page(width=200, height=200)
    buf = BytesIO()
    writer.write(buf)
    good_pdf.write_bytes(buf.getvalue())

    pages, text_available = await _inspect_pdf_isolated(good_pdf, max_pages=10, timeout_seconds=15)
    assert pages == 2
    assert text_available is False

    bad_pdf = tmp_path / "bad.pdf"
    bad_pdf.write_bytes(b"%PDF-1.7\nthis is not valid pdf structure\n")
    with pytest.raises(InvalidRequestError) as exc_info:
        await _inspect_pdf_isolated(bad_pdf, max_pages=10, timeout_seconds=15)
    assert exc_info.value.code == "malformed_pdf"


async def test_privacy_account_deletion_revokes_access_and_records_non_pii_audit(
    client: httpx.AsyncClient, test_app: FastAPI
) -> None:
    student = await _register(client, "delete-me@example.com")
    user_id = student["user"]["id"]
    headers = _bearer(student["tokens"]["access_token"])

    # Create a personal note to verify cascading deletion.
    note = await client.post(
        "/api/v1/me/notes",
        headers=headers,
        json={"title": "Private note", "body": "Must be deleted with account"},
    )
    assert note.status_code == 201

    # Wrong password is rejected.
    wrong_pw = await client.post(
        "/api/v1/users/me/delete",
        headers=headers,
        json={"current_password": "wrong-password-123", "confirmation": "DELETE"},
    )
    assert wrong_pw.status_code == 401

    # Valid self-deletion succeeds and deletes account + private data.
    deleted = await client.post(
        "/api/v1/users/me/delete",
        headers=headers,
        json={
            "current_password": "correct horse battery staple",
            "confirmation": "DELETE",
            "reason": "Graduated",
        },
    )
    assert deleted.status_code == 204

    # Access token is immediately rejected.
    after_me = await client.get("/api/v1/users/me", headers=headers)
    assert after_me.status_code == 401

    # Non-PII audit receipt is persisted with SHA-256 of user ID.
    expected_hash = hashlib.sha256(str(user_id).encode("utf-8")).hexdigest()
    async with test_app.state.database.session_factory() as session:
        audits = list((await session.scalars(select(PrivacyDeletionAudit))).all())
    assert len(audits) == 1
    assert audits[0].user_id_sha256 == expected_hash
    assert audits[0].actor_role == "student"
    assert audits[0].reason == "Graduated"


async def test_last_active_admin_cannot_self_delete(
    client: httpx.AsyncClient, test_app: FastAPI
) -> None:
    admin = await _register(client, "only-admin@example.com")
    async with test_app.state.database.session_factory() as session:
        session.add(UserRole(user_id=UUID(admin["user"]["id"]), role_id=ADMIN_ROLE_ID))
        await session.commit()

    response = await client.post(
        "/api/v1/users/me/delete",
        headers=_bearer(admin["tokens"]["access_token"]),
        json={"current_password": "correct horse battery staple", "confirmation": "DELETE"},
    )
    assert response.status_code == 409
    assert response.json()["code"] == "last_active_admin"


async def test_app_boots_with_database_rate_limiter_setting(
    configured_settings: Settings,
) -> None:
    db_limited = configured_settings.model_copy(
        update={
            "auth_rate_limit_backend": "database",
            "trusted_proxy_cidrs": ["127.0.0.1/32"],
        }
    )
    app = create_app(db_limited)
    assert isinstance(app.state.auth_rate_limiter, DatabaseAuthRateLimiter)
