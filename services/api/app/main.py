from __future__ import annotations

from collections.abc import AsyncIterator
from contextlib import asynccontextmanager

from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware

from app.api.router import api_router
from app.core.config import Settings, get_settings
from app.core.errors import register_error_handlers
from app.core.logging import configure_logging
from app.core.middleware import RequestContextMiddleware
from app.core.rate_limit import AuthRateLimiter, DatabaseAuthRateLimiter
from app.core.security import AuthSecurity
from app.db.database import Database
from app.providers.ai import AIProvider, build_ai_provider
from app.providers.document import DocumentExtractor, LocalDocumentExtractor
from app.providers.email import EmailSender, build_email_sender
from app.providers.embedding import EmbeddingProvider, build_embedding_provider
from app.providers.ocr import OcrProvider, build_ocr_provider
from app.providers.storage import LocalStorageProvider


def create_app(
    settings: Settings | None = None,
    *,
    ai_provider: AIProvider | None = None,
    embedding_provider: EmbeddingProvider | None = None,
    document_extractor: DocumentExtractor | None = None,
    email_sender: EmailSender | None = None,
    ocr_provider: OcrProvider | None = None,
) -> FastAPI:
    resolved_settings = settings or get_settings()
    resolved_ai_provider = ai_provider or build_ai_provider(resolved_settings)
    resolved_embedding_provider = embedding_provider or build_embedding_provider(resolved_settings)
    resolved_document_extractor = document_extractor or LocalDocumentExtractor()
    resolved_email_sender = email_sender or build_email_sender(resolved_settings)
    resolved_ocr_provider = ocr_provider or build_ocr_provider(resolved_settings)
    configure_logging(resolved_settings.log_level)

    @asynccontextmanager
    async def lifespan(app: FastAPI) -> AsyncIterator[None]:
        database = Database.from_settings(resolved_settings)
        app.state.database = database
        app.state.security = AuthSecurity.from_settings(resolved_settings)
        app.state.storage = LocalStorageProvider(resolved_settings.resolved_storage_root)
        app.state.ai_provider = resolved_ai_provider
        app.state.embedding_provider = resolved_embedding_provider
        app.state.document_extractor = resolved_document_extractor
        app.state.email_sender = resolved_email_sender
        app.state.ocr_provider = resolved_ocr_provider
        try:
            yield
        finally:
            await resolved_ai_provider.close()
            await resolved_embedding_provider.close()
            await database.dispose()

    app = FastAPI(
        title=resolved_settings.app_name,
        version=resolved_settings.app_version,
        docs_url="/docs" if resolved_settings.is_development else None,
        redoc_url=None,
        openapi_url="/openapi.json" if resolved_settings.is_development else None,
        lifespan=lifespan,
    )
    app.state.settings = resolved_settings
    if resolved_settings.auth_rate_limit_backend == "database":
        app.state.auth_rate_limiter = DatabaseAuthRateLimiter(
            max_attempts=resolved_settings.auth_rate_limit_per_minute,
            trusted_proxy_cidrs=resolved_settings.trusted_proxy_cidrs,
        )
    else:
        app.state.auth_rate_limiter = AuthRateLimiter(
            max_attempts=resolved_settings.auth_rate_limit_per_minute,
            trusted_proxy_cidrs=resolved_settings.trusted_proxy_cidrs,
        )
    app.state.ai_provider = resolved_ai_provider
    app.state.embedding_provider = resolved_embedding_provider
    app.state.document_extractor = resolved_document_extractor
    app.state.email_sender = resolved_email_sender
    app.state.ocr_provider = resolved_ocr_provider

    app.add_middleware(
        CORSMiddleware,
        allow_origins=[
            origin.unicode_string().rstrip("/") for origin in resolved_settings.cors_origins
        ],
        allow_credentials=True,
        allow_methods=["GET", "POST", "PUT", "PATCH", "DELETE"],
        allow_headers=[
            "Accept",
            "Authorization",
            "Content-Type",
            "Range",
            "X-Request-ID",
        ],
        expose_headers=[
            "Accept-Ranges",
            "Content-Disposition",
            "Content-Length",
            "Content-Range",
            "ETag",
            "X-Request-ID",
        ],
    )
    app.add_middleware(RequestContextMiddleware)
    register_error_handlers(app)
    app.include_router(api_router, prefix=resolved_settings.api_v1_prefix)
    return app


app = create_app()
