from __future__ import annotations

import logging
from dataclasses import dataclass
from typing import Literal, cast
from uuid import UUID

from sqlalchemy.ext.asyncio import AsyncSession

from app.core.config import Settings
from app.core.errors import NotFoundError
from app.modules.ai.chunking import Chunker, TextChunk
from app.modules.ai.context import BuiltContext, ContextBuilder
from app.modules.ai.errors import (
    EmbeddingUnavailableError,
    RAGContextInsufficientError,
    RAGSourceUnavailableError,
)
from app.modules.ai.models import BackgroundJob
from app.modules.ai.rag_repository import IngestionRecord, RAGRepository
from app.modules.ai.schemas import (
    RAGContentStatusView,
    RAGIngestionStatus,
    RAGIngestionView,
    RAGProcessRequest,
    RAGProcessResult,
    RAGScopeInput,
)
from app.providers.document import DocumentExtractionError, DocumentExtractor, ExtractedSection
from app.providers.embedding import (
    EmbeddingBatch,
    EmbeddingProvider,
    EmbeddingProviderAvailability,
    EmbeddingProviderInvalidResponseError,
    EmbeddingProviderUnavailableError,
)
from app.providers.storage import StorageProvider
from app.providers.vector import VectorModelIdentity, VectorRepository, VectorSearchScope

logger = logging.getLogger(__name__)


@dataclass(frozen=True, slots=True)
class RAGRetrieval:
    context: BuiltContext
    model: VectorModelIdentity


class RAGProcessingError(Exception):
    def __init__(self, *, code: str, detail: str, retryable: bool) -> None:
        super().__init__(detail)
        self.code = code
        self.detail = detail
        self.retryable = retryable


class RAGService:
    def __init__(
        self,
        *,
        repository: RAGRepository,
        vector_repository: VectorRepository,
        embedding_provider: EmbeddingProvider,
        storage: StorageProvider,
        extractor: DocumentExtractor,
        chunker: Chunker,
        context_builder: ContextBuilder,
        session: AsyncSession,
        settings: Settings,
    ) -> None:
        self._repository = repository
        self._vectors = vector_repository
        self._embedding = embedding_provider
        self._storage = storage
        self._extractor = extractor
        self._chunker = chunker
        self._context_builder = context_builder
        self._session = session
        self._settings = settings

    async def embedding_capability(self) -> EmbeddingProviderAvailability:
        return await self._embedding.availability()

    async def process_content(
        self,
        *,
        content_id: UUID,
        requested_by_user_id: UUID,
        request: RAGProcessRequest,
    ) -> RAGProcessResult:
        availability = await self._embedding.availability()
        if (
            not availability.available
            or availability.model_name is None
            or availability.model_version is None
        ):
            raise EmbeddingUnavailableError()
        sources = await self._repository.discover_sources(content_id=content_id, lock_content=True)
        if sources is None:
            raise NotFoundError()
        if not sources:
            raise RAGSourceUnavailableError()
        for source in sources:
            active = await self._repository.current_ingestion(source)
            if active is not None:
                continue
            unchanged = await self._repository.completed_unchanged(
                source,
                extractor_version=self._extractor.version,
                chunker_version=self._chunker.version,
                embedding_provider_name=availability.provider_name,
                embedding_model_name=availability.model_name,
                embedding_model_version=availability.model_version,
            )
            if unchanged is not None and not request.force:
                continue
            await self._repository.enqueue(
                source,
                requested_by_user_id=requested_by_user_id,
                extractor_version=self._extractor.version,
                chunker_version=self._chunker.version,
                max_attempts=self._settings.rag_worker_max_attempts,
            )
        await self._session.commit()
        status = await self.content_status(content_id=content_id)
        return RAGProcessResult(content_id=content_id, items=status.items)

    async def content_status(self, *, content_id: UUID) -> RAGContentStatusView:
        records = await self._repository.list_ingestions(content_id=content_id)
        if records is None:
            raise NotFoundError()
        return RAGContentStatusView(
            content_id=content_id,
            items=[_ingestion_view(record) for record in records],
        )

    async def remove_content(self, *, content_id: UUID) -> None:
        if not await self._repository.delete_content_ingestions(content_id=content_id):
            raise NotFoundError()
        await self._session.commit()

    async def retrieve(
        self,
        *,
        question: str,
        scope_input: RAGScopeInput,
    ) -> RAGRetrieval:
        scope = VectorSearchScope(
            subject_id=scope_input.subject_id,
            content_ids=tuple(scope_input.content_ids),
        )
        if not await self._repository.validate_student_scope(scope):
            raise NotFoundError()
        try:
            batch = await self._embedding.embed((question,))
        except EmbeddingProviderUnavailableError as error:
            raise EmbeddingUnavailableError() from error
        except EmbeddingProviderInvalidResponseError as error:
            raise EmbeddingUnavailableError() from error
        model = _model_identity(batch)
        results = await self._vectors.search(
            query_vector=batch.vectors[0],
            model=model,
            scope=scope,
            limit=self._settings.rag_retrieval_top_k,
        )
        relevant = [
            result
            for result in results
            if result.similarity >= self._settings.rag_minimum_similarity
        ]
        built = self._context_builder.build(relevant)
        if not built.provider_items:
            raise RAGContextInsufficientError()
        return RAGRetrieval(context=built, model=model)

    async def run_next_job(self, *, worker_id: str) -> bool:
        job = await self._repository.claim_next_job(
            worker_id=worker_id,
            lease_seconds=self._settings.rag_worker_lease_seconds,
        )
        if job is None:
            await self._session.commit()
            return False
        job_id = job.id
        await self._session.commit()
        try:
            chunks = await self._extract_and_chunk(job)
            vectors, model = await self._embed_chunks(chunks)
            await self._repository.complete_job(
                job=job,
                chunks=chunks,
                vectors=vectors,
                model=model,
            )
            await self._session.commit()
        except RAGProcessingError as error:
            await self._session.rollback()
            persisted_job = await self._session.get(BackgroundJob, job_id)
            if persisted_job is not None:
                await self._repository.fail_job(
                    job=persisted_job,
                    code=error.code,
                    detail=error.detail,
                    retryable=error.retryable,
                    retry_delay_seconds=self._settings.rag_worker_retry_delay_seconds,
                )
                await self._session.commit()
        except Exception:
            await self._session.rollback()
            logger.exception("Unexpected RAG ingestion failure", extra={"job_id": str(job_id)})
            persisted_job = await self._session.get(BackgroundJob, job_id)
            if persisted_job is not None:
                await self._repository.fail_job(
                    job=persisted_job,
                    code="ingestion_internal_error",
                    detail="The ingestion worker could not complete this document.",
                    retryable=False,
                    retry_delay_seconds=self._settings.rag_worker_retry_delay_seconds,
                )
                await self._session.commit()
        return True

    async def _extract_and_chunk(self, job: BackgroundJob) -> tuple[TextChunk, ...]:
        source = await self._repository.load_source(ingestion_id=job.ingestion_id)
        if source is None:
            raise RAGProcessingError(
                code="ingestion_source_changed",
                detail="The source changed or was removed before processing.",
                retryable=False,
            )
        try:
            if source.source_kind == "body" and source.body is not None:
                sections = self._extractor.extract_text(source.body)
            elif source.ocr_pages:
                sections = tuple(
                    ExtractedSection(text=text, page_number=page_number)
                    for page_number, text in source.ocr_pages
                )
            elif (
                source.storage_key is not None
                and source.size_bytes is not None
                and await self._storage.exists(source.storage_key)
            ):
                sections = await self._extractor.extract_pdf(
                    self._storage.iter_range(
                        source.storage_key,
                        start=0,
                        end_inclusive=source.size_bytes - 1,
                    ),
                    expected_size_bytes=source.size_bytes,
                    max_size_bytes=self._settings.max_pdf_upload_bytes,
                )
            else:
                raise RAGProcessingError(
                    code="ingestion_file_missing",
                    detail="The validated PDF bytes are not available in local storage.",
                    retryable=False,
                )
        except DocumentExtractionError as error:
            raise RAGProcessingError(
                code="document_extraction_failed",
                detail=str(error),
                retryable=False,
            ) from error
        extracted_characters = sum(len(section.text) for section in sections)
        if not sections:
            raise RAGProcessingError(
                code="document_has_no_text",
                detail="No searchable text could be extracted from this source.",
                retryable=False,
            )
        if extracted_characters > self._settings.rag_max_extracted_characters:
            raise RAGProcessingError(
                code="document_text_limit_exceeded",
                detail="The extracted text exceeds the configured ingestion limit.",
                retryable=False,
            )
        chunks = self._chunker.chunk(sections)
        if not chunks:
            raise RAGProcessingError(
                code="document_has_no_chunks",
                detail="No searchable chunks could be created from this source.",
                retryable=False,
            )
        if len(chunks) > self._settings.rag_max_chunks_per_source:
            raise RAGProcessingError(
                code="document_chunk_limit_exceeded",
                detail="The document exceeds the configured chunk-count limit.",
                retryable=False,
            )
        return chunks

    async def _embed_chunks(
        self, chunks: tuple[TextChunk, ...]
    ) -> tuple[tuple[tuple[float, ...], ...], VectorModelIdentity]:
        vectors: list[tuple[float, ...]] = []
        identity: VectorModelIdentity | None = None
        batch_size = self._settings.rag_embedding_batch_size
        for start in range(0, len(chunks), batch_size):
            texts = tuple(chunk.text for chunk in chunks[start : start + batch_size])
            try:
                batch = await self._embedding.embed(texts)
            except EmbeddingProviderUnavailableError as error:
                raise RAGProcessingError(
                    code="embedding_provider_unavailable",
                    detail="The local embedding provider is temporarily unavailable.",
                    retryable=True,
                ) from error
            except EmbeddingProviderInvalidResponseError as error:
                raise RAGProcessingError(
                    code="embedding_provider_invalid_response",
                    detail="The local embedding provider returned invalid vectors.",
                    retryable=True,
                ) from error
            candidate = _model_identity(batch)
            if identity is None:
                identity = candidate
            elif identity != candidate:
                raise RAGProcessingError(
                    code="embedding_model_changed",
                    detail="The embedding model identity changed during ingestion.",
                    retryable=True,
                )
            vectors.extend(batch.vectors)
        if identity is None:  # pragma: no cover - chunks are validated above
            raise RuntimeError("No embedding batch was created.")
        return tuple(vectors), identity


def _model_identity(batch: EmbeddingBatch) -> VectorModelIdentity:
    return VectorModelIdentity(
        provider_name=batch.provider_name,
        model_name=batch.model_name,
        model_version=batch.model_version,
        dimensions=batch.dimensions,
    )


def _ingestion_view(record: IngestionRecord) -> RAGIngestionView:
    ingestion = record.ingestion
    model = record.embedding_model
    source_id = cast(
        UUID,
        ingestion.content_file_id
        if ingestion.source_kind == "pdf"
        else ingestion.content_translation_id,
    )
    return RAGIngestionView(
        id=ingestion.id,
        content_id=ingestion.content_id,
        source_kind=cast(Literal["pdf", "body"], ingestion.source_kind),
        source_id=source_id,
        locale=cast(Literal["en", "ar"], ingestion.locale),
        source_sha256=ingestion.source_sha256,
        status=cast(RAGIngestionStatus, ingestion.status),
        chunk_count=ingestion.chunk_count,
        embedding_provider_name=model.provider_name if model is not None else None,
        embedding_model_name=model.model_name if model is not None else None,
        embedding_model_version=model.model_version if model is not None else None,
        error_code=ingestion.error_code,
        error_detail=ingestion.error_detail,
        created_at=ingestion.created_at,
        started_at=ingestion.started_at,
        completed_at=ingestion.completed_at,
    )
