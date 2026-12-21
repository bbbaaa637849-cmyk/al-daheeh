from __future__ import annotations

import asyncio
import os
import re
from collections.abc import AsyncIterator
from pathlib import Path

import asyncpg
import httpx
import pytest
import pytest_asyncio
from alembic import command
from alembic.config import Config
from cryptography.hazmat.primitives import serialization
from cryptography.hazmat.primitives.asymmetric.ed25519 import Ed25519PrivateKey
from fastapi import FastAPI
from sqlalchemy import text
from sqlalchemy.engine import make_url

from app.core.config import Settings
from app.main import create_app

REPOSITORY_ROOT = Path(__file__).resolve().parents[3]
TEST_DATABASE_URL = os.environ.get(
    "TEST_DATABASE_URL",
    "postgresql+asyncpg://student_app:student_dev_password@localhost:5432/student_learning_test",
)


@pytest.fixture(scope="session")
def prepared_database() -> None:
    asyncio.run(_ensure_test_database())
    configuration = Config(str(REPOSITORY_ROOT / "services/api/alembic.ini"))
    configuration.set_main_option("sqlalchemy.url", TEST_DATABASE_URL.replace("%", "%%"))
    command.upgrade(configuration, "head")


@pytest.fixture(scope="session")
def jwt_key_paths(tmp_path_factory: pytest.TempPathFactory) -> tuple[Path, Path]:
    key_directory = tmp_path_factory.mktemp("jwt-keys")
    private_path = key_directory / "private.pem"
    public_path = key_directory / "public.pem"
    private_key = Ed25519PrivateKey.generate()
    private_path.write_bytes(
        private_key.private_bytes(
            encoding=serialization.Encoding.PEM,
            format=serialization.PrivateFormat.PKCS8,
            encryption_algorithm=serialization.NoEncryption(),
        )
    )
    public_path.write_bytes(
        private_key.public_key().public_bytes(
            encoding=serialization.Encoding.PEM,
            format=serialization.PublicFormat.SubjectPublicKeyInfo,
        )
    )
    return private_path, public_path


@pytest.fixture(scope="session")
def configured_settings(
    jwt_key_paths: tuple[Path, Path], tmp_path_factory: pytest.TempPathFactory
) -> Settings:
    private_path, public_path = jwt_key_paths
    return Settings(
        _env_file=None,
        app_env="test",
        app_name="Student Learning API",
        app_version="0.1.0",
        log_level="ERROR",
        api_v1_prefix="/api/v1",
        cors_origins=["http://127.0.0.1:8080"],
        database_url=TEST_DATABASE_URL,
        jwt_private_key_path=private_path,
        jwt_public_key_path=public_path,
        local_storage_root=tmp_path_factory.mktemp("storage"),
        max_pdf_upload_bytes=1024 * 1024,
        max_avatar_upload_bytes=1024,
        ai_provider="disabled",
        embedding_provider="disabled",
        mail_provider="disabled",
    )


@pytest.fixture
def test_app(configured_settings: Settings) -> FastAPI:
    return create_app(configured_settings)


@pytest_asyncio.fixture
async def client(
    test_app: FastAPI,
    prepared_database: None,
) -> AsyncIterator[httpx.AsyncClient]:
    del prepared_database
    transport = httpx.ASGITransport(app=test_app, raise_app_exceptions=False)
    async with test_app.router.lifespan_context(test_app):
        async with test_app.state.database.engine.begin() as connection:
            await connection.execute(text("DELETE FROM privacy_deletion_audits"))
            await connection.execute(text("DELETE FROM auth_rate_limit_events"))
            await connection.execute(text("DELETE FROM user_notifications"))
            await connection.execute(text("DELETE FROM notification_campaigns"))
            await connection.execute(text("DELETE FROM notification_group_members"))
            await connection.execute(text("DELETE FROM notification_groups"))
            await connection.execute(text("DELETE FROM admin_audit_events"))
            await connection.execute(text("DELETE FROM lesson_completions"))
            await connection.execute(text("DELETE FROM personal_notes"))
            await connection.execute(text("DELETE FROM saved_questions"))
            await connection.execute(text("DELETE FROM study_sessions"))
            await connection.execute(text("DELETE FROM study_tasks"))
            await connection.execute(text("DELETE FROM quiz_attempt_answers"))
            await connection.execute(text("DELETE FROM quiz_attempt_questions"))
            await connection.execute(text("DELETE FROM quiz_attempts"))
            await connection.execute(text("UPDATE quizzes SET current_revision_id = NULL"))
            await connection.execute(text("DELETE FROM quiz_revision_questions"))
            await connection.execute(text("DELETE FROM quiz_revision_translations"))
            await connection.execute(text("DELETE FROM quiz_revisions"))
            await connection.execute(text("DELETE FROM quizzes"))
            await connection.execute(text("DELETE FROM practice_question_attempts"))
            await connection.execute(text("UPDATE questions SET current_revision_id = NULL"))
            await connection.execute(text("DELETE FROM question_option_translations"))
            await connection.execute(text("DELETE FROM question_options"))
            await connection.execute(text("DELETE FROM question_revision_translations"))
            await connection.execute(text("DELETE FROM question_revisions"))
            await connection.execute(text("DELETE FROM questions"))
            await connection.execute(text("DELETE FROM ai_message_citations"))
            await connection.execute(text("DELETE FROM chunk_embeddings"))
            await connection.execute(text("DELETE FROM document_chunks"))
            await connection.execute(text("DELETE FROM background_jobs"))
            await connection.execute(text("DELETE FROM document_ingestions"))
            await connection.execute(text("DELETE FROM embedding_models"))
            await connection.execute(text("DELETE FROM ai_messages"))
            await connection.execute(text("DELETE FROM ai_conversations"))
            await connection.execute(text("DELETE FROM reading_sync_mutations"))
            await connection.execute(text("DELETE FROM page_bookmarks"))
            await connection.execute(text("DELETE FROM reading_progress"))
            await connection.execute(text("DELETE FROM recent_content_views"))
            await connection.execute(text("DELETE FROM favorites"))
            await connection.execute(text("DELETE FROM content_files"))
            await connection.execute(text("DELETE FROM ocr_jobs"))
            await connection.execute(text("DELETE FROM stored_file_ocr_pages"))
            await connection.execute(text("DELETE FROM stored_files"))
            await connection.execute(text("DELETE FROM content_translations"))
            await connection.execute(text("DELETE FROM content_items"))
            await connection.execute(text("DELETE FROM chapter_translations"))
            await connection.execute(text("DELETE FROM chapters"))
            await connection.execute(text("DELETE FROM educational_category_translations"))
            await connection.execute(text("DELETE FROM educational_categories"))
            await connection.execute(text("DELETE FROM subject_translations"))
            await connection.execute(text("DELETE FROM subjects"))
            await connection.execute(text("DELETE FROM auth_sessions"))
            await connection.execute(text("DELETE FROM password_reset_codes"))
            await connection.execute(text("DELETE FROM user_roles"))
            await connection.execute(text("DELETE FROM users"))
        async with httpx.AsyncClient(
            transport=transport,
            base_url="http://testserver",
        ) as test_client:
            yield test_client


async def _ensure_test_database() -> None:
    url = make_url(TEST_DATABASE_URL)
    database_name = url.database
    if database_name is None or re.fullmatch(r"[A-Za-z0-9_]+", database_name) is None:
        raise RuntimeError("TEST_DATABASE_URL must contain a safe database name.")
    admin_url = url.set(drivername="postgresql", database="postgres")
    connection = await asyncpg.connect(admin_url.render_as_string(hide_password=False))
    try:
        exists = await connection.fetchval(
            "SELECT 1 FROM pg_database WHERE datname = $1",
            database_name,
        )
        if exists is None:
            await connection.execute(f'CREATE DATABASE "{database_name}"')
    finally:
        await connection.close()
