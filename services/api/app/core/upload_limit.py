from __future__ import annotations

from collections.abc import AsyncGenerator, Callable, Coroutine
from typing import Any

from fastapi import Request, Response
from fastapi.routing import APIRoute

from app.core.errors import PayloadTooLargeError

MULTIPART_OVERHEAD_BYTES = 1024 * 1024


class BoundedUploadRequest(Request):
    def __init__(self, request: Request, *, max_body_bytes: int) -> None:
        super().__init__(request.scope, request.receive)
        self._max_body_bytes = max_body_bytes
        self._received_bytes = 0
        self.limit_exceeded = False

    async def stream(self) -> AsyncGenerator[bytes, None]:
        async for chunk in super().stream():
            self._received_bytes += len(chunk)
            if self._received_bytes > self._max_body_bytes:
                self.limit_exceeded = True
                raise PayloadTooLargeError("The upload request exceeds the allowed size.")
            yield chunk


class LimitedUploadRoute(APIRoute):
    setting_name = "max_pdf_upload_bytes"

    def get_route_handler(self) -> Callable[[Request], Coroutine[Any, Any, Response]]:
        original_handler = super().get_route_handler()

        async def handle(request: Request) -> Response:
            if request.method not in {"POST", "PUT"}:
                return await original_handler(request)
            max_body_bytes = int(getattr(request.app.state.settings, self.setting_name))
            max_body_bytes += MULTIPART_OVERHEAD_BYTES
            content_length = request.headers.get("content-length")
            if content_length is not None:
                try:
                    if int(content_length) > max_body_bytes:
                        raise PayloadTooLargeError("The upload request exceeds the allowed size.")
                except ValueError:
                    pass
            bounded_request = BoundedUploadRequest(request, max_body_bytes=max_body_bytes)
            try:
                response = await original_handler(bounded_request)
            except Exception:
                if bounded_request.limit_exceeded:
                    raise PayloadTooLargeError(
                        "The upload request exceeds the allowed size."
                    ) from None
                raise
            if bounded_request.limit_exceeded:
                raise PayloadTooLargeError("The upload request exceeds the allowed size.")
            return response

        return handle


class LimitedAvatarUploadRoute(LimitedUploadRoute):
    setting_name = "max_avatar_upload_bytes"
