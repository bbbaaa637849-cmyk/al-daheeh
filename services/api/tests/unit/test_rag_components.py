from __future__ import annotations

from uuid import uuid4

import httpx
import pytest

from app.modules.ai.chunking import DeterministicTextChunker
from app.modules.ai.context import BoundedContextBuilder
from app.providers.document import (
    DocumentExtractionError,
    ExtractedSection,
    LocalDocumentExtractor,
    clean_text,
)
from app.providers.embedding import (
    EmbeddingProviderInvalidResponseError,
    OllamaEmbeddingProvider,
    UnavailableEmbeddingProvider,
)
from app.providers.vector import VectorSearchResult


def test_document_cleaning_and_chunking_are_deterministic_and_page_aware() -> None:
    cleaned = clean_text("  Chain\t rule\r\ncontinues.\x00\n\n  Example here.  ")
    extractor = LocalDocumentExtractor()
    chunker = DeterministicTextChunker(size_characters=20, overlap_characters=5)

    assert cleaned == "Chain rule continues.\n\nExample here."
    assert extractor.extract_text(" \x00 ") == ()
    sections = (ExtractedSection(text=cleaned, page_number=7),)
    first = chunker.chunk(sections)
    second = chunker.chunk(sections)
    assert first == second
    assert len(first) > 1
    assert [item.ordinal for item in first] == list(range(len(first)))
    assert {item.page_start for item in first} == {7}
    assert all(item.content_sha256 for item in first)


def test_context_builder_is_bounded_deduplicated_and_uses_real_references() -> None:
    chunk_id = uuid4()
    content_id = uuid4()
    result = VectorSearchResult(
        chunk_id=chunk_id,
        content_id=content_id,
        content_file_id=None,
        title="Calculus lesson",
        locale="en",
        page_start=4,
        page_end=4,
        text="The chain rule differentiates composite functions.",
        similarity=0.91,
    )
    built = BoundedContextBuilder(max_characters=24).build([result, result])

    assert len(built.provider_items) == 1
    assert built.provider_items[0].label == "[S1] Calculus lesson, page 4"
    assert built.provider_items[0].source_id == str(chunk_id)
    assert len(built.provider_items[0].content) == 24
    assert built.citations[0].chunk_id == chunk_id
    assert built.citations[0].content_id == content_id
    assert built.citations[0].excerpt == built.provider_items[0].content


async def test_disabled_embedding_provider_is_honestly_unavailable() -> None:
    provider = UnavailableEmbeddingProvider()
    status = await provider.availability()

    assert status.available is False
    assert status.reason_code == "embedding_provider_not_configured"


async def test_pdf_extractor_rejects_invalid_and_truncated_streams() -> None:
    async def stream(value: bytes):
        yield value

    extractor = LocalDocumentExtractor()
    with pytest.raises(DocumentExtractionError, match="could not be extracted"):
        await extractor.extract_pdf(
            stream(b"%PDF-1.7\ninvalid"),
            expected_size_bytes=16,
            max_size_bytes=100,
        )
    with pytest.raises(DocumentExtractionError, match="validated size"):
        await extractor.extract_pdf(
            stream(b"short"),
            expected_size_bytes=20,
            max_size_bytes=100,
        )


async def test_ollama_embedding_adapter_uses_model_digest_and_validates_batch() -> None:
    requests: list[httpx.Request] = []

    def handler(request: httpx.Request) -> httpx.Response:
        requests.append(request)
        if request.url.path == "/api/tags":
            return httpx.Response(
                200,
                json={
                    "models": [
                        {
                            "name": "nomic-embed-text:latest",
                            "model": "nomic-embed-text:latest",
                            "digest": "sha256:test-model",
                        }
                    ]
                },
            )
        return httpx.Response(200, json={"embeddings": [[1.0, 0.0], [0.0, 1.0]]})

    client = httpx.AsyncClient(
        base_url="http://ollama.test", transport=httpx.MockTransport(handler)
    )
    provider = OllamaEmbeddingProvider(
        base_url="http://ollama.test",
        model="nomic-embed-text",
        request_timeout_seconds=2,
        health_timeout_seconds=1,
        client=client,
    )
    batch = await provider.embed(("chain rule", "matrix"))

    assert batch.model_version == "sha256:test-model"
    assert batch.dimensions == 2
    assert requests[-1].read().decode("utf-8") == (
        '{"model":"nomic-embed-text","input":["chain rule","matrix"],"truncate":false}'
    )
    await client.aclose()


async def test_ollama_embedding_adapter_rejects_mixed_dimensions() -> None:
    def handler(request: httpx.Request) -> httpx.Response:
        if request.url.path == "/api/tags":
            return httpx.Response(
                200,
                json={"models": [{"name": "embed", "digest": "digest"}]},
            )
        return httpx.Response(200, json={"embeddings": [[1.0], [1.0, 2.0]]})

    client = httpx.AsyncClient(
        base_url="http://ollama.test", transport=httpx.MockTransport(handler)
    )
    provider = OllamaEmbeddingProvider(
        base_url="http://ollama.test",
        model="embed",
        request_timeout_seconds=2,
        health_timeout_seconds=1,
        client=client,
    )
    with pytest.raises(EmbeddingProviderInvalidResponseError):
        await provider.embed(("one", "two"))
    await client.aclose()
