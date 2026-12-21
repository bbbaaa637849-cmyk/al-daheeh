from __future__ import annotations

from dataclasses import dataclass
from typing import Protocol
from uuid import UUID

from app.providers.ai import AIContextItem
from app.providers.vector import VectorSearchResult


@dataclass(frozen=True, slots=True)
class CitationDraft:
    chunk_id: UUID
    content_id: UUID
    content_file_id: UUID | None
    source_order: int
    source_title: str
    locale: str
    page_start: int | None
    page_end: int | None
    excerpt: str


@dataclass(frozen=True, slots=True)
class BuiltContext:
    provider_items: tuple[AIContextItem, ...]
    citations: tuple[CitationDraft, ...]


class ContextBuilder(Protocol):
    def build(self, results: list[VectorSearchResult]) -> BuiltContext: ...


class BoundedContextBuilder:
    def __init__(self, *, max_characters: int) -> None:
        if max_characters < 1:
            raise ValueError("Context size must be positive.")
        self._max_characters = max_characters

    def build(self, results: list[VectorSearchResult]) -> BuiltContext:
        remaining = self._max_characters
        items: list[AIContextItem] = []
        citations: list[CitationDraft] = []
        seen_chunks: set[UUID] = set()
        for result in results:
            if result.chunk_id in seen_chunks or remaining <= 0:
                continue
            seen_chunks.add(result.chunk_id)
            text = result.text.strip()
            if not text:
                continue
            selected = text[:remaining]
            if not selected:
                continue
            source_order = len(items) + 1
            label = _source_label(source_order, result)
            items.append(
                AIContextItem(
                    label=label,
                    content=selected,
                    source_id=str(result.chunk_id),
                )
            )
            citations.append(
                CitationDraft(
                    chunk_id=result.chunk_id,
                    content_id=result.content_id,
                    content_file_id=result.content_file_id,
                    source_order=source_order,
                    source_title=result.title,
                    locale=result.locale,
                    page_start=result.page_start,
                    page_end=result.page_end,
                    excerpt=" ".join(selected.split())[:500],
                )
            )
            remaining -= len(selected)
        return BuiltContext(provider_items=tuple(items), citations=tuple(citations))


def _source_label(order: int, result: VectorSearchResult) -> str:
    page = ""
    if result.page_start is not None:
        page = f", page {result.page_start}"
        if result.page_end is not None and result.page_end != result.page_start:
            page = f", pages {result.page_start}-{result.page_end}"
    return f"[S{order}] {result.title}{page}"
