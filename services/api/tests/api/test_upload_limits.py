from collections.abc import AsyncIterator

import httpx
from fastapi import FastAPI

from app.core.config import Settings


async def test_pdf_upload_rejects_large_content_length_before_multipart_parsing(
    test_app: FastAPI,
    client: httpx.AsyncClient,
) -> None:
    settings: Settings = test_app.state.settings
    test_app.state.settings = settings.model_copy(update={"max_pdf_upload_bytes": 1024})
    response = await client.post(
        "/api/v1/admin/content/00000000-0000-0000-0000-000000000001/files",
        files={"file": ("large.pdf", b"%PDF-" + b"x" * (1024 * 1024 + 1024), "application/pdf")},
    )
    assert response.status_code == 413
    assert response.json()["code"] == "payload_too_large"


async def test_pdf_upload_rejects_chunked_body_without_content_length(
    test_app: FastAPI,
    client: httpx.AsyncClient,
) -> None:
    settings: Settings = test_app.state.settings
    test_app.state.settings = settings.model_copy(update={"max_pdf_upload_bytes": 1024})
    boundary = "audit-upload-boundary"

    async def body() -> AsyncIterator[bytes]:
        yield (
            f"--{boundary}\r\n"
            'Content-Disposition: form-data; name="file"; filename="large.pdf"\r\n'
            "Content-Type: application/pdf\r\n\r\n%PDF-"
        ).encode()
        for _ in range(18):
            yield b"x" * (64 * 1024)
        yield f"\r\n--{boundary}--\r\n".encode()

    response = await client.post(
        "/api/v1/admin/content/00000000-0000-0000-0000-000000000001/files",
        headers={"Content-Type": f"multipart/form-data; boundary={boundary}"},
        content=body(),
    )
    assert response.status_code == 413
    assert response.json()["code"] == "payload_too_large"
