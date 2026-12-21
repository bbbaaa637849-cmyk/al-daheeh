from __future__ import annotations

import hashlib
from dataclasses import dataclass
from typing import Protocol

from app.providers.document import ExtractedSection


@dataclass(frozen=True, slots=True)
class TextChunk:
    ordinal: int
    text: str
    content_sha256: str
    page_start: int | None
    page_end: int | None


class Chunker(Protocol):
    version: str

    def chunk(self, sections: tuple[ExtractedSection, ...]) -> tuple[TextChunk, ...]: ...


class DeterministicTextChunker:
    version = "character-window-v1"

    def __init__(self, *, size_characters: int, overlap_characters: int) -> None:
        if size_characters < 1 or overlap_characters < 0:
            raise ValueError("Chunk size and overlap must be non-negative.")
        if overlap_characters >= size_characters:
            raise ValueError("Chunk overlap must be smaller than chunk size.")
        self._size = size_characters
        self._overlap = overlap_characters

    def chunk(self, sections: tuple[ExtractedSection, ...]) -> tuple[TextChunk, ...]:
        chunks: list[TextChunk] = []
        for section in sections:
            start = 0
            text = section.text.strip()
            while start < len(text):
                end = min(start + self._size, len(text))
                if end < len(text):
                    minimum_boundary = start + max(1, int(self._size * 0.6))
                    boundary = _last_boundary(text, minimum_boundary, end)
                    if boundary is not None:
                        end = boundary
                value = text[start:end].strip()
                if value:
                    chunks.append(
                        TextChunk(
                            ordinal=len(chunks),
                            text=value,
                            content_sha256=hashlib.sha256(value.encode("utf-8")).hexdigest(),
                            page_start=section.page_number,
                            page_end=section.page_number,
                        )
                    )
                if end >= len(text):
                    break
                next_start = max(start + 1, end - self._overlap)
                while next_start < end and text[next_start].isspace():
                    next_start += 1
                start = next_start
        return tuple(chunks)


def _last_boundary(text: str, start: int, end: int) -> int | None:
    for index in range(end - 1, start - 1, -1):
        if text[index].isspace():
            return index
    return None
