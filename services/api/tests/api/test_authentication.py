from __future__ import annotations

import base64
from uuid import UUID

import httpx
from fastapi import FastAPI
from sqlalchemy import select

from app.modules.users.models import ADMIN_ROLE_ID, User, UserRole

REGISTRATION = {
    "email": "student@example.com",
    "display_name": "Test Student",
    "password": "correct horse battery staple",
    "password_confirmation": "correct horse battery staple",
    "preferred_ui_locale": "en",
    "preferred_content_locale": "ar",
}

PNG_AVATAR = base64.b64decode(
    "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII="
)


async def register(client: httpx.AsyncClient) -> dict[str, object]:
    response = await client.post("/api/v1/auth/register", json=REGISTRATION)
    assert response.status_code == 201, response.text
    return response.json()


def bearer(access_token: str) -> dict[str, str]:
    return {"Authorization": f"Bearer {access_token}"}


async def test_registration_hashes_password_and_assigns_student_role(
    client: httpx.AsyncClient,
    test_app: FastAPI,
) -> None:
    body = await register(client)

    user = body["user"]
    tokens = body["tokens"]
    assert user["email"] == "student@example.com"
    assert user["roles"] == ["student"]
    assert user["preferred_content_locale"] == "ar"
    assert tokens["token_type"] == "Bearer"
    assert tokens["access_token"]
    assert tokens["refresh_token"]

    async with test_app.state.database.session_factory() as session:
        stored_user = (await session.scalars(select(User))).one()
        assert stored_user.password_hash.startswith("$argon2id$")
        assert REGISTRATION["password"] not in stored_user.password_hash


async def test_registration_normalizes_email_and_rejects_duplicates(
    client: httpx.AsyncClient,
) -> None:
    first = dict(REGISTRATION, email="Student@Example.COM")
    assert (await client.post("/api/v1/auth/register", json=first)).status_code == 201

    response = await client.post("/api/v1/auth/register", json=REGISTRATION)

    assert response.status_code == 409
    assert response.json()["code"] == "email_already_registered"


async def test_registration_validates_password_without_echoing_it(
    client: httpx.AsyncClient,
) -> None:
    response = await client.post(
        "/api/v1/auth/register",
        json=dict(REGISTRATION, password="tiny-pass", password_confirmation="tiny-pass"),
    )

    assert response.status_code == 422
    assert response.json()["code"] == "validation_error"
    assert "tiny-pass" not in response.text


async def test_login_uses_generic_failure_and_accepts_normalized_email(
    client: httpx.AsyncClient,
) -> None:
    await register(client)
    success = await client.post(
        "/api/v1/auth/login",
        json={"email": "STUDENT@example.com", "password": REGISTRATION["password"]},
    )
    failure = await client.post(
        "/api/v1/auth/login",
        json={"email": "missing@example.com", "password": "incorrect password"},
    )

    assert success.status_code == 200
    assert failure.status_code == 401
    assert failure.json()["code"] == "invalid_credentials"
    assert failure.headers["WWW-Authenticate"] == "Bearer"


async def test_profile_is_protected_and_can_be_updated(client: httpx.AsyncClient) -> None:
    assert (await client.get("/api/v1/users/me")).status_code == 401
    registered = await register(client)
    headers = bearer(registered["tokens"]["access_token"])

    updated = await client.patch(
        "/api/v1/users/me",
        headers=headers,
        json={
            "display_name": "Updated Student",
            "preferred_ui_locale": "ar",
        },
    )
    fetched = await client.get("/api/v1/users/me", headers=headers)

    assert updated.status_code == 200
    assert fetched.status_code == 200
    assert fetched.json()["display_name"] == "Updated Student"
    assert fetched.json()["preferred_ui_locale"] == "ar"
    assert "password_hash" not in fetched.text


async def test_profile_avatar_is_validated_stored_and_owner_protected(
    client: httpx.AsyncClient,
) -> None:
    registered = await register(client)
    headers = bearer(registered["tokens"]["access_token"])
    assert registered["user"]["avatar_updated_at"] is None

    uploaded = await client.put(
        "/api/v1/users/me/avatar",
        headers=headers,
        files={"file": ("avatar.png", PNG_AVATAR, "image/png")},
    )
    downloaded = await client.get("/api/v1/users/me/avatar", headers=headers)

    assert uploaded.status_code == 200, uploaded.text
    assert uploaded.json()["avatar_updated_at"] is not None
    assert downloaded.status_code == 200
    assert downloaded.headers["content-type"] == "image/png"
    assert downloaded.content == PNG_AVATAR
    assert (await client.get("/api/v1/users/me/avatar")).status_code == 401


async def test_profile_avatar_rejects_spoofed_and_oversized_files(
    client: httpx.AsyncClient,
) -> None:
    registered = await register(client)
    headers = bearer(registered["tokens"]["access_token"])

    spoofed = await client.put(
        "/api/v1/users/me/avatar",
        headers=headers,
        files={"file": ("avatar.png", b"GIF89a-not-a-png", "image/png")},
    )
    oversized = await client.put(
        "/api/v1/users/me/avatar",
        headers=headers,
        files={"file": ("avatar.png", PNG_AVATAR + b"x" * 2048, "image/png")},
    )

    assert spoofed.status_code == 422
    assert spoofed.json()["code"] == "invalid_avatar_signature"
    assert oversized.status_code == 413


async def test_refresh_rotates_and_reuse_revokes_the_family(client: httpx.AsyncClient) -> None:
    registered = await register(client)
    old_refresh = registered["tokens"]["refresh_token"]
    refreshed = await client.post(
        "/api/v1/auth/refresh",
        json={"refresh_token": old_refresh},
    )
    assert refreshed.status_code == 200
    assert refreshed.json()["tokens"]["refresh_token"] != old_refresh

    reused = await client.post(
        "/api/v1/auth/refresh",
        json={"refresh_token": old_refresh},
    )
    assert reused.status_code == 401
    assert reused.json()["code"] == "refresh_token_reuse"

    new_access = refreshed.json()["tokens"]["access_token"]
    assert (await client.get("/api/v1/users/me", headers=bearer(new_access))).status_code == 401


async def test_refresh_upgrades_legacy_session_device_metadata(
    client: httpx.AsyncClient,
) -> None:
    registered = await register(client)
    refreshed = await client.post(
        "/api/v1/auth/refresh",
        json={
            "refresh_token": registered["tokens"]["refresh_token"],
            "installation_id": "upgraded-phone",
            "device_name": "Android device",
            "platform": "android",
            "os_version": "Android 15",
        },
    )
    assert refreshed.status_code == 200, refreshed.text

    sessions = await client.get(
        "/api/v1/me/sessions",
        headers=bearer(refreshed.json()["tokens"]["access_token"]),
    )
    assert sessions.status_code == 200, sessions.text
    current = sessions.json()["items"][0]
    assert current["device_name"] == "Android device"
    assert current["platform"] == "android"
    assert current["os_version"] == "Android 15"


async def test_logout_revokes_the_server_session(client: httpx.AsyncClient) -> None:
    registered = await register(client)
    headers = bearer(registered["tokens"]["access_token"])

    logout = await client.post("/api/v1/auth/logout", headers=headers)

    assert logout.status_code == 204
    assert (await client.get("/api/v1/users/me", headers=headers)).status_code == 401


async def test_active_sessions_mark_current_and_revocation_invalidates_access(
    client: httpx.AsyncClient,
) -> None:
    registered = await register(client)
    first_headers = bearer(registered["tokens"]["access_token"])
    second_login = await client.post(
        "/api/v1/auth/login",
        json={
            "email": REGISTRATION["email"],
            "password": REGISTRATION["password"],
            "installation_id": "phone-two",
            "device_name": "Second Android phone",
            "platform": "android",
            "os_version": "16",
        },
    )
    assert second_login.status_code == 200, second_login.text
    second_headers = bearer(second_login.json()["tokens"]["access_token"])

    sessions = await client.get("/api/v1/me/sessions", headers=second_headers)
    assert sessions.status_code == 200, sessions.text
    items = sessions.json()["items"]
    assert len(items) == 2
    assert items[0]["is_current"] is True
    assert sum(item["is_current"] for item in items) == 1
    first_session_id = next(item["id"] for item in items if not item["is_current"])

    revoked = await client.delete(f"/api/v1/me/sessions/{first_session_id}", headers=second_headers)
    rejected = await client.get("/api/v1/users/me", headers=first_headers)

    assert revoked.status_code == 204
    assert rejected.status_code == 401
    assert rejected.json()["code"] == "session_revoked"


async def test_student_cannot_revoke_another_students_session(
    client: httpx.AsyncClient,
) -> None:
    first = await register(client)
    second_registration = dict(REGISTRATION, email="other-session@example.com")
    second = await client.post("/api/v1/auth/register", json=second_registration)
    assert second.status_code == 201, second.text
    second_headers = bearer(second.json()["tokens"]["access_token"])
    second_sessions = await client.get("/api/v1/me/sessions", headers=second_headers)
    second_session_id = second_sessions.json()["items"][0]["id"]

    denied = await client.delete(
        f"/api/v1/me/sessions/{second_session_id}",
        headers=bearer(first["tokens"]["access_token"]),
    )

    assert denied.status_code == 404


async def test_disabling_account_invalidates_access_refresh_and_login(
    client: httpx.AsyncClient,
    test_app: FastAPI,
) -> None:
    registered = await register(client)
    user_id = UUID(registered["user"]["id"])

    async with test_app.state.database.session_factory() as session:
        user = await session.get(User, user_id)
        assert user is not None
        user.status = "disabled"
        await session.commit()

    access_response = await client.get(
        "/api/v1/users/me",
        headers=bearer(registered["tokens"]["access_token"]),
    )
    refresh_response = await client.post(
        "/api/v1/auth/refresh",
        json={"refresh_token": registered["tokens"]["refresh_token"]},
    )
    login_response = await client.post(
        "/api/v1/auth/login",
        json={"email": REGISTRATION["email"], "password": REGISTRATION["password"]},
    )

    assert access_response.status_code == 401
    assert refresh_response.status_code == 401
    assert refresh_response.json()["code"] == "invalid_refresh_token"
    assert login_response.status_code == 401
    assert login_response.json()["code"] == "invalid_credentials"


async def test_admin_role_is_enforced_from_current_database_state(
    client: httpx.AsyncClient,
    test_app: FastAPI,
) -> None:
    registered = await register(client)
    access_token = registered["tokens"]["access_token"]
    user_id = UUID(registered["user"]["id"])
    headers = bearer(access_token)

    denied = await client.get("/api/v1/users", headers=headers)
    assert denied.status_code == 403

    async with test_app.state.database.session_factory() as session:
        session.add(UserRole(user_id=user_id, role_id=ADMIN_ROLE_ID))
        await session.commit()

    allowed = await client.get("/api/v1/users?limit=1", headers=headers)
    assert allowed.status_code == 200
    assert allowed.json()["items"][0]["id"] == str(user_id)
    assert allowed.json()["items"][0]["roles"] == ["admin", "student"]
