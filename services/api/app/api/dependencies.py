from __future__ import annotations

from collections.abc import AsyncIterator
from typing import Annotated, cast
from uuid import UUID, uuid4

from fastapi import Depends, Request
from fastapi.security import HTTPAuthorizationCredentials, HTTPBearer
from sqlalchemy import event
from sqlalchemy.ext.asyncio import AsyncSession

from app.core.errors import ForbiddenError, UnauthorizedError
from app.core.security import AuthSecurity
from app.db.database import Database
from app.modules.admin.models import AdminAuditEvent
from app.modules.admin.repository import AdminDashboardRepository
from app.modules.admin.service import AdminDashboardService
from app.modules.ai.chunking import DeterministicTextChunker
from app.modules.ai.context import BoundedContextBuilder
from app.modules.ai.rag_repository import PostgresVectorRepository, RAGRepository
from app.modules.ai.rag_service import RAGService
from app.modules.ai.repository import AIRepository
from app.modules.ai.service import AIService
from app.modules.assessments.quiz_repository import QuizRepository
from app.modules.assessments.quiz_service import QuizService
from app.modules.assessments.repository import QuestionRepository
from app.modules.assessments.service import QuestionService
from app.modules.auth.entities import Principal
from app.modules.auth.password_reset_repository import PasswordResetRepository
from app.modules.auth.repository import AuthSessionRepository
from app.modules.auth.service import AuthenticationService
from app.modules.calculator.service import CalculatorService
from app.modules.catalog.repository import CatalogRepository
from app.modules.catalog.service import CatalogService
from app.modules.files.ocr_service import FileOcrService
from app.modules.files.repository import FileRepository
from app.modules.files.service import FileService
from app.modules.library.repository import LibraryRepository
from app.modules.library.service import LibraryService
from app.modules.planner.repository import PlannerRepository
from app.modules.planner.service import PlannerService
from app.modules.progress.repository import ProgressRepository
from app.modules.progress.service import ProgressService
from app.modules.system.service import SystemService
from app.modules.users.repository import UserRepository
from app.modules.users.service import UserService
from app.providers.ai import AIProvider
from app.providers.document import DocumentExtractor
from app.providers.email import EmailSender
from app.providers.embedding import EmbeddingProvider
from app.providers.ocr import OcrProvider
from app.providers.storage import StorageProvider

bearer_scheme = HTTPBearer(auto_error=False, scheme_name="BearerAuth")


def get_database(request: Request) -> Database:
    return cast(Database, request.app.state.database)


def get_security(request: Request) -> AuthSecurity:
    return cast(AuthSecurity, request.app.state.security)


def get_storage(request: Request) -> StorageProvider:
    return cast(StorageProvider, request.app.state.storage)


def get_ai_provider(request: Request) -> AIProvider:
    return cast(AIProvider, request.app.state.ai_provider)


def get_embedding_provider(request: Request) -> EmbeddingProvider:
    return cast(EmbeddingProvider, request.app.state.embedding_provider)


def get_email_sender(request: Request) -> EmailSender:
    return cast(EmailSender, request.app.state.email_sender)


def get_document_extractor(request: Request) -> DocumentExtractor:
    return cast(DocumentExtractor, request.app.state.document_extractor)


def get_ocr_provider(request: Request) -> OcrProvider:
    return cast(OcrProvider, request.app.state.ocr_provider)


async def get_session(
    request: Request,
    database: Annotated[Database, Depends(get_database)],
) -> AsyncIterator[AsyncSession]:
    async with database.session_factory() as session:
        if request.method in {"POST", "PUT", "PATCH", "DELETE"} and request.url.path.startswith(
            request.app.state.settings.api_v1_prefix + "/admin/"
        ):
            recorded = False

            def record_admin_change(sync_session: object) -> None:
                nonlocal recorded
                actor_id = getattr(request.state, "admin_actor_id", None)
                if recorded or actor_id is None:
                    return
                recorded = True
                target_id = None
                for value in request.path_params.values():
                    if isinstance(value, UUID):
                        target_id = value
                route = request.scope.get("route")
                route_path = getattr(route, "path", request.url.path)
                session.sync_session.add(
                    AdminAuditEvent(
                        id=uuid4(),
                        actor_id=actor_id,
                        action=request.method,
                        route=route_path,
                        target_id=target_id,
                        request_id=request.state.request_id,
                    )
                )

            event.listen(session.sync_session, "before_commit", record_admin_change)
        try:
            yield session
        except Exception:
            await session.rollback()
            raise


def get_system_service(request: Request) -> SystemService:
    return SystemService(
        database=get_database(request),
        settings=request.app.state.settings,
    )


def get_rag_service(
    request: Request,
    session: Annotated[AsyncSession, Depends(get_session)],
    embedding_provider: Annotated[EmbeddingProvider, Depends(get_embedding_provider)],
    extractor: Annotated[DocumentExtractor, Depends(get_document_extractor)],
    storage: Annotated[StorageProvider, Depends(get_storage)],
) -> RAGService:
    settings = request.app.state.settings
    return RAGService(
        repository=RAGRepository(session),
        vector_repository=PostgresVectorRepository(session),
        embedding_provider=embedding_provider,
        storage=storage,
        extractor=extractor,
        chunker=DeterministicTextChunker(
            size_characters=settings.rag_chunk_size_characters,
            overlap_characters=settings.rag_chunk_overlap_characters,
        ),
        context_builder=BoundedContextBuilder(max_characters=settings.rag_max_context_characters),
        session=session,
        settings=settings,
    )


def get_ai_service(
    request: Request,
    session: Annotated[AsyncSession, Depends(get_session)],
    provider: Annotated[AIProvider, Depends(get_ai_provider)],
    rag_service: Annotated[RAGService, Depends(get_rag_service)],
) -> AIService:
    return AIService(
        repository=AIRepository(session),
        provider=provider,
        rag=rag_service,
        session=session,
        settings=request.app.state.settings,
    )


def get_calculator_service() -> CalculatorService:
    return CalculatorService()


def get_authentication_service(
    request: Request,
    session: Annotated[AsyncSession, Depends(get_session)],
    security: Annotated[AuthSecurity, Depends(get_security)],
    email_sender: Annotated[EmailSender, Depends(get_email_sender)],
) -> AuthenticationService:
    return AuthenticationService(
        users=UserRepository(session),
        sessions=AuthSessionRepository(session),
        reset_codes=PasswordResetRepository(session),
        database_session=session,
        security=security,
        email_sender=email_sender,
        settings=request.app.state.settings,
    )


def get_user_service(
    request: Request,
    session: Annotated[AsyncSession, Depends(get_session)],
    security: Annotated[AuthSecurity, Depends(get_security)],
    storage: Annotated[StorageProvider, Depends(get_storage)],
) -> UserService:
    return UserService(
        repository=UserRepository(session),
        session=session,
        storage=storage,
        settings=request.app.state.settings,
        security=security,
    )


def get_admin_dashboard_service(
    session: Annotated[AsyncSession, Depends(get_session)],
) -> AdminDashboardService:
    return AdminDashboardService(AdminDashboardRepository(session))


def get_catalog_service(
    session: Annotated[AsyncSession, Depends(get_session)],
) -> CatalogService:
    return CatalogService(
        catalog=CatalogRepository(session),
        files=FileRepository(session),
        session=session,
    )


def get_planner_service(
    session: Annotated[AsyncSession, Depends(get_session)],
    catalog: Annotated[CatalogService, Depends(get_catalog_service)],
) -> PlannerService:
    return PlannerService(repository=PlannerRepository(session), catalog=catalog, session=session)


def get_progress_service(
    session: Annotated[AsyncSession, Depends(get_session)],
    catalog: Annotated[CatalogService, Depends(get_catalog_service)],
) -> ProgressService:
    return ProgressService(repository=ProgressRepository(session), catalog=catalog, session=session)


def get_question_service(
    session: Annotated[AsyncSession, Depends(get_session)],
    catalog: Annotated[CatalogService, Depends(get_catalog_service)],
    storage: Annotated[StorageProvider, Depends(get_storage)],
) -> QuestionService:
    return QuestionService(
        questions=QuestionRepository(session),
        catalog=catalog,
        session=session,
        storage=storage,
    )


def get_quiz_service(
    session: Annotated[AsyncSession, Depends(get_session)],
    catalog: Annotated[CatalogService, Depends(get_catalog_service)],
) -> QuizService:
    return QuizService(
        quizzes=QuizRepository(session),
        questions=QuestionRepository(session),
        catalog=catalog,
        session=session,
    )


def get_file_service(
    request: Request,
    session: Annotated[AsyncSession, Depends(get_session)],
    storage: Annotated[StorageProvider, Depends(get_storage)],
) -> FileService:
    return FileService(
        files=FileRepository(session),
        catalog=CatalogRepository(session),
        storage=storage,
        session=session,
        settings=request.app.state.settings,
    )


def get_file_ocr_service(
    request: Request,
    session: Annotated[AsyncSession, Depends(get_session)],
    storage: Annotated[StorageProvider, Depends(get_storage)],
    ocr_provider: Annotated[OcrProvider, Depends(get_ocr_provider)],
) -> FileOcrService:
    return FileOcrService(
        files=FileRepository(session),
        catalog=CatalogRepository(session),
        storage=storage,
        ocr_provider=ocr_provider,
        session=session,
        settings=request.app.state.settings,
    )


def get_library_service(
    request: Request,
    session: Annotated[AsyncSession, Depends(get_session)],
    storage: Annotated[StorageProvider, Depends(get_storage)],
) -> LibraryService:
    file_service = FileService(
        files=FileRepository(session),
        catalog=CatalogRepository(session),
        storage=storage,
        session=session,
        settings=request.app.state.settings,
    )
    return LibraryService(
        repository=LibraryRepository(session),
        files=file_service,
        catalog=CatalogService(
            catalog=CatalogRepository(session), files=FileRepository(session), session=session
        ),
        session=session,
    )


async def get_current_principal(
    credentials: Annotated[
        HTTPAuthorizationCredentials | None,
        Depends(bearer_scheme),
    ],
    service: Annotated[AuthenticationService, Depends(get_authentication_service)],
) -> Principal:
    if credentials is None:
        raise UnauthorizedError()
    return await service.authenticate_access_token(credentials.credentials)


async def require_admin(
    request: Request,
    principal: Annotated[Principal, Depends(get_current_principal)],
) -> Principal:
    if "admin" not in principal.user.roles:
        raise ForbiddenError()
    request.state.admin_actor_id = principal.user.id
    return principal
