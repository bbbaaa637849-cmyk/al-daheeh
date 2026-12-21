"""Add educational RAG ingestion, vectors, jobs, and citations.

Revision ID: 20260905_05
Revises: 20260827_04
Create Date: 2026-09-05
"""

from collections.abc import Sequence

import sqlalchemy as sa
from alembic import op
from pgvector.sqlalchemy import VECTOR
from sqlalchemy.dialects import postgresql

revision: str = "20260905_05"
down_revision: str | None = "20260827_04"
branch_labels: str | Sequence[str] | None = None
depends_on: str | Sequence[str] | None = None


def upgrade() -> None:
    op.execute("CREATE EXTENSION IF NOT EXISTS vector")
    op.create_table(
        "embedding_models",
        sa.Column("id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("provider_name", sa.String(length=64), nullable=False),
        sa.Column("model_name", sa.String(length=160), nullable=False),
        sa.Column("model_version", sa.String(length=160), nullable=False),
        sa.Column("dimensions", sa.Integer(), nullable=False),
        sa.Column(
            "created_at", sa.DateTime(timezone=True), server_default=sa.func.now(), nullable=False
        ),
        sa.CheckConstraint("dimensions > 0 AND dimensions <= 2000", name="dimensions_allowed"),
        sa.PrimaryKeyConstraint("id", name="pk_embedding_models"),
        sa.UniqueConstraint(
            "provider_name",
            "model_name",
            "model_version",
            "dimensions",
            name="uq_embedding_models_identity",
        ),
    )
    op.create_table(
        "document_ingestions",
        sa.Column("id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("content_id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("content_file_id", postgresql.UUID(as_uuid=True), nullable=True),
        sa.Column("stored_file_id", postgresql.UUID(as_uuid=True), nullable=True),
        sa.Column("content_translation_id", postgresql.UUID(as_uuid=True), nullable=True),
        sa.Column("embedding_model_id", postgresql.UUID(as_uuid=True), nullable=True),
        sa.Column("requested_by_user_id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("source_kind", sa.String(length=16), nullable=False),
        sa.Column("locale", sa.String(length=2), nullable=False),
        sa.Column("source_sha256", sa.String(length=64), nullable=False),
        sa.Column("extractor_version", sa.String(length=64), nullable=False),
        sa.Column("chunker_version", sa.String(length=64), nullable=False),
        sa.Column("status", sa.String(length=16), server_default="queued", nullable=False),
        sa.Column("chunk_count", sa.Integer(), server_default="0", nullable=False),
        sa.Column("error_code", sa.String(length=64), nullable=True),
        sa.Column("error_detail", sa.String(length=500), nullable=True),
        sa.Column(
            "created_at", sa.DateTime(timezone=True), server_default=sa.func.now(), nullable=False
        ),
        sa.Column("started_at", sa.DateTime(timezone=True), nullable=True),
        sa.Column("completed_at", sa.DateTime(timezone=True), nullable=True),
        sa.CheckConstraint("source_kind IN ('pdf', 'body')", name="source_kind_allowed"),
        sa.CheckConstraint("locale IN ('en', 'ar')", name="locale_allowed"),
        sa.CheckConstraint(
            "status IN ('queued', 'processing', 'completed', 'failed', 'superseded')",
            name="status_allowed",
        ),
        sa.CheckConstraint("chunk_count >= 0", name="chunk_count_nonnegative"),
        sa.CheckConstraint(
            "(source_kind = 'pdf' AND content_file_id IS NOT NULL "
            "AND content_translation_id IS NULL) OR "
            "(source_kind = 'body' AND content_file_id IS NULL "
            "AND stored_file_id IS NULL AND content_translation_id IS NOT NULL)",
            name="source_reference_valid",
        ),
        sa.ForeignKeyConstraint(
            ["content_id"],
            ["content_items.id"],
            name="fk_document_ingestions_content_id_content_items",
            ondelete="CASCADE",
        ),
        sa.ForeignKeyConstraint(
            ["content_file_id"],
            ["content_files.id"],
            name="fk_document_ingestions_content_file_id_content_files",
            ondelete="CASCADE",
        ),
        sa.ForeignKeyConstraint(
            ["stored_file_id"],
            ["stored_files.id"],
            name="fk_document_ingestions_stored_file_id_stored_files",
            ondelete="SET NULL",
        ),
        sa.ForeignKeyConstraint(
            ["content_translation_id"],
            ["content_translations.id"],
            name="fk_document_ingestions_translation",
            ondelete="CASCADE",
        ),
        sa.ForeignKeyConstraint(
            ["embedding_model_id"],
            ["embedding_models.id"],
            name="fk_document_ingestions_embedding_model_id_embedding_models",
            ondelete="RESTRICT",
        ),
        sa.ForeignKeyConstraint(
            ["requested_by_user_id"],
            ["users.id"],
            name="fk_document_ingestions_requested_by_user_id_users",
            ondelete="RESTRICT",
        ),
        sa.PrimaryKeyConstraint("id", name="pk_document_ingestions"),
    )
    op.create_index(
        "ix_document_ingestions_content_created",
        "document_ingestions",
        ["content_id", "created_at", "id"],
    )
    op.create_index(
        "ix_document_ingestions_status_created",
        "document_ingestions",
        ["status", "created_at", "id"],
    )
    op.create_index(
        "uq_document_ingestions_active_file",
        "document_ingestions",
        ["content_file_id"],
        unique=True,
        postgresql_where=sa.text("source_kind = 'pdf' AND status IN ('queued', 'processing')"),
    )
    op.create_index(
        "uq_document_ingestions_active_translation",
        "document_ingestions",
        ["content_translation_id"],
        unique=True,
        postgresql_where=sa.text("source_kind = 'body' AND status IN ('queued', 'processing')"),
    )
    op.create_table(
        "background_jobs",
        sa.Column("id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("job_type", sa.String(length=32), server_default="rag_ingestion", nullable=False),
        sa.Column("ingestion_id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("status", sa.String(length=16), server_default="queued", nullable=False),
        sa.Column("attempts", sa.Integer(), server_default="0", nullable=False),
        sa.Column("max_attempts", sa.Integer(), nullable=False),
        sa.Column(
            "available_at", sa.DateTime(timezone=True), server_default=sa.func.now(), nullable=False
        ),
        sa.Column("leased_until", sa.DateTime(timezone=True), nullable=True),
        sa.Column("lease_owner", sa.String(length=160), nullable=True),
        sa.Column("last_error_code", sa.String(length=64), nullable=True),
        sa.Column("last_error_detail", sa.String(length=500), nullable=True),
        sa.Column(
            "created_at", sa.DateTime(timezone=True), server_default=sa.func.now(), nullable=False
        ),
        sa.Column(
            "updated_at", sa.DateTime(timezone=True), server_default=sa.func.now(), nullable=False
        ),
        sa.CheckConstraint("job_type = 'rag_ingestion'", name="job_type_allowed"),
        sa.CheckConstraint(
            "status IN ('queued', 'processing', 'completed', 'failed')",
            name="status_allowed",
        ),
        sa.CheckConstraint("attempts >= 0 AND max_attempts > 0", name="attempts_valid"),
        sa.ForeignKeyConstraint(
            ["ingestion_id"],
            ["document_ingestions.id"],
            name="fk_background_jobs_ingestion_id_document_ingestions",
            ondelete="CASCADE",
        ),
        sa.PrimaryKeyConstraint("id", name="pk_background_jobs"),
        sa.UniqueConstraint("ingestion_id", name="uq_background_jobs_ingestion"),
    )
    op.create_index(
        "ix_background_jobs_claim",
        "background_jobs",
        ["status", "available_at", "created_at", "id"],
    )
    op.create_table(
        "document_chunks",
        sa.Column("id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("ingestion_id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("ordinal", sa.Integer(), nullable=False),
        sa.Column("page_start", sa.Integer(), nullable=True),
        sa.Column("page_end", sa.Integer(), nullable=True),
        sa.Column("content", sa.Text(), nullable=False),
        sa.Column("content_sha256", sa.String(length=64), nullable=False),
        sa.Column("character_count", sa.Integer(), nullable=False),
        sa.Column(
            "created_at", sa.DateTime(timezone=True), server_default=sa.func.now(), nullable=False
        ),
        sa.CheckConstraint("ordinal >= 0", name="ordinal_nonnegative"),
        sa.CheckConstraint("character_count > 0", name="character_count_positive"),
        sa.CheckConstraint(
            "(page_start IS NULL AND page_end IS NULL) OR "
            "(page_start > 0 AND page_end >= page_start)",
            name="page_range_valid",
        ),
        sa.ForeignKeyConstraint(
            ["ingestion_id"],
            ["document_ingestions.id"],
            name="fk_document_chunks_ingestion_id_document_ingestions",
            ondelete="CASCADE",
        ),
        sa.PrimaryKeyConstraint("id", name="pk_document_chunks"),
        sa.UniqueConstraint("ingestion_id", "ordinal", name="uq_document_chunks_ingestion_ordinal"),
    )
    op.create_index(
        "ix_document_chunks_ingestion_ordinal",
        "document_chunks",
        ["ingestion_id", "ordinal"],
    )
    op.create_table(
        "chunk_embeddings",
        sa.Column("chunk_id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("embedding_model_id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("embedding", VECTOR(), nullable=False),
        sa.Column(
            "created_at", sa.DateTime(timezone=True), server_default=sa.func.now(), nullable=False
        ),
        sa.CheckConstraint(
            "vector_dims(embedding) > 0 AND vector_dims(embedding) <= 2000",
            name="dimensions_allowed",
        ),
        sa.ForeignKeyConstraint(
            ["chunk_id"],
            ["document_chunks.id"],
            name="fk_chunk_embeddings_chunk_id_document_chunks",
            ondelete="CASCADE",
        ),
        sa.ForeignKeyConstraint(
            ["embedding_model_id"],
            ["embedding_models.id"],
            name="fk_chunk_embeddings_embedding_model_id_embedding_models",
            ondelete="RESTRICT",
        ),
        sa.PrimaryKeyConstraint("chunk_id", name="pk_chunk_embeddings"),
    )
    op.create_index(
        "ix_chunk_embeddings_model",
        "chunk_embeddings",
        ["embedding_model_id"],
    )
    op.create_table(
        "ai_message_citations",
        sa.Column("id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("message_id", postgresql.UUID(as_uuid=True), nullable=False),
        sa.Column("chunk_id", postgresql.UUID(as_uuid=True), nullable=True),
        sa.Column("content_id", postgresql.UUID(as_uuid=True), nullable=True),
        sa.Column("content_file_id", postgresql.UUID(as_uuid=True), nullable=True),
        sa.Column("source_order", sa.Integer(), nullable=False),
        sa.Column("source_title", sa.String(length=240), nullable=False),
        sa.Column("locale", sa.String(length=2), nullable=False),
        sa.Column("page_start", sa.Integer(), nullable=True),
        sa.Column("page_end", sa.Integer(), nullable=True),
        sa.Column("excerpt", sa.String(length=500), nullable=False),
        sa.Column(
            "created_at", sa.DateTime(timezone=True), server_default=sa.func.now(), nullable=False
        ),
        sa.CheckConstraint("source_order > 0", name="source_order_positive"),
        sa.CheckConstraint("locale IN ('en', 'ar')", name="locale_allowed"),
        sa.CheckConstraint(
            "(page_start IS NULL AND page_end IS NULL) OR "
            "(page_start > 0 AND page_end >= page_start)",
            name="page_range_valid",
        ),
        sa.ForeignKeyConstraint(
            ["message_id"],
            ["ai_messages.id"],
            name="fk_ai_message_citations_message_id_ai_messages",
            ondelete="CASCADE",
        ),
        sa.ForeignKeyConstraint(
            ["chunk_id"],
            ["document_chunks.id"],
            name="fk_ai_message_citations_chunk_id_document_chunks",
            ondelete="SET NULL",
        ),
        sa.ForeignKeyConstraint(
            ["content_id"],
            ["content_items.id"],
            name="fk_ai_message_citations_content_id_content_items",
            ondelete="SET NULL",
        ),
        sa.ForeignKeyConstraint(
            ["content_file_id"],
            ["content_files.id"],
            name="fk_ai_message_citations_content_file_id_content_files",
            ondelete="SET NULL",
        ),
        sa.PrimaryKeyConstraint("id", name="pk_ai_message_citations"),
        sa.UniqueConstraint(
            "message_id", "source_order", name="uq_ai_message_citations_message_order"
        ),
    )
    op.create_index(
        "ix_ai_message_citations_message_order",
        "ai_message_citations",
        ["message_id", "source_order"],
    )


def downgrade() -> None:
    op.drop_index("ix_ai_message_citations_message_order", table_name="ai_message_citations")
    op.drop_table("ai_message_citations")
    op.drop_index("ix_chunk_embeddings_model", table_name="chunk_embeddings")
    op.drop_table("chunk_embeddings")
    op.drop_index("ix_document_chunks_ingestion_ordinal", table_name="document_chunks")
    op.drop_table("document_chunks")
    op.drop_index("ix_background_jobs_claim", table_name="background_jobs")
    op.drop_table("background_jobs")
    op.drop_index("uq_document_ingestions_active_translation", table_name="document_ingestions")
    op.drop_index("uq_document_ingestions_active_file", table_name="document_ingestions")
    op.drop_index("ix_document_ingestions_status_created", table_name="document_ingestions")
    op.drop_index("ix_document_ingestions_content_created", table_name="document_ingestions")
    op.drop_table("document_ingestions")
    op.drop_table("embedding_models")
