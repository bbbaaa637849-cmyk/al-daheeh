from __future__ import annotations

from datetime import datetime
from typing import Annotated, Literal
from uuid import UUID

from pydantic import BaseModel, ConfigDict, Field, model_validator

AIPurpose = Literal[
    "general",
    "explain_concept",
    "summarize_content",
    "practice_questions",
    "explain_mistake",
    "math_steps",
    "analyze_content",
]


class AIConversationCreate(BaseModel):
    model_config = ConfigDict(extra="forbid", str_strip_whitespace=True)

    title: Annotated[str | None, Field(min_length=1, max_length=160)] = None
    purpose: AIPurpose = "general"


class AIContextInput(BaseModel):
    model_config = ConfigDict(extra="forbid", str_strip_whitespace=True)

    label: Annotated[str, Field(min_length=1, max_length=120)]
    content: Annotated[str, Field(min_length=1, max_length=4000)]
    source_id: Annotated[str | None, Field(min_length=1, max_length=160)] = None


class RAGScopeInput(BaseModel):
    model_config = ConfigDict(extra="forbid")

    subject_id: UUID | None = None
    content_ids: list[UUID] = Field(default_factory=list, min_length=0, max_length=10)

    @model_validator(mode="after")
    def validate_scope(self) -> RAGScopeInput:
        if (self.subject_id is None) == (not self.content_ids):
            raise ValueError("Choose exactly one RAG scope: a subject or selected content.")
        if len(set(self.content_ids)) != len(self.content_ids):
            raise ValueError("RAG content identifiers must be unique.")
        return self


class AIMessageCreate(BaseModel):
    model_config = ConfigDict(extra="forbid", str_strip_whitespace=True)

    content: Annotated[str, Field(min_length=1, max_length=4000)]
    context: list[AIContextInput] = Field(default_factory=list, max_length=6)
    rag_scope: RAGScopeInput | None = None

    @model_validator(mode="after")
    def validate_context_size(self) -> AIMessageCreate:
        if sum(len(item.content) for item in self.context) > 12000:
            raise ValueError("The combined AI context cannot exceed 12000 characters.")
        if self.context and self.rag_scope is not None:
            raise ValueError("Pasted context and retrieved RAG context cannot be combined.")
        return self


class AICitationView(BaseModel):
    model_config = ConfigDict(extra="forbid")

    source_order: int
    chunk_id: UUID | None
    content_id: UUID | None
    content_file_id: UUID | None
    source_title: str
    locale: Literal["en", "ar"]
    page_start: int | None
    page_end: int | None
    excerpt: str


class AIMessageView(BaseModel):
    model_config = ConfigDict(extra="forbid")

    id: UUID
    sequence: int
    role: Literal["user", "assistant"]
    content: str
    provider_name: str | None
    model_name: str | None
    created_at: datetime
    citations: list[AICitationView] = Field(default_factory=list)


class AIConversationSummary(BaseModel):
    model_config = ConfigDict(extra="forbid")

    id: UUID
    title: str
    purpose: AIPurpose
    message_count: int
    last_message_preview: str | None
    created_at: datetime
    updated_at: datetime


class AIConversationPage(BaseModel):
    model_config = ConfigDict(extra="forbid")

    items: list[AIConversationSummary]
    next_cursor: str | None


class AIConversationDetail(AIConversationSummary):
    messages: list[AIMessageView]


class AIMessageExchange(BaseModel):
    model_config = ConfigDict(extra="forbid")

    user_message: AIMessageView
    assistant_message: AIMessageView


class AICapabilityView(BaseModel):
    model_config = ConfigDict(extra="forbid")

    available: bool
    provider_name: str
    model_name: str | None
    reason_code: str | None
    capabilities: list[AIPurpose]
    rag_available: bool
    embedding_provider_name: str
    embedding_model_name: str | None
    embedding_model_version: str | None
    rag_reason_code: str | None


RAGIngestionStatus = Literal["queued", "processing", "completed", "failed", "superseded"]


class RAGIngestionView(BaseModel):
    model_config = ConfigDict(extra="forbid")

    id: UUID
    content_id: UUID
    source_kind: Literal["pdf", "body"]
    source_id: UUID
    locale: Literal["en", "ar"]
    source_sha256: str
    status: RAGIngestionStatus
    chunk_count: int
    embedding_provider_name: str | None
    embedding_model_name: str | None
    embedding_model_version: str | None
    error_code: str | None
    error_detail: str | None
    created_at: datetime
    started_at: datetime | None
    completed_at: datetime | None


class RAGContentStatusView(BaseModel):
    model_config = ConfigDict(extra="forbid")

    content_id: UUID
    items: list[RAGIngestionView]


class RAGProcessRequest(BaseModel):
    model_config = ConfigDict(extra="forbid")

    force: bool = False


class RAGProcessResult(BaseModel):
    model_config = ConfigDict(extra="forbid")

    content_id: UUID
    items: list[RAGIngestionView]
