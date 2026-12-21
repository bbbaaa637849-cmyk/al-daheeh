import pytest
from pydantic import SecretStr, ValidationError

from app.core.config import Settings


def test_database_must_be_postgresql() -> None:
    with pytest.raises(ValidationError, match=r"postgresql\+asyncpg"):
        Settings(database_url="sqlite+aiosqlite:///test.db")


def test_database_url_normalizes_standard_postgresql_schemes() -> None:
    from_postgres = Settings(database_url="postgres://user:pass@localhost:5432/database")
    from_postgresql = Settings(database_url="postgresql://user:pass@localhost:5432/database")

    assert from_postgres.database_url == "postgresql+asyncpg://user:pass@localhost:5432/database"
    assert from_postgresql.database_url == "postgresql+asyncpg://user:pass@localhost:5432/database"


def test_api_prefix_is_normalized() -> None:
    settings = Settings(
        database_url="postgresql+asyncpg://user:pass@localhost/database",
        api_v1_prefix="/api/v1/",
    )

    assert settings.api_v1_prefix == "/api/v1"


def test_ollama_provider_requires_a_backend_model_identifier() -> None:
    with pytest.raises(ValidationError, match="OLLAMA_MODEL"):
        Settings(
            database_url="postgresql+asyncpg://user:pass@localhost/database",
            ai_provider="ollama",
        )


def test_openrouter_requires_backend_key_and_keeps_local_default() -> None:
    settings = Settings(
        _env_file=None, database_url="postgresql+asyncpg://user:pass@localhost/database"
    )
    assert settings.ai_provider == "disabled"
    assert settings.openrouter_model == "openrouter/free"

    with pytest.raises(ValidationError, match="OPENROUTER_API_KEY"):
        Settings(
            _env_file=None,
            database_url="postgresql+asyncpg://user:pass@localhost/database",
            ai_provider="openrouter",
        )
    with pytest.raises(ValidationError, match="OPENROUTER_API_KEY"):
        Settings(
            _env_file=None,
            database_url="postgresql+asyncpg://user:pass@localhost/database",
            ai_provider="openrouter",
            openrouter_api_key=SecretStr("  "),
        )
    with pytest.raises(ValidationError, match="OPENROUTER_MODEL"):
        Settings(
            _env_file=None,
            database_url="postgresql+asyncpg://user:pass@localhost/database",
            ai_provider="openrouter",
            openrouter_api_key=SecretStr("test-key"),
            openrouter_model="bad model",
        )

    configured = Settings(
        _env_file=None,
        database_url="postgresql+asyncpg://user:pass@localhost/database",
        ai_provider="openrouter",
        openrouter_api_key=SecretStr("test-key"),
    )
    assert configured.openrouter_model == "openrouter/free"
    assert "test-key" not in repr(configured)


def test_ollama_embedding_provider_requires_model_and_valid_chunk_overlap() -> None:
    with pytest.raises(ValidationError, match="OLLAMA_EMBEDDING_MODEL"):
        Settings(
            database_url="postgresql+asyncpg://user:pass@localhost/database",
            embedding_provider="ollama",
        )

    with pytest.raises(ValidationError, match="RAG_CHUNK_OVERLAP"):
        Settings(
            database_url="postgresql+asyncpg://user:pass@localhost/database",
            rag_chunk_size_characters=300,
            rag_chunk_overlap_characters=300,
        )


def test_production_requires_secure_admin_refresh_cookie() -> None:
    with pytest.raises(ValidationError, match="ADMIN_COOKIE_SECURE"):
        Settings(
            database_url="postgresql+asyncpg://user:pass@localhost/database",
            app_env="production",
            admin_cookie_secure=False,
        )

    settings = Settings(
        database_url="postgresql+asyncpg://user:pass@localhost/database",
        app_env="production",
        admin_cookie_secure=True,
    )
    assert settings.admin_cookie_secure
