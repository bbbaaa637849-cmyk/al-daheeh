from __future__ import annotations

import hashlib
from dataclasses import dataclass
from datetime import UTC, datetime, timedelta
from uuid import UUID, uuid4

from sqlalchemy import and_, case, delete, or_, select, update
from sqlalchemy.dialects.postgresql import insert
from sqlalchemy.ext.asyncio import AsyncSession

from app.modules.ai.chunking import TextChunk
from app.modules.ai.models import (
    BackgroundJob,
    ChunkEmbedding,
    DocumentChunk,
    DocumentIngestion,
    EmbeddingModel,
)
from app.modules.catalog.models import ContentItem, ContentTranslation, Subject
from app.modules.catalog.repository import published_content_conditions
from app.modules.files.models import ContentFile, StoredFile, StoredFileOcrPage
from app.providers.vector import (
    VectorModelIdentity,
    VectorRepository,
    VectorSearchResult,
    VectorSearchScope,
)


@dataclass(frozen=True, slots=True)
class IndexableSource:
    content_id: UUID
    source_kind: str
    source_id: UUID
    locale: str
    source_sha256: str
    body: str | None = None
    stored_file_id: UUID | None = None
    storage_key: str | None = None
    size_bytes: int | None = None
    ocr_pages: tuple[tuple[int, str], ...] = ()


@dataclass(frozen=True, slots=True)
class IngestionRecord:
    ingestion: DocumentIngestion
    embedding_model: EmbeddingModel | None


class RAGRepository:
    def __init__(self, session: AsyncSession) -> None:
        self._session = session

    async def discover_sources(
        self, *, content_id: UUID, lock_content: bool = False
    ) -> list[IndexableSource] | None:
        content_statement = select(ContentItem).where(ContentItem.id == content_id)
        if lock_content:
            content_statement = content_statement.with_for_update()
        content = (await self._session.scalars(content_statement)).one_or_none()
        if content is None:
            return None

        translations = list(
            (
                await self._session.scalars(
                    select(ContentTranslation)
                    .where(ContentTranslation.content_id == content_id)
                    .order_by(ContentTranslation.locale, ContentTranslation.id)
                )
            ).all()
        )
        file_rows = (
            await self._session.execute(
                select(ContentFile, StoredFile)
                .join(StoredFile, StoredFile.id == ContentFile.file_id)
                .where(
                    ContentFile.content_id == content_id,
                    StoredFile.state == "ready",
                    or_(
                        StoredFile.text_available.is_(True),
                        StoredFile.ocr_status == "completed",
                    ),
                )
                .order_by(ContentFile.locale, ContentFile.sort_order, ContentFile.id)
            )
        ).all()
        sources = [
            IndexableSource(
                content_id=content_id,
                source_kind="body",
                source_id=translation.id,
                locale=translation.locale,
                source_sha256=hashlib.sha256(translation.body.strip().encode("utf-8")).hexdigest(),
                body=translation.body.strip(),
            )
            for translation in translations
            if translation.body is not None and translation.body.strip()
        ]
        sources.extend(
            IndexableSource(
                content_id=content_id,
                source_kind="pdf",
                source_id=association.id,
                locale=association.locale,
                source_sha256=stored.sha256,
                stored_file_id=stored.id,
                storage_key=stored.storage_key,
                size_bytes=stored.size_bytes,
            )
            for association, stored in file_rows
        )
        return sources

    async def current_ingestion(self, source: IndexableSource) -> DocumentIngestion | None:
        source_column = (
            DocumentIngestion.content_file_id
            if source.source_kind == "pdf"
            else DocumentIngestion.content_translation_id
        )
        return (
            await self._session.scalars(
                select(DocumentIngestion)
                .where(
                    source_column == source.source_id,
                    DocumentIngestion.status.in_(("queued", "processing")),
                )
                .order_by(DocumentIngestion.created_at.desc(), DocumentIngestion.id.desc())
                .limit(1)
            )
        ).one_or_none()

    async def completed_unchanged(
        self,
        source: IndexableSource,
        *,
        extractor_version: str,
        chunker_version: str,
        embedding_provider_name: str,
        embedding_model_name: str,
        embedding_model_version: str,
    ) -> DocumentIngestion | None:
        source_column = (
            DocumentIngestion.content_file_id
            if source.source_kind == "pdf"
            else DocumentIngestion.content_translation_id
        )
        return (
            await self._session.scalars(
                select(DocumentIngestion)
                .join(
                    EmbeddingModel,
                    EmbeddingModel.id == DocumentIngestion.embedding_model_id,
                )
                .where(
                    source_column == source.source_id,
                    DocumentIngestion.source_sha256 == source.source_sha256,
                    DocumentIngestion.extractor_version == extractor_version,
                    DocumentIngestion.chunker_version == chunker_version,
                    DocumentIngestion.status == "completed",
                    EmbeddingModel.provider_name == embedding_provider_name,
                    EmbeddingModel.model_name == embedding_model_name,
                    EmbeddingModel.model_version == embedding_model_version,
                )
                .order_by(DocumentIngestion.created_at.desc(), DocumentIngestion.id.desc())
                .limit(1)
            )
        ).one_or_none()

    async def enqueue(
        self,
        source: IndexableSource,
        *,
        requested_by_user_id: UUID,
        extractor_version: str,
        chunker_version: str,
        max_attempts: int,
    ) -> DocumentIngestion:
        ingestion = DocumentIngestion(
            id=uuid4(),
            content_id=source.content_id,
            content_file_id=source.source_id if source.source_kind == "pdf" else None,
            stored_file_id=source.stored_file_id,
            content_translation_id=source.source_id if source.source_kind == "body" else None,
            requested_by_user_id=requested_by_user_id,
            source_kind=source.source_kind,
            locale=source.locale,
            source_sha256=source.source_sha256,
            extractor_version=extractor_version,
            chunker_version=chunker_version,
            status="queued",
        )
        self._session.add(ingestion)
        await self._session.flush()

        job = BackgroundJob(
            id=uuid4(),
            job_type="rag_ingestion",
            ingestion_id=ingestion.id,
            status="queued",
            max_attempts=max_attempts,
        )
        self._session.add(job)
        await self._session.flush()
        return ingestion

    async def list_ingestions(self, *, content_id: UUID) -> list[IngestionRecord] | None:
        exists = await self._session.scalar(
            select(ContentItem.id).where(ContentItem.id == content_id)
        )
        if exists is None:
            return None
        rows = (
            await self._session.execute(
                select(DocumentIngestion, EmbeddingModel)
                .outerjoin(
                    EmbeddingModel,
                    EmbeddingModel.id == DocumentIngestion.embedding_model_id,
                )
                .where(DocumentIngestion.content_id == content_id)
                .order_by(DocumentIngestion.created_at.desc(), DocumentIngestion.id.desc())
                .limit(100)
            )
        ).all()
        return [IngestionRecord(ingestion=row[0], embedding_model=row[1]) for row in rows]

    async def delete_content_ingestions(self, *, content_id: UUID) -> bool:
        exists = await self._session.scalar(
            select(ContentItem.id).where(ContentItem.id == content_id).with_for_update()
        )
        if exists is None:
            return False
        await self._session.execute(
            delete(DocumentIngestion).where(DocumentIngestion.content_id == content_id)
        )
        return True

    async def validate_student_scope(self, scope: VectorSearchScope) -> bool:
        if scope.subject_id is not None:
            subject = await self._session.scalar(
                select(Subject.id).where(
                    Subject.id == scope.subject_id,
                    Subject.status == "published",
                )
            )
            return subject is not None
        accessible = set(
            (
                await self._session.scalars(
                    select(ContentItem.id).where(
                        ContentItem.id.in_(scope.content_ids),
                        *published_content_conditions(),
                    )
                )
            ).all()
        )
        return accessible == set(scope.content_ids)

    async def claim_next_job(self, *, worker_id: str, lease_seconds: int) -> BackgroundJob | None:
        now = datetime.now(UTC)
        statement = (
            select(BackgroundJob)
            .where(
                or_(
                    and_(
                        BackgroundJob.status == "queued",
                        BackgroundJob.available_at <= now,
                    ),
                    and_(
                        BackgroundJob.status == "processing",
                        BackgroundJob.leased_until < now,
                    ),
                )
            )
            .order_by(BackgroundJob.available_at, BackgroundJob.created_at, BackgroundJob.id)
            .limit(1)
            .with_for_update(skip_locked=True)
        )
        job = (await self._session.scalars(statement)).one_or_none()
        if job is None:
            return None
        ingestion = await self._session.get(DocumentIngestion, job.ingestion_id)
        if ingestion is None:
            await self._session.delete(job)
            await self._session.flush()
            return None
        job.status = "processing"
        job.attempts += 1
        job.lease_owner = worker_id
        job.leased_until = now + timedelta(seconds=lease_seconds)
        job.updated_at = now
        ingestion.status = "processing"
        ingestion.started_at = now
        ingestion.error_code = None
        ingestion.error_detail = None
        await self._session.flush()
        return job

    async def load_source(self, *, ingestion_id: UUID) -> IndexableSource | None:
        ingestion = await self._session.get(DocumentIngestion, ingestion_id)
        if ingestion is None:
            return None
        if ingestion.source_kind == "body" and ingestion.content_translation_id is not None:
            translation = await self._session.get(
                ContentTranslation, ingestion.content_translation_id
            )
            if (
                translation is None
                or translation.content_id != ingestion.content_id
                or translation.body is None
                or not translation.body.strip()
            ):
                return None
            body = translation.body.strip()
            if hashlib.sha256(body.encode("utf-8")).hexdigest() != ingestion.source_sha256:
                return None
            return IndexableSource(
                content_id=ingestion.content_id,
                source_kind="body",
                source_id=translation.id,
                locale=translation.locale,
                source_sha256=ingestion.source_sha256,
                body=body,
            )
        if (
            ingestion.source_kind == "pdf"
            and ingestion.content_file_id is not None
            and ingestion.stored_file_id is not None
        ):
            association = await self._session.get(ContentFile, ingestion.content_file_id)
            stored = await self._session.get(StoredFile, ingestion.stored_file_id)
            if (
                association is None
                or stored is None
                or association.content_id != ingestion.content_id
                or association.file_id != stored.id
                or stored.state != "ready"
                or stored.sha256 != ingestion.source_sha256
            ):
                return None
            ocr_pages: tuple[tuple[int, str], ...] = ()
            if not stored.text_available and stored.ocr_status == "completed":
                ocr_rows = list(
                    (
                        await self._session.scalars(
                            select(StoredFileOcrPage)
                            .where(StoredFileOcrPage.stored_file_id == stored.id)
                            .order_by(StoredFileOcrPage.page_number)
                        )
                    ).all()
                )
                ocr_pages = tuple((row.page_number, row.text) for row in ocr_rows)
            return IndexableSource(
                content_id=ingestion.content_id,
                source_kind="pdf",
                source_id=association.id,
                locale=association.locale,
                source_sha256=stored.sha256,
                stored_file_id=stored.id,
                storage_key=stored.storage_key,
                size_bytes=stored.size_bytes,
                ocr_pages=ocr_pages,
            )
        return None

    async def complete_job(
        self,
        *,
        job: BackgroundJob,
        chunks: tuple[TextChunk, ...],
        vectors: tuple[tuple[float, ...], ...],
        model: VectorModelIdentity,
    ) -> None:
        if len(chunks) != len(vectors) or not chunks:
            raise ValueError("Every stored chunk requires exactly one embedding.")
        ingestion = await self._session.get(
            DocumentIngestion, job.ingestion_id, with_for_update=True
        )
        if ingestion is None:
            raise ValueError("The ingestion was removed while processing.")
        model_id = await self._embedding_model_id(model)
        await self._session.execute(
            delete(DocumentChunk).where(DocumentChunk.ingestion_id == ingestion.id)
        )
        pending_embeddings: list[ChunkEmbedding] = []
        for chunk, vector in zip(chunks, vectors, strict=True):
            row = DocumentChunk(
                id=uuid4(),
                ingestion_id=ingestion.id,
                ordinal=chunk.ordinal,
                page_start=chunk.page_start,
                page_end=chunk.page_end,
                content=chunk.text,
                content_sha256=chunk.content_sha256,
                character_count=len(chunk.text),
            )
            self._session.add(row)
            pending_embeddings.append(
                ChunkEmbedding(
                    chunk_id=row.id,
                    embedding_model_id=model_id,
                    embedding=list(vector),
                )
            )
        await self._session.flush()
        self._session.add_all(pending_embeddings)
        source_column = (
            DocumentIngestion.content_file_id
            if ingestion.source_kind == "pdf"
            else DocumentIngestion.content_translation_id
        )
        source_id = ingestion.content_file_id or ingestion.content_translation_id
        await self._session.execute(
            update(DocumentIngestion)
            .where(
                DocumentIngestion.id != ingestion.id,
                source_column == source_id,
                DocumentIngestion.status == "completed",
            )
            .values(status="superseded")
        )
        now = datetime.now(UTC)
        ingestion.embedding_model_id = model_id
        ingestion.status = "completed"
        ingestion.chunk_count = len(chunks)
        ingestion.error_code = None
        ingestion.error_detail = None
        ingestion.completed_at = now
        job.status = "completed"
        job.leased_until = None
        job.lease_owner = None
        job.last_error_code = None
        job.last_error_detail = None
        job.updated_at = now
        await self._session.flush()

    async def fail_job(
        self,
        *,
        job: BackgroundJob,
        code: str,
        detail: str,
        retryable: bool,
        retry_delay_seconds: int,
    ) -> None:
        ingestion = await self._session.get(DocumentIngestion, job.ingestion_id)
        if ingestion is None:
            return
        now = datetime.now(UTC)
        will_retry = retryable and job.attempts < job.max_attempts
        job.status = "queued" if will_retry else "failed"
        job.available_at = now + timedelta(seconds=retry_delay_seconds)
        job.leased_until = None
        job.lease_owner = None
        job.last_error_code = code
        job.last_error_detail = detail[:500]
        job.updated_at = now
        ingestion.status = "queued" if will_retry else "failed"
        ingestion.error_code = code
        ingestion.error_detail = detail[:500]
        if not will_retry:
            ingestion.completed_at = now
        await self._session.flush()

    async def _embedding_model_id(self, model: VectorModelIdentity) -> UUID:
        statement = (
            insert(EmbeddingModel)
            .values(
                id=uuid4(),
                provider_name=model.provider_name,
                model_name=model.model_name,
                model_version=model.model_version,
                dimensions=model.dimensions,
            )
            .on_conflict_do_nothing(constraint="uq_embedding_models_identity")
            .returning(EmbeddingModel.id)
        )
        created = await self._session.scalar(statement)
        if created is not None:
            return created
        existing = await self._session.scalar(
            select(EmbeddingModel.id).where(
                EmbeddingModel.provider_name == model.provider_name,
                EmbeddingModel.model_name == model.model_name,
                EmbeddingModel.model_version == model.model_version,
                EmbeddingModel.dimensions == model.dimensions,
            )
        )
        if existing is None:  # pragma: no cover - protected by the unique constraint
            raise RuntimeError("The embedding model identity could not be stored.")
        return existing


class PostgresVectorRepository(VectorRepository):
    def __init__(self, session: AsyncSession) -> None:
        self._session = session

    async def search(
        self,
        *,
        query_vector: tuple[float, ...],
        model: VectorModelIdentity,
        scope: VectorSearchScope,
        limit: int,
    ) -> list[VectorSearchResult]:
        distance = ChunkEmbedding.embedding.cosine_distance(list(query_vector))
        similarity = (1.0 - distance).label("similarity")
        title = (
            select(ContentTranslation.title)
            .where(ContentTranslation.content_id == DocumentIngestion.content_id)
            .order_by(
                case((ContentTranslation.locale == DocumentIngestion.locale, 0), else_=1),
                ContentTranslation.locale,
            )
            .limit(1)
            .correlate(DocumentIngestion)
            .scalar_subquery()
        )
        statement = (
            select(
                DocumentChunk,
                DocumentIngestion,
                title.label("source_title"),
                similarity,
            )
            .join(ChunkEmbedding, ChunkEmbedding.chunk_id == DocumentChunk.id)
            .join(DocumentIngestion, DocumentIngestion.id == DocumentChunk.ingestion_id)
            .join(EmbeddingModel, EmbeddingModel.id == ChunkEmbedding.embedding_model_id)
            .join(ContentItem, ContentItem.id == DocumentIngestion.content_id)
            .outerjoin(ContentFile, ContentFile.id == DocumentIngestion.content_file_id)
            .where(
                DocumentIngestion.status == "completed",
                EmbeddingModel.provider_name == model.provider_name,
                EmbeddingModel.model_name == model.model_name,
                EmbeddingModel.model_version == model.model_version,
                EmbeddingModel.dimensions == model.dimensions,
                or_(
                    DocumentIngestion.source_kind == "body",
                    and_(
                        DocumentIngestion.source_kind == "pdf",
                        DocumentIngestion.stored_file_id == ContentFile.file_id,
                    ),
                ),
                *published_content_conditions(),
            )
            .order_by(distance, DocumentChunk.id)
            .limit(limit)
        )
        if scope.subject_id is not None:
            statement = statement.where(ContentItem.subject_id == scope.subject_id)
        else:
            statement = statement.where(ContentItem.id.in_(scope.content_ids))
        rows = (await self._session.execute(statement)).all()
        return [
            VectorSearchResult(
                chunk_id=chunk.id,
                content_id=ingestion.content_id,
                content_file_id=ingestion.content_file_id,
                title=source_title or "Untitled educational source",
                locale=ingestion.locale,
                page_start=chunk.page_start,
                page_end=chunk.page_end,
                text=chunk.content,
                similarity=float(score),
            )
            for chunk, ingestion, source_title, score in rows
        ]
