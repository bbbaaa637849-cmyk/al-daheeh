from __future__ import annotations

import asyncio
from logging.config import fileConfig

from alembic import context
from sqlalchemy import pool
from sqlalchemy.ext.asyncio import async_engine_from_config

from app.core.config import get_settings
from app.db.base import Base
from app.modules.admin.models import AdminAuditEvent  # noqa: F401
from app.modules.ai.models import (  # noqa: F401
    AIConversation,
    AIMessageCitation,
    AIMessageRecord,
    BackgroundJob,
    ChunkEmbedding,
    DocumentChunk,
    DocumentIngestion,
    EmbeddingModel,
)
from app.modules.assessments.models import (  # noqa: F401
    PracticeQuestionAttempt,
    AssessmentMedia,
    Question,
    QuestionGroup,
    QuestionGroupTranslation,
    QuestionOption,
    QuestionOptionTranslation,
    QuestionRevision,
    QuestionRevisionTranslation,
    Quiz,
    QuizAttempt,
    QuizAttemptAnswer,
    QuizAttemptQuestion,
    QuizRevision,
    QuizRevisionQuestion,
    QuizRevisionTranslation,
    SavedQuestion,
)
from app.modules.auth.models import (  # noqa: F401
    AuthRateLimitEvent,
    AuthSession,
    PasswordResetCode,
)
from app.modules.catalog.models import (  # noqa: F401
    Chapter,
    ChapterTranslation,
    ContentItem,
    ContentTranslation,
    EducationalCategory,
    EducationalCategoryTranslation,
    GradeLevel,
    GradeSubject,
    Subject,
    SubjectTranslation,
)
from app.modules.files.models import (  # noqa: F401
    ContentFile,
    Favorite,
    OcrJob,
    RecentContentView,
    StoredFile,
    StoredFileOcrPage,
)
from app.modules.library.models import (  # noqa: F401
    PageBookmark,
    PersonalNote,
    ReadingProgress,
    ReadingSyncMutation,
)
from app.modules.notifications.models import (  # noqa: F401
    NotificationCampaign,
    NotificationGroup,
    NotificationGroupMember,
    UserNotification,
)
from app.modules.planner.models import StudySession, StudyTask  # noqa: F401
from app.modules.progress.models import LessonCompletion  # noqa: F401
from app.modules.users.models import (  # noqa: F401
    PrivacyDeletionAudit,
    Role,
    User,
    UserRole,
)

config = context.config
if config.config_file_name is not None:
    fileConfig(config.config_file_name)

target_metadata = Base.metadata


def database_url() -> str:
    configured = config.get_main_option("sqlalchemy.url")
    return configured or get_settings().database_url


def run_migrations_offline() -> None:
    context.configure(
        url=database_url(),
        target_metadata=target_metadata,
        literal_binds=True,
        dialect_opts={"paramstyle": "named"},
        compare_type=True,
    )
    with context.begin_transaction():
        context.run_migrations()


def do_run_migrations(connection: object) -> None:
    context.configure(connection=connection, target_metadata=target_metadata, compare_type=True)
    with context.begin_transaction():
        context.run_migrations()


async def run_async_migrations() -> None:
    configuration = config.get_section(config.config_ini_section, {})
    configuration["sqlalchemy.url"] = database_url()
    connectable = async_engine_from_config(
        configuration,
        prefix="sqlalchemy.",
        poolclass=pool.NullPool,
    )
    async with connectable.connect() as connection:
        await connection.run_sync(do_run_migrations)
    await connectable.dispose()


def run_migrations_online() -> None:
    asyncio.run(run_async_migrations())


if context.is_offline_mode():
    run_migrations_offline()
else:
    run_migrations_online()
