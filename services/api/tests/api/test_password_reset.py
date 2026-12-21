from __future__ import annotations

from datetime import UTC, datetime, timedelta

import httpx
from fastapi import FastAPI
from sqlalchemy import select, update

from app.modules.auth.models import PasswordResetCode

REGISTRATION = {
    "email": "student@example.com",
    "display_name": "Test Student",
    "password": "correct horse battery staple",
    "password_confirmation": "correct horse battery staple",
    "preferred_ui_locale": "en",
    "preferred_content_locale": "ar",
}


async def register(client: httpx.AsyncClient) -> dict[str, object]:
    response = await client.post("/api/v1/auth/register", json=REGISTRATION)
    assert response.status_code == 201, response.text
    return response.json()


def bearer(access_token: str) -> dict[str, str]:
    return {"Authorization": f"Bearer {access_token}"}


class FakeEmailSender:
    available = True

    def __init__(self) -> None:
        self.messages: list[tuple[str, str, str, int]] = []

    async def send_password_reset(
        self, *, recipient: str, code: str, locale: str, expires_in_minutes: int
    ) -> None:
        self.messages.append((recipient, code, locale, expires_in_minutes))


async def test_reset_uses_generic_request_response_and_one_use_code(
    client: httpx.AsyncClient, test_app: FastAPI
) -> None:
    sender = FakeEmailSender()
    test_app.state.email_sender = sender
    registered = await register(client)
    unknown = await client.post(
        "/api/v1/auth/password-reset/request", json={"email": "unknown@example.com"}
    )
    requested = await client.post(
        "/api/v1/auth/password-reset/request", json={"email": REGISTRATION["email"]}
    )
    assert requested.status_code == unknown.status_code == 202
    assert requested.text == unknown.text
    assert len(sender.messages) == 1
    recipient, code, locale, minutes = sender.messages[0]
    assert recipient == REGISTRATION["email"]
    assert locale == "en"
    assert minutes == 15
    assert len(code) == 10 and code.isdigit()
    assert code not in requested.text

    async with test_app.state.database.session_factory() as session:
        record = (await session.scalars(select(PasswordResetCode))).one()
        assert record.code_hash != code

    old_access = registered["tokens"]["access_token"]
    old_refresh = registered["tokens"]["refresh_token"]
    payload = {
        "email": REGISTRATION["email"],
        "code": code,
        "password": "new correct horse battery staple",
        "password_confirmation": "new correct horse battery staple",
    }
    confirmed = await client.post("/api/v1/auth/password-reset/confirm", json=payload)
    assert confirmed.status_code == 204
    assert (await client.get("/api/v1/users/me", headers=bearer(old_access))).status_code == 401
    assert (
        await client.post("/api/v1/auth/refresh", json={"refresh_token": old_refresh})
    ).status_code == 401
    assert (
        await client.post("/api/v1/auth/password-reset/confirm", json=payload)
    ).status_code == 422
    assert (
        await client.post(
            "/api/v1/auth/login",
            json={"email": REGISTRATION["email"], "password": REGISTRATION["password"]},
        )
    ).status_code == 401
    assert (
        await client.post(
            "/api/v1/auth/login",
            json={"email": REGISTRATION["email"], "password": payload["password"]},
        )
    ).status_code == 200


async def test_reset_rejects_wrong_and_expired_codes_and_limits_requests(
    client: httpx.AsyncClient, test_app: FastAPI
) -> None:
    sender = FakeEmailSender()
    test_app.state.email_sender = sender
    await register(client)
    endpoint = "/api/v1/auth/password-reset/request"
    assert (await client.post(endpoint, json={"email": REGISTRATION["email"]})).status_code == 202
    assert (await client.post(endpoint, json={"email": REGISTRATION["email"]})).status_code == 202
    assert len(sender.messages) == 1

    payload = {
        "email": REGISTRATION["email"],
        "code": "0000000000" if sender.messages[0][1] != "0000000000" else "1111111111",
        "password": "new correct horse battery staple",
        "password_confirmation": "new correct horse battery staple",
    }
    for _ in range(5):
        response = await client.post("/api/v1/auth/password-reset/confirm", json=payload)
        assert response.status_code == 422
        assert response.json()["code"] == "invalid_reset_code"
    payload["code"] = sender.messages[0][1]
    assert (
        await client.post("/api/v1/auth/password-reset/confirm", json=payload)
    ).status_code == 422

    async with test_app.state.database.session_factory() as session:
        record = (await session.scalars(select(PasswordResetCode))).one()
        record.created_at = datetime.now(UTC) - timedelta(minutes=2)
        await session.commit()
    await client.post(endpoint, json={"email": REGISTRATION["email"]})
    assert len(sender.messages) == 2
    payload["code"] = sender.messages[1][1]
    async with test_app.state.database.session_factory() as session:
        record = (
            await session.scalars(
                select(PasswordResetCode).order_by(PasswordResetCode.created_at.desc()).limit(1)
            )
        ).one()
        record.expires_at = datetime.now(UTC) - timedelta(seconds=1)
        await session.commit()
    assert (
        await client.post("/api/v1/auth/password-reset/confirm", json=payload)
    ).status_code == 422


async def test_reset_reports_unconfigured_mail(
    client: httpx.AsyncClient,
) -> None:
    response = await client.post(
        "/api/v1/auth/password-reset/request", json={"email": "student@example.com"}
    )
    assert response.status_code == 503
    assert response.json()["code"] == "service_unavailable"


async def test_reset_limits_to_five_codes_per_account_per_hour(
    client: httpx.AsyncClient, test_app: FastAPI
) -> None:
    sender = FakeEmailSender()
    test_app.state.email_sender = sender
    await register(client)
    endpoint = "/api/v1/auth/password-reset/request"
    for _ in range(5):
        assert (
            await client.post(endpoint, json={"email": REGISTRATION["email"]})
        ).status_code == 202
        async with test_app.state.database.session_factory() as session:
            await session.execute(
                update(PasswordResetCode).values(
                    created_at=datetime.now(UTC) - timedelta(minutes=2)
                )
            )
            await session.commit()

    assert len(sender.messages) == 5
    assert (await client.post(endpoint, json={"email": REGISTRATION["email"]})).status_code == 202
    assert len(sender.messages) == 5
