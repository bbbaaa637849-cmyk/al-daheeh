from __future__ import annotations

from dataclasses import dataclass
from typing import Protocol
from uuid import UUID


@dataclass(frozen=True, slots=True)
class VectorModelIdentity:
    provider_name: str
    model_name: str
    model_version: str
    dimensions: int


@dataclass(frozen=True, slots=True)
class VectorSearchScope:
    subject_id: UUID | None = None
    content_ids: tuple[UUID, ...] = ()


@dataclass(frozen=True, slots=True)
class VectorSearchResult:
    chunk_id: UUID
    content_id: UUID
    content_file_id: UUID | None
    title: str
    locale: str
    page_start: int | None
    page_end: int | None
    text: str
    similarity: float


class VectorRepository(Protocol):
    async def search(
        self,
        *,
        query_vector: tuple[float, ...],
        model: VectorModelIdentity,
        scope: VectorSearchScope,
        limit: int,
    ) -> list[VectorSearchResult]: ...
