from __future__ import annotations

import math
from dataclasses import dataclass
from typing import Protocol

import httpx

from app.core.config import Settings

MAX_EMBEDDING_DIMENSIONS = 2000


@dataclass(frozen=True, slots=True)
class EmbeddingProviderAvailability:
    available: bool
    provider_name: str
    model_name: str | None
    model_version: str | None
    reason_code: str | None = None


@dataclass(frozen=True, slots=True)
class EmbeddingBatch:
    vectors: tuple[tuple[float, ...], ...]
    provider_name: str
    model_name: str
    model_version: str
    dimensions: int


class EmbeddingProviderError(Exception):
    """Base exception for safe embedding-provider failures."""


class EmbeddingProviderUnavailableError(EmbeddingProviderError):
    """The configured provider or model cannot currently be reached."""


class EmbeddingProviderInvalidResponseError(EmbeddingProviderError):
    """The provider returned malformed, inconsistent, or unsafe vectors."""


class EmbeddingProvider(Protocol):
    async def availability(self) -> EmbeddingProviderAvailability: ...

    async def embed(self, texts: tuple[str, ...]) -> EmbeddingBatch: ...

    async def close(self) -> None: ...


class UnavailableEmbeddingProvider:
    def __init__(self, reason_code: str = "embedding_provider_not_configured") -> None:
        self._reason_code = reason_code

    async def availability(self) -> EmbeddingProviderAvailability:
        return EmbeddingProviderAvailability(
            available=False,
            provider_name="disabled",
            model_name=None,
            model_version=None,
            reason_code=self._reason_code,
        )

    async def embed(self, texts: tuple[str, ...]) -> EmbeddingBatch:
        del texts
        raise EmbeddingProviderUnavailableError("No local embedding provider is configured.")

    async def close(self) -> None:
        return None


class OllamaEmbeddingProvider:
    def __init__(
        self,
        *,
        base_url: str,
        model: str,
        request_timeout_seconds: float,
        health_timeout_seconds: float,
        client: httpx.AsyncClient | None = None,
    ) -> None:
        self._model = model
        self._health_timeout = health_timeout_seconds
        self._owns_client = client is None
        self._client = client or httpx.AsyncClient(
            base_url=base_url.rstrip("/"),
            timeout=request_timeout_seconds,
        )

    async def availability(self) -> EmbeddingProviderAvailability:
        try:
            response = await self._client.get("/api/tags", timeout=self._health_timeout)
            response.raise_for_status()
            payload = response.json()
            models = payload.get("models") if isinstance(payload, dict) else None
            if not isinstance(models, list):
                raise EmbeddingProviderInvalidResponseError(
                    "Ollama returned an invalid model list."
                )
            for item in models:
                if not isinstance(item, dict):
                    continue
                names = {item.get("name"), item.get("model")}
                if self._model not in names and f"{self._model}:latest" not in names:
                    continue
                digest = item.get("digest")
                if not isinstance(digest, str) or not digest.strip():
                    return EmbeddingProviderAvailability(
                        available=False,
                        provider_name="ollama",
                        model_name=self._model,
                        model_version=None,
                        reason_code="embedding_model_version_unknown",
                    )
                return EmbeddingProviderAvailability(
                    available=True,
                    provider_name="ollama",
                    model_name=self._model,
                    model_version=digest.strip(),
                )
            return EmbeddingProviderAvailability(
                available=False,
                provider_name="ollama",
                model_name=self._model,
                model_version=None,
                reason_code="embedding_model_not_installed",
            )
        except EmbeddingProviderInvalidResponseError:
            return EmbeddingProviderAvailability(
                available=False,
                provider_name="ollama",
                model_name=self._model,
                model_version=None,
                reason_code="embedding_provider_invalid_response",
            )
        except (httpx.HTTPError, ValueError):
            return EmbeddingProviderAvailability(
                available=False,
                provider_name="ollama",
                model_name=self._model,
                model_version=None,
                reason_code="embedding_provider_unreachable",
            )

    async def embed(self, texts: tuple[str, ...]) -> EmbeddingBatch:
        if not texts or any(not text.strip() for text in texts):
            raise ValueError("Embedding input must contain non-empty text.")
        availability = await self.availability()
        if not availability.available or availability.model_version is None:
            raise EmbeddingProviderUnavailableError(
                "The configured local embedding model is unavailable."
            )
        try:
            response = await self._client.post(
                "/api/embed",
                json={"model": self._model, "input": list(texts), "truncate": False},
            )
            response.raise_for_status()
            payload = response.json()
        except (httpx.HTTPError, ValueError) as error:
            raise EmbeddingProviderUnavailableError(
                "The configured local embedding provider could not complete the request."
            ) from error
        embeddings = payload.get("embeddings") if isinstance(payload, dict) else None
        if not isinstance(embeddings, list) or len(embeddings) != len(texts):
            raise EmbeddingProviderInvalidResponseError(
                "Ollama returned an inconsistent embedding batch."
            )
        vectors = tuple(_validated_vector(item) for item in embeddings)
        dimensions = len(vectors[0])
        if any(len(vector) != dimensions for vector in vectors):
            raise EmbeddingProviderInvalidResponseError(
                "Ollama returned mixed embedding dimensions."
            )
        return EmbeddingBatch(
            vectors=vectors,
            provider_name="ollama",
            model_name=self._model,
            model_version=availability.model_version,
            dimensions=dimensions,
        )

    async def close(self) -> None:
        if self._owns_client:
            await self._client.aclose()


def build_embedding_provider(settings: Settings) -> EmbeddingProvider:
    if settings.embedding_provider == "disabled":
        return UnavailableEmbeddingProvider()
    if settings.ollama_embedding_model is None:  # pragma: no cover - validated by Settings
        raise RuntimeError("OLLAMA_EMBEDDING_MODEL is required for Ollama embeddings.")
    return OllamaEmbeddingProvider(
        base_url=settings.ollama_base_url.unicode_string(),
        model=settings.ollama_embedding_model,
        request_timeout_seconds=settings.embedding_request_timeout_seconds,
        health_timeout_seconds=settings.embedding_health_timeout_seconds,
    )


def _validated_vector(value: object) -> tuple[float, ...]:
    if not isinstance(value, list) or not value or len(value) > MAX_EMBEDDING_DIMENSIONS:
        raise EmbeddingProviderInvalidResponseError(
            "The embedding dimension is empty or exceeds the local vector-store limit."
        )
    vector: list[float] = []
    for item in value:
        if not isinstance(item, (int, float)) or isinstance(item, bool):
            raise EmbeddingProviderInvalidResponseError("An embedding contains a non-number.")
        number = float(item)
        if not math.isfinite(number):
            raise EmbeddingProviderInvalidResponseError("An embedding contains a non-finite value.")
        vector.append(number)
    if not any(number != 0 for number in vector):
        raise EmbeddingProviderInvalidResponseError("An embedding cannot be the zero vector.")
    return tuple(vector)
