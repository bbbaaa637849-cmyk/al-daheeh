from __future__ import annotations

from datetime import datetime
from uuid import UUID

from pgvector.sqlalchemy import VECTOR
from sqlalchemy import (
    CheckConstraint,
    DateTime,
    ForeignKey,
    Index,
    Integer,
    String,
    Text,
    UniqueConstraint,
    func,
    text,
)
from sqlalchemy.dialects.postgresql import UUID as PostgreSQLUUID
from sqlalchemy.orm import Mapped, mapped_column

from app.db.base import Base

AI_PURPOSES = (
    "general",
    "explain_concept",
    "summarize_content",
    "practice_questions",
    "explain_mistake",
    "math_steps",
    "analyze_content",
)


class AIConversation(Base):
    __tablename__ = "ai_conversations"
    __table_args__ = (
        CheckConstraint(
            "purpose IN ('general', 'explain_concept', 'summarize_content', "
            "'practice_questions', 'explain_mistake', 'math_steps', 'analyze_content')",
            name="purpose_allowed",
        ),
        Index("ix_ai_conversations_user_updated", "user_id", "updated_at", "id"),
    )

    id: Mapped[UUID] = mapped_column(PostgreSQLUUID(as_uuid=True), primary_key=True)
    user_id: Mapped[UUID] = mapped_column(
        PostgreSQLUUID(as_uuid=True), ForeignKey("users.id", ondelete="CASCADE")
    )
    title: Mapped[str] = mapped_column(String(160))
    purpose: Mapped[str] = mapped_column(String(32))
    system_instruction: Mapped[str] = mapped_column(Text)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), server_default=func.now())
    updated_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), server_default=func.now())


class AIMessageRecord(Base):
    __tablename__ = "ai_messages"
    __table_args__ = (
        CheckConstraint("sequence > 0", name="sequence_positive"),
        CheckConstraint("role IN ('user', 'assistant')", name="role_allowed"),
        CheckConstraint(
            "(role = 'user' AND provider_name IS NULL AND model_name IS NULL) OR "
            "(role = 'assistant' AND provider_name IS NOT NULL AND model_name IS NOT NULL)",
            name="provider_metadata_matches_role",
        ),
        CheckConstraint(
            "input_tokens IS NULL OR input_tokens >= 0", name="input_tokens_nonnegative"
        ),
        CheckConstraint(
            "output_tokens IS NULL OR output_tokens >= 0", name="output_tokens_nonnegative"
        ),
        UniqueConstraint(
            "conversation_id", "sequence", name="uq_ai_messages_conversation_sequence"
        ),
        Index("ix_ai_messages_conversation_sequence", "conversation_id", "sequence"),
        Index(
            "ix_ai_messages_assistant_conversation",
            "conversation_id",
            postgresql_where=text("role = 'assistant'"),
        ),
        Index(
            "ix_ai_messages_assistant_created",
            "created_at",
            postgresql_where=text("role = 'assistant'"),
        ),
    )

    id: Mapped[UUID] = mapped_column(PostgreSQLUUID(as_uuid=True), primary_key=True)
    conversation_id: Mapped[UUID] = mapped_column(
        PostgreSQLUUID(as_uuid=True),
        ForeignKey("ai_conversations.id", ondelete="CASCADE"),
    )
    sequence: Mapped[int] = mapped_column(Integer)
    role: Mapped[str] = mapped_column(String(16))
    content: Mapped[str] = mapped_column(Text)
    provider_name: Mapped[str | None] = mapped_column(String(64), nullable=True)
    model_name: Mapped[str | None] = mapped_column(String(160), nullable=True)
    input_tokens: Mapped[int | None] = mapped_column(Integer, nullable=True)
    output_tokens: Mapped[int | None] = mapped_column(Integer, nullable=True)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), server_default=func.now())


class EmbeddingModel(Base):
    __tablename__ = "embedding_models"
    __table_args__ = (
        CheckConstraint("dimensions > 0 AND dimensions <= 2000", name="dimensions_allowed"),
        UniqueConstraint(
            "provider_name",
            "model_name",
            "model_version",
            "dimensions",
            name="uq_embedding_models_identity",
        ),
    )

    id: Mapped[UUID] = mapped_column(PostgreSQLUUID(as_uuid=True), primary_key=True)
    provider_name: Mapped[str] = mapped_column(String(64))
    model_name: Mapped[str] = mapped_column(String(160))
    model_version: Mapped[str] = mapped_column(String(160))
    dimensions: Mapped[int] = mapped_column(Integer)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), server_default=func.now())


class DocumentIngestion(Base):
    __tablename__ = "document_ingestions"
    __table_args__ = (
        CheckConstraint("source_kind IN ('pdf', 'body')", name="source_kind_allowed"),
        CheckConstraint("locale IN ('en', 'ar')", name="locale_allowed"),
        CheckConstraint(
            "status IN ('queued', 'processing', 'completed', 'failed', 'superseded')",
            name="status_allowed",
        ),
        CheckConstraint("chunk_count >= 0", name="chunk_count_nonnegative"),
        CheckConstraint(
            "(source_kind = 'pdf' AND content_file_id IS NOT NULL "
            "AND content_translation_id IS NULL) OR "
            "(source_kind = 'body' AND content_file_id IS NULL "
            "AND stored_file_id IS NULL AND content_translation_id IS NOT NULL)",
            name="source_reference_valid",
        ),
        Index("ix_document_ingestions_content_created", "content_id", "created_at", "id"),
        Index("ix_document_ingestions_status_created", "status", "created_at", "id"),
        Index(
            "uq_document_ingestions_active_file",
            "content_file_id",
            unique=True,
            postgresql_where=text("source_kind = 'pdf' AND status IN ('queued', 'processing')"),
        ),
        Index(
            "uq_document_ingestions_active_translation",
            "content_translation_id",
            unique=True,
            postgresql_where=text("source_kind = 'body' AND status IN ('queued', 'processing')"),
        ),
    )

    id: Mapped[UUID] = mapped_column(PostgreSQLUUID(as_uuid=True), primary_key=True)
    content_id: Mapped[UUID] = mapped_column(
        PostgreSQLUUID(as_uuid=True),
        ForeignKey("content_items.id", ondelete="CASCADE"),
    )
    content_file_id: Mapped[UUID | None] = mapped_column(
        PostgreSQLUUID(as_uuid=True),
        ForeignKey("content_files.id", ondelete="CASCADE"),
    )
    stored_file_id: Mapped[UUID | None] = mapped_column(
        PostgreSQLUUID(as_uuid=True),
        ForeignKey("stored_files.id", ondelete="SET NULL"),
    )
    content_translation_id: Mapped[UUID | None] = mapped_column(
        PostgreSQLUUID(as_uuid=True),
        ForeignKey(
            "content_translations.id",
            ondelete="CASCADE",
            name="fk_document_ingestions_translation",
        ),
    )
    embedding_model_id: Mapped[UUID | None] = mapped_column(
        PostgreSQLUUID(as_uuid=True),
        ForeignKey("embedding_models.id", ondelete="RESTRICT"),
    )
    requested_by_user_id: Mapped[UUID] = mapped_column(
        PostgreSQLUUID(as_uuid=True),
        ForeignKey("users.id", ondelete="RESTRICT"),
    )
    source_kind: Mapped[str] = mapped_column(String(16))
    locale: Mapped[str] = mapped_column(String(2))
    source_sha256: Mapped[str] = mapped_column(String(64))
    extractor_version: Mapped[str] = mapped_column(String(64))
    chunker_version: Mapped[str] = mapped_column(String(64))
    status: Mapped[str] = mapped_column(String(16), server_default="queued")
    chunk_count: Mapped[int] = mapped_column(Integer, server_default="0")
    error_code: Mapped[str | None] = mapped_column(String(64))
    error_detail: Mapped[str | None] = mapped_column(String(500))
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), server_default=func.now())
    started_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True))
    completed_at: Mapped[datetime | None] = mapped_column(DateTime(timezone=True))


class DocumentChunk(Base):
    __tablename__ = "document_chunks"
    __table_args__ = (
        CheckConstraint("ordinal >= 0", name="ordinal_nonnegative"),
        CheckConstraint("character_count > 0", name="character_count_positive"),
        CheckConstraint(
            "(page_start IS NULL AND page_end IS NULL) OR "
            "(page_start > 0 AND page_end >= page_start)",
            name="page_range_valid",
        ),
        UniqueConstraint("ingestion_id", "ordinal", name="uq_document_chunks_ingestion_ordinal"),
        Index("ix_document_chunks_ingestion_ordinal", "ingestion_id", "ordinal"),
    )

    id: Mapped[UUID] = mapped_column(PostgreSQLUUID(as_uuid=True), primary_key=True)
    ingestion_id: Mapped[UUID] = mapped_column(
        PostgreSQLUUID(as_uuid=True),
        ForeignKey("document_ingestions.id", ondelete="CASCADE"),
    )
    ordinal: Mapped[int] = mapped_column(Integer)
    page_start: Mapped[int | None] = mapped_column(Integer)
    page_end: Mapped[int | None] = mapped_column(Integer)
    content: Mapped[str] = mapped_column(Text)
    content_sha256: Mapped[str] = mapped_column(String(64))
    character_count: Mapped[int] = mapped_column(Integer)
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), server_default=func.now())


class ChunkEmbedding(Base):
    __tablename__ = "chunk_embeddings"
    __table_args__ = (
        CheckConstraint(
            "vector_dims(embedding) > 0 AND vector_dims(embedding) <= 2000",
            name="dimensions_allowed",
        ),
        Index("ix_chunk_embeddings_model", "embedding_model_id"),
    )

    chunk_id: Mapped[UUID] = mapped_column(
        PostgreSQLUUID(as_uuid=True),
        ForeignKey("document_chunks.id", ondelete="CASCADE"),
        primary_key=True,
    )
    embedding_model_id: Mapped[UUID] = mapped_column(
        PostgreSQLUUID(as_uuid=True),
        ForeignKey("embedding_models.id", ondelete="RESTRICT"),
    )
    embedding: Mapped[list[float]] = mapped_column(VECTOR())
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), server_default=func.now())


class AIMessageCitation(Base):
    __tablename__ = "ai_message_citations"
    __table_args__ = (
        CheckConstraint("source_order > 0", name="source_order_positive"),
        CheckConstraint("locale IN ('en', 'ar')", name="locale_allowed"),
        CheckConstraint(
            "(page_start IS NULL AND page_end IS NULL) OR "
            "(page_start > 0 AND page_end >= page_start)",
            name="page_range_valid",
        ),
        UniqueConstraint(
            "message_id", "source_order", name="uq_ai_message_citations_message_order"
        ),
        Index("ix_ai_message_citations_message_order", "message_id", "source_order"),
    )

    id: Mapped[UUID] = mapped_column(PostgreSQLUUID(as_uuid=True), primary_key=True)
    message_id: Mapped[UUID] = mapped_column(
        PostgreSQLUUID(as_uuid=True),
        ForeignKey("ai_messages.id", ondelete="CASCADE"),
    )
    chunk_id: Mapped[UUID | None] = mapped_column(
        PostgreSQLUUID(as_uuid=True),
        ForeignKey("document_chunks.id", ondelete="SET NULL"),
    )
    content_id: Mapped[UUID | None] = mapped_column(
        PostgreSQLUUID(as_uuid=True),
        ForeignKey("content_items.id", ondelete="SET NULL"),
    )
    content_file_id: Mapped[UUID | None] = mapped_column(
        PostgreSQLUUID(as_uuid=True),
        ForeignKey("content_files.id", ondelete="SET NULL"),
    )
    source_order: Mapped[int] = mapped_column(Integer)
    source_title: Mapped[str] = mapped_column(String(240))
    locale: Mapped[str] = mapped_column(String(2))
    page_start: Mapped[int | None] = mapped_column(Integer)
    page_end: Mapped[int | None] = mapped_column(Integer)
    excerpt: Mapped[str] = mapped_column(String(500))
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), server_default=func.now())


class BackgroundJob(Base):
    __tablename__ = "background_jobs"
    __table_args__ = (
        CheckConstraint("job_type = 'rag_ingestion'", name="job_type_allowed"),
        CheckConstraint(
            "status IN ('queued', 'processing', 'completed', 'failed')",
            name="status_allowed",
        ),
        CheckConstraint("attempts >= 0 AND max_attempts > 0", name="attempts_valid"),
        UniqueConstraint("ingestion_id", name="uq_background_jobs_ingestion"),
        Index("ix_background_jobs_claim", "status", "available_at", "created_at", "id"),
    )

    id: Mapped[UUID] = mapped_column(PostgreSQLUUID(as_uuid=True), primary_key=True)
    job_type: Mapped[str] = mapped_column(String(32), server_default="rag_ingestion")
    ingestion_id: Mapped[UUID] = mapped_column(
        PostgreSQLUUID(as_uuid=True),
        ForeignKey("document_ingestions.id", ondelete="CASCADE"),
    )
    status: Mapped[str] = mapped_column(String(16), server_default="queued")
    attempts: Mapped[int] = mapped_column(Integer, server_default="0")
    max_attempts: Mapped[int] = mapped_column(Integer)
    available_at: Mapped[datetime] = mapped_column(
        DateTime(timezone=True), server_default=func.now()
    )
    leased_until: Mapped[datetime | None] = mapped_column(DateTime(timezone=True))
    lease_owner: Mapped[str | None] = mapped_column(String(160))
    last_error_code: Mapped[str | None] = mapped_column(String(64))
    last_error_detail: Mapped[str | None] = mapped_column(String(500))
    created_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), server_default=func.now())
    updated_at: Mapped[datetime] = mapped_column(DateTime(timezone=True), server_default=func.now())
