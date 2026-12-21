from __future__ import annotations

import math

from app.providers.embedding import EmbeddingBatch, EmbeddingProviderAvailability


class DeterministicFakeEmbeddingProvider:
    """Small, deterministic test double; never used by application configuration."""

    def __init__(
        self,
        *,
        available: bool = True,
        model_version: str = "fixture-digest-v1",
    ) -> None:
        self.is_available = available
        self.model_version = model_version
        self.inputs: list[tuple[str, ...]] = []

    async def availability(self) -> EmbeddingProviderAvailability:
        return EmbeddingProviderAvailability(
            available=self.is_available,
            provider_name="test-fake-embedding",
            model_name="semantic-fixture-v1" if self.is_available else None,
            model_version=self.model_version if self.is_available else None,
            reason_code=None if self.is_available else "embedding_provider_unavailable",
        )

    async def embed(self, texts: tuple[str, ...]) -> EmbeddingBatch:
        if not self.is_available:
            from app.providers.embedding import EmbeddingProviderUnavailableError

            raise EmbeddingProviderUnavailableError("The test provider is unavailable.")
        self.inputs.append(texts)
        vectors = tuple(_vector(text) for text in texts)
        return EmbeddingBatch(
            vectors=vectors,
            provider_name="test-fake-embedding",
            model_name="semantic-fixture-v1",
            model_version=self.model_version,
            dimensions=4,
        )

    async def close(self) -> None:
        return None


def _vector(value: str) -> tuple[float, ...]:
    lowered = value.casefold()
    raw = (
        float(sum(lowered.count(word) for word in ("chain", "rule", "derivative"))),
        float(sum(lowered.count(word) for word in ("matrix", "vector", "algebra"))),
        float(sum(lowered.count(word) for word in ("gravity", "force", "physics"))),
        1.0,
    )
    magnitude = math.sqrt(sum(component * component for component in raw))
    return tuple(component / magnitude for component in raw)
