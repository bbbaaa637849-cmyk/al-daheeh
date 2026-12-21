from __future__ import annotations

import ipaddress
from functools import lru_cache
from pathlib import Path
from typing import Literal

from pydantic import AnyHttpUrl, EmailStr, Field, SecretStr, field_validator, model_validator
from pydantic_settings import BaseSettings, SettingsConfigDict

REPOSITORY_ROOT = Path(__file__).resolve().parents[4]


class Settings(BaseSettings):
    model_config = SettingsConfigDict(
        env_file=(REPOSITORY_ROOT / ".env", REPOSITORY_ROOT / "services/api/.env"),
        env_file_encoding="utf-8",
        extra="ignore",
        case_sensitive=False,
    )

    app_env: Literal["development", "test", "production"] = "development"
    app_name: str = "Student Learning API"
    app_version: str = "0.1.0"
    log_level: Literal["DEBUG", "INFO", "WARNING", "ERROR", "CRITICAL"] = "INFO"
    api_v1_prefix: str = "/api/v1"
    cors_origins: list[AnyHttpUrl] = Field(default_factory=list)

    database_url: str
    database_pool_size: int = Field(default=5, ge=1, le=50)
    database_max_overflow: int = Field(default=5, ge=0, le=50)
    database_connect_timeout_seconds: float = Field(default=5, gt=0, le=60)

    jwt_private_key_path: Path = Path(".tools/keys/jwt-private.pem")
    jwt_public_key_path: Path = Path(".tools/keys/jwt-public.pem")
    jwt_issuer: str = Field(default="student-learning-api", min_length=1, max_length=100)
    jwt_audience: str = Field(default="student-learning-mobile", min_length=1, max_length=100)
    access_token_ttl_minutes: int = Field(default=15, ge=5, le=30)
    refresh_token_ttl_days: int = Field(default=30, ge=1, le=90)
    max_active_student_sessions: int = Field(default=2, ge=1, le=10)
    auth_rate_limit_per_minute: int = Field(default=20, ge=1, le=1000)
    auth_rate_limit_backend: Literal["memory", "database"] = "memory"
    trusted_proxy_cidrs: list[str] = Field(default_factory=list)

    mail_provider: Literal["disabled", "smtp"] = "disabled"
    smtp_host: str | None = Field(default=None, min_length=1, max_length=255)
    smtp_port: int = Field(default=587, ge=1, le=65535)
    smtp_security: Literal["starttls", "ssl", "none"] = "starttls"
    smtp_username: str | None = None
    smtp_password: SecretStr | None = None
    smtp_from_email: EmailStr | None = None
    smtp_timeout_seconds: float = Field(default=10, ge=1, le=30)
    password_reset_code_ttl_minutes: int = Field(default=15, ge=5, le=30)

    local_storage_root: Path = Path("var/storage")
    max_pdf_upload_bytes: int = Field(default=25 * 1024 * 1024, ge=1024, le=250 * 1024 * 1024)
    max_avatar_upload_bytes: int = Field(default=5 * 1024 * 1024, ge=1024, le=20 * 1024 * 1024)
    max_pdf_pages: int = Field(default=2000, ge=1, le=10000)
    pdf_parse_timeout_seconds: float = Field(default=15, ge=1, le=120)
    pdf_inspect_isolated: bool = True
    admin_refresh_cookie_name: str = Field(
        default="student_admin_refresh", min_length=1, max_length=100
    )
    admin_cookie_secure: bool = False
    admin_web_dir: Path | None = None

    ai_provider: Literal["disabled", "ollama", "openrouter"] = "disabled"
    ollama_base_url: AnyHttpUrl = AnyHttpUrl("http://127.0.0.1:11434")
    ollama_model: str | None = Field(default=None, min_length=1, max_length=160)
    openrouter_api_key: SecretStr | None = None
    openrouter_model: str = Field(default="openrouter/free", min_length=1, max_length=160)
    ai_request_timeout_seconds: float = Field(default=90, ge=1, le=300)
    ai_health_timeout_seconds: float = Field(default=3, ge=0.5, le=10)
    ai_history_message_limit: int = Field(default=40, ge=1, le=100)
    ai_max_messages_per_conversation: int = Field(default=200, ge=2, le=1000)
    ai_max_output_tokens: int = Field(default=1024, ge=64, le=8192)
    ai_max_response_characters: int = Field(default=16000, ge=1000, le=50000)

    embedding_provider: Literal["disabled", "ollama"] = "disabled"
    ollama_embedding_model: str | None = Field(default=None, min_length=1, max_length=160)
    embedding_request_timeout_seconds: float = Field(default=90, ge=1, le=300)
    embedding_health_timeout_seconds: float = Field(default=3, ge=0.5, le=10)
    rag_embedding_batch_size: int = Field(default=16, ge=1, le=64)
    rag_chunk_size_characters: int = Field(default=1200, ge=300, le=4000)
    rag_chunk_overlap_characters: int = Field(default=200, ge=0, le=1000)
    rag_max_extracted_characters: int = Field(default=2_000_000, ge=1000, le=20_000_000)
    rag_max_chunks_per_source: int = Field(default=2000, ge=1, le=10000)
    rag_retrieval_top_k: int = Field(default=6, ge=1, le=12)
    rag_minimum_similarity: float = Field(default=0.25, ge=-1, le=1)
    rag_max_context_characters: int = Field(default=9000, ge=1000, le=20000)
    rag_worker_poll_seconds: float = Field(default=2, ge=0.2, le=30)
    rag_worker_lease_seconds: int = Field(default=300, ge=30, le=1800)
    rag_worker_max_attempts: int = Field(default=3, ge=1, le=10)
    rag_worker_retry_delay_seconds: int = Field(default=15, ge=1, le=3600)

    ocr_provider: Literal["disabled", "tesseract"] = "disabled"
    ocr_languages: str = Field(default="ara+eng", min_length=2, max_length=64)
    ocr_dpi: int = Field(default=200, ge=72, le=400)
    ocr_max_pages: int = Field(default=100, ge=1, le=2000)
    ocr_timeout_seconds: float = Field(default=120, ge=5, le=600)
    ocr_tesseract_cmd: str = Field(default="tesseract", min_length=1, max_length=255)
    ocr_pdftoppm_cmd: str = Field(default="pdftoppm", min_length=1, max_length=255)

    @field_validator("ocr_languages")
    @classmethod
    def validate_ocr_languages(cls, value: str) -> str:
        normalized = value.strip()
        if not normalized or any(not (ch.isalnum() or ch in {"_", "+", "-"}) for ch in normalized):
            raise ValueError(
                "OCR_LANGUAGES must contain only alphanumeric, '+', '-', or '_' characters"
            )
        return normalized

    @field_validator("trusted_proxy_cidrs")
    @classmethod
    def validate_trusted_proxy_cidrs(cls, value: list[str]) -> list[str]:
        validated: list[str] = []
        for raw in value:
            network = ipaddress.ip_network(raw.strip(), strict=False)
            validated.append(str(network))
        return validated

    @field_validator("api_v1_prefix")
    @classmethod
    def validate_api_prefix(cls, value: str) -> str:
        normalized = value.rstrip("/")
        if not normalized.startswith("/"):
            raise ValueError("API_V1_PREFIX must start with '/'")
        return normalized

    @field_validator("database_url")
    @classmethod
    def require_async_postgresql(cls, value: str) -> str:
        normalized = value.strip()
        if normalized.startswith("postgres://"):
            normalized = "postgresql+asyncpg://" + normalized.removeprefix("postgres://")
        elif normalized.startswith("postgresql://"):
            normalized = "postgresql+asyncpg://" + normalized.removeprefix("postgresql://")
        if not normalized.startswith("postgresql+asyncpg://"):
            raise ValueError("DATABASE_URL must use postgresql+asyncpg")
        return normalized

    @field_validator("ollama_model")
    @classmethod
    def normalize_ollama_model(cls, value: str | None) -> str | None:
        if value is None:
            return None
        normalized = value.strip()
        if not normalized or any(character.isspace() for character in normalized):
            raise ValueError("OLLAMA_MODEL must be a non-empty model identifier without spaces")
        return normalized

    @field_validator("openrouter_model")
    @classmethod
    def normalize_openrouter_model(cls, value: str) -> str:
        normalized = value.strip()
        if not normalized or any(character.isspace() for character in normalized):
            raise ValueError("OPENROUTER_MODEL must be a non-empty model identifier without spaces")
        return normalized

    @field_validator("ollama_embedding_model")
    @classmethod
    def normalize_ollama_embedding_model(cls, value: str | None) -> str | None:
        if value is None:
            return None
        normalized = value.strip()
        if not normalized or any(character.isspace() for character in normalized):
            raise ValueError(
                "OLLAMA_EMBEDDING_MODEL must be a non-empty model identifier without spaces"
            )
        return normalized

    @model_validator(mode="after")
    def require_configured_ai_model(self) -> Settings:
        if self.app_env == "production" and not self.admin_cookie_secure:
            raise ValueError("ADMIN_COOKIE_SECURE must be true in production")
        if self.mail_provider == "smtp":
            if self.smtp_host is None or self.smtp_from_email is None:
                raise ValueError("SMTP_HOST and SMTP_FROM_EMAIL are required for SMTP mail")
            if (self.smtp_username is None) != (self.smtp_password is None):
                raise ValueError("SMTP_USERNAME and SMTP_PASSWORD must be configured together")
            if self.smtp_security == "none" and (
                self.app_env == "production"
                or self.smtp_host not in {"localhost", "127.0.0.1", "::1"}
                or self.smtp_password is not None
            ):
                raise ValueError("Unencrypted SMTP is allowed only for local testing")
        if self.ai_provider == "ollama" and self.ollama_model is None:
            raise ValueError("OLLAMA_MODEL is required when AI_PROVIDER=ollama")
        if self.ai_provider == "openrouter" and (
            self.openrouter_api_key is None
            or not self.openrouter_api_key.get_secret_value().strip()
        ):
            raise ValueError("OPENROUTER_API_KEY is required when AI_PROVIDER=openrouter")
        if self.embedding_provider == "ollama" and self.ollama_embedding_model is None:
            raise ValueError("OLLAMA_EMBEDDING_MODEL is required when EMBEDDING_PROVIDER=ollama")
        if self.rag_chunk_overlap_characters >= self.rag_chunk_size_characters:
            raise ValueError(
                "RAG_CHUNK_OVERLAP_CHARACTERS must be smaller than RAG_CHUNK_SIZE_CHARACTERS"
            )
        return self

    @property
    def is_development(self) -> bool:
        return self.app_env == "development"

    def resolve_repository_path(self, value: Path) -> Path:
        return value if value.is_absolute() else REPOSITORY_ROOT / value

    @property
    def resolved_storage_root(self) -> Path:
        return self.resolve_repository_path(self.local_storage_root)


@lru_cache
def get_settings() -> Settings:
    return Settings()  # DATABASE_URL is supplied by the environment.
