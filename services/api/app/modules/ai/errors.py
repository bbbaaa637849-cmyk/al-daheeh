from app.core.errors import AppError


class AIGenerationUnavailableError(AppError):
    def __init__(self) -> None:
        super().__init__(
            status_code=503,
            code="ai_provider_unavailable",
            title="AI provider unavailable",
            detail="The configured AI model is not currently available.",
        )


class AIProviderResponseError(AppError):
    def __init__(self) -> None:
        super().__init__(
            status_code=502,
            code="ai_provider_invalid_response",
            title="Invalid AI provider response",
            detail="The AI provider returned an invalid response.",
        )


class EmbeddingUnavailableError(AppError):
    def __init__(self) -> None:
        super().__init__(
            status_code=503,
            code="embedding_provider_unavailable",
            title="Embedding provider unavailable",
            detail="A configured local embedding model is not currently available.",
        )


class RAGContextInsufficientError(AppError):
    def __init__(self) -> None:
        super().__init__(
            status_code=422,
            code="rag_context_insufficient",
            title="Educational context unavailable",
            detail=(
                "No sufficiently relevant authorized educational context was found "
                "for this question."
            ),
        )


class RAGSourceUnavailableError(AppError):
    def __init__(self) -> None:
        super().__init__(
            status_code=422,
            code="rag_source_unavailable",
            title="Content cannot be processed",
            detail="This content has no extractable text body or searchable PDF.",
        )
