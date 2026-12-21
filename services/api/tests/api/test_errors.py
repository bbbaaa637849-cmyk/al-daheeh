import httpx
from fastapi import FastAPI

from app.core.rate_limit import AuthRateLimiter


async def test_not_found_uses_problem_details(client: httpx.AsyncClient) -> None:
    response = await client.get("/api/v1/does-not-exist")

    assert response.status_code == 404
    assert response.headers["content-type"].startswith("application/problem+json")
    body = response.json()
    assert body["code"] == "not_found"
    assert body["status"] == 404
    assert body["request_id"] == response.headers["X-Request-ID"]


async def test_invalid_request_id_is_replaced(client: httpx.AsyncClient) -> None:
    response = await client.get(
        "/api/v1/health/live",
        headers={"X-Request-ID": "unsafe request id"},
    )

    assert response.status_code == 200
    assert response.headers["X-Request-ID"] != "unsafe request id"


async def test_unexpected_error_is_logged_but_not_exposed(
    test_app: FastAPI,
    client: httpx.AsyncClient,
) -> None:
    async def fail_safely() -> None:
        raise RuntimeError("private implementation detail")

    test_app.add_api_route("/test/unexpected", fail_safely, methods=["GET"])

    response = await client.get("/test/unexpected")

    assert response.status_code == 500
    assert response.headers["content-type"].startswith("application/problem+json")
    body = response.json()
    assert body["code"] == "internal_error"
    assert "private implementation detail" not in response.text
    assert body["request_id"] == response.headers["X-Request-ID"]


async def test_auth_rate_limit_returns_problem_details_and_retry_header(
    test_app: FastAPI,
    client: httpx.AsyncClient,
) -> None:
    test_app.state.auth_rate_limiter = AuthRateLimiter(max_attempts=2)
    credentials = {"email": "missing@example.com", "password": "incorrect password"}
    for _ in range(2):
        response = await client.post("/api/v1/auth/login", json=credentials)
        assert response.status_code == 401

    limited = await client.post("/api/v1/auth/login", json=credentials)
    assert limited.status_code == 429
    assert limited.json()["code"] == "rate_limit_exceeded"
    assert limited.headers["Retry-After"]
    assert limited.json()["request_id"] == limited.headers["X-Request-ID"]
