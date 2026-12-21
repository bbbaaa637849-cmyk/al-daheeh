from __future__ import annotations

import logging
from collections.abc import Mapping
from typing import Any

from fastapi import FastAPI, Request
from fastapi.exceptions import RequestValidationError
from fastapi.responses import JSONResponse
from pydantic import BaseModel, ConfigDict
from starlette.exceptions import HTTPException

logger = logging.getLogger(__name__)


class FieldProblem(BaseModel):
    field: str
    code: str


class ProblemDetail(BaseModel):
    model_config = ConfigDict(extra="forbid")

    type: str
    title: str
    status: int
    code: str
    detail: str
    request_id: str
    errors: list[FieldProblem] | None = None


class AppError(Exception):
    def __init__(
        self,
        *,
        status_code: int,
        code: str,
        title: str,
        detail: str,
        headers: Mapping[str, str] | None = None,
    ) -> None:
        super().__init__(detail)
        self.status_code = status_code
        self.code = code
        self.title = title
        self.detail = detail
        self.headers = dict(headers or {})


class ServiceUnavailableError(AppError):
    def __init__(self, detail: str) -> None:
        super().__init__(
            status_code=503,
            code="service_unavailable",
            title="Service unavailable",
            detail=detail,
        )


class UnauthorizedError(AppError):
    def __init__(
        self, detail: str = "Authentication is required.", *, code: str = "unauthorized"
    ) -> None:
        super().__init__(
            status_code=401,
            code=code,
            title="Authentication failed",
            detail=detail,
            headers={"WWW-Authenticate": "Bearer"},
        )


class ForbiddenError(AppError):
    def __init__(self, detail: str = "You do not have permission for this operation.") -> None:
        super().__init__(
            status_code=403,
            code="forbidden",
            title="Operation forbidden",
            detail=detail,
        )


class ConflictError(AppError):
    def __init__(self, *, code: str, detail: str) -> None:
        super().__init__(status_code=409, code=code, title="Resource conflict", detail=detail)


class InvalidRequestError(AppError):
    def __init__(self, *, code: str, detail: str) -> None:
        super().__init__(status_code=422, code=code, title="Invalid request", detail=detail)


class NotFoundError(AppError):
    def __init__(self, detail: str = "The requested resource was not found.") -> None:
        super().__init__(
            status_code=404,
            code="not_found",
            title="Resource not found",
            detail=detail,
        )


class PayloadTooLargeError(AppError):
    def __init__(self, detail: str) -> None:
        super().__init__(
            status_code=413,
            code="payload_too_large",
            title="Payload too large",
            detail=detail,
        )


class TooManyRequestsError(AppError):
    def __init__(self, *, retry_after_seconds: int) -> None:
        super().__init__(
            status_code=429,
            code="rate_limit_exceeded",
            title="Too many requests",
            detail="Please wait before trying again.",
            headers={"Retry-After": str(retry_after_seconds)},
        )


class RangeNotSatisfiableError(AppError):
    def __init__(self, *, size: int) -> None:
        super().__init__(
            status_code=416,
            code="range_not_satisfiable",
            title="Range not satisfiable",
            detail="The requested byte range is invalid for this file.",
            headers={"Content-Range": f"bytes */{size}"},
        )


def _request_id(request: Request) -> str:
    return getattr(request.state, "request_id", "unknown")


def _problem_response(
    problem: ProblemDetail,
    headers: Mapping[str, str] | None = None,
) -> JSONResponse:
    response_headers = {"X-Request-ID": problem.request_id}
    response_headers.update(headers or {})
    return JSONResponse(
        status_code=problem.status,
        content=problem.model_dump(exclude_none=True),
        media_type="application/problem+json",
        headers=response_headers,
    )


def _problem_type(code: str) -> str:
    return f"https://local.invalid/problems/{code.replace('_', '-')}"


def register_error_handlers(app: FastAPI) -> None:
    @app.exception_handler(AppError)
    async def handle_app_error(request: Request, error: AppError) -> JSONResponse:
        return _problem_response(
            ProblemDetail(
                type=_problem_type(error.code),
                title=error.title,
                status=error.status_code,
                code=error.code,
                detail=error.detail,
                request_id=_request_id(request),
            ),
            error.headers,
        )

    @app.exception_handler(RequestValidationError)
    async def handle_validation_error(
        request: Request,
        error: RequestValidationError,
    ) -> JSONResponse:
        errors = [
            FieldProblem(
                field=".".join(str(part) for part in item["loc"] if part != "body"),
                code=str(item["type"]),
            )
            for item in error.errors()
        ]
        return _problem_response(
            ProblemDetail(
                type=_problem_type("validation_error"),
                title="Request validation failed",
                status=422,
                code="validation_error",
                detail="One or more fields are invalid.",
                request_id=_request_id(request),
                errors=errors,
            )
        )

    @app.exception_handler(HTTPException)
    async def handle_http_error(request: Request, error: HTTPException) -> JSONResponse:
        code = "not_found" if error.status_code == 404 else "http_error"
        title = "Resource not found" if error.status_code == 404 else "Request failed"
        detail = str(error.detail) if error.detail else title
        return _problem_response(
            ProblemDetail(
                type=_problem_type(code),
                title=title,
                status=error.status_code,
                code=code,
                detail=detail,
                request_id=_request_id(request),
            )
        )

    @app.exception_handler(Exception)
    async def handle_unexpected_error(request: Request, error: Exception) -> JSONResponse:
        logger.exception(
            "Unhandled request error",
            extra={"request_id": _request_id(request)},
        )
        return _problem_response(
            ProblemDetail(
                type=_problem_type("internal_error"),
                title="Internal server error",
                status=500,
                code="internal_error",
                detail="The server could not complete the request.",
                request_id=_request_id(request),
            )
        )


def problem_schema_examples() -> dict[str, Any]:
    return {"application/problem+json": {"schema": {"$ref": "#/components/schemas/ProblemDetail"}}}
