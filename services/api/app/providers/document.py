from __future__ import annotations

import asyncio
import re
import tempfile
import unicodedata
from collections.abc import AsyncIterable
from dataclasses import dataclass
from typing import Protocol

from pypdf import PdfReader


@dataclass(frozen=True, slots=True)
class ExtractedSection:
    text: str
    page_number: int | None


class DocumentExtractionError(Exception):
    """A document could not be extracted safely."""


class DocumentExtractor(Protocol):
    version: str

    async def extract_pdf(
        self,
        chunks: AsyncIterable[bytes],
        *,
        expected_size_bytes: int,
        max_size_bytes: int,
    ) -> tuple[ExtractedSection, ...]: ...

    def extract_text(self, text: str) -> tuple[ExtractedSection, ...]: ...


class LocalDocumentExtractor:
    version = "pypdf-clean-v1"

    async def extract_pdf(
        self,
        chunks: AsyncIterable[bytes],
        *,
        expected_size_bytes: int,
        max_size_bytes: int,
    ) -> tuple[ExtractedSection, ...]:
        if expected_size_bytes <= 0 or expected_size_bytes > max_size_bytes:
            raise DocumentExtractionError("The PDF size is outside the extraction limit.")
        total = 0
        with tempfile.SpooledTemporaryFile(max_size=2 * 1024 * 1024, mode="w+b") as source:
            async for chunk in chunks:
                total += len(chunk)
                if total > max_size_bytes or total > expected_size_bytes:
                    raise DocumentExtractionError("The PDF stream exceeded its validated size.")
                await asyncio.to_thread(source.write, chunk)
            if total != expected_size_bytes:
                raise DocumentExtractionError("The PDF stream did not match its validated size.")
            await asyncio.to_thread(source.seek, 0)
            try:
                pages = await asyncio.to_thread(_read_pdf_pages, source)
            except Exception as error:
                raise DocumentExtractionError("The PDF could not be extracted.") from error
        sections: list[ExtractedSection] = []
        for page_number, text in pages:
            cleaned = clean_text(text)
            if cleaned:
                sections.append(ExtractedSection(text=cleaned, page_number=page_number))
        return tuple(sections)

    def extract_text(self, text: str) -> tuple[ExtractedSection, ...]:
        cleaned = clean_text(text)
        return (ExtractedSection(text=cleaned, page_number=None),) if cleaned else ()


def clean_text(value: str) -> str:
    normalized = unicodedata.normalize("NFC", value.replace("\r\n", "\n").replace("\r", "\n"))
    safe = "".join(
        character
        for character in normalized
        if character in {"\n", "\t"} or not unicodedata.category(character).startswith("C")
    )
    lines = [re.sub(r"[ \t]+", " ", line).strip() for line in safe.split("\n")]
    paragraphs: list[str] = []
    current: list[str] = []
    for line in lines:
        if line:
            current.append(line)
        elif current:
            paragraphs.append(" ".join(current))
            current = []
    if current:
        paragraphs.append(" ".join(current))
    return "\n\n".join(paragraphs).strip()


def _read_pdf_pages(source: object) -> list[tuple[int, str]]:
    reader = PdfReader(source)  # type: ignore[arg-type]
    if reader.is_encrypted:
        raise DocumentExtractionError("Encrypted PDFs are not supported for extraction.")
    return [
        (page_number, page.extract_text() or "")
        for page_number, page in enumerate(reader.pages, start=1)
    ]
