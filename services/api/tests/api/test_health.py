import httpx


async def test_liveness_reports_real_process_state(client: httpx.AsyncClient) -> None:
    response = await client.get(
        "/api/v1/health/live",
        headers={"X-Request-ID": "test-live"},
    )

    assert response.status_code == 200
    assert response.headers["X-Request-ID"] == "test-live"
    assert response.json() == {
        "status": "ok",
        "service": "Student Learning API",
        "version": "0.1.0",
    }


async def test_readiness_checks_postgresql(client: httpx.AsyncClient) -> None:
    response = await client.get("/api/v1/health/ready")

    assert response.status_code == 200, response.text
    assert response.json() == {
        "status": "ok",
        "service": "Student Learning API",
        "version": "0.1.0",
        "database": "connected",
    }


async def test_liveness_allows_configured_flutter_web_origin(
    client: httpx.AsyncClient,
) -> None:
    response = await client.get(
        "/api/v1/health/live",
        headers={"Origin": "http://127.0.0.1:8080"},
    )

    assert response.status_code == 200
    assert response.headers["Access-Control-Allow-Origin"] == "http://127.0.0.1:8080"
