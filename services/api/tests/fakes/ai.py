from __future__ import annotations

from app.providers.ai import (
    AIProviderAvailability,
    AIProviderRequest,
    AIProviderResponse,
)


class DeterministicFakeAIProvider:
    """A deterministic test double that is intentionally unavailable to app configuration."""

    def __init__(self) -> None:
        self.requests: list[AIProviderRequest] = []

    async def availability(self) -> AIProviderAvailability:
        return AIProviderAvailability(
            available=True,
            provider_name="test-fake",
            model_name="deterministic-test-model",
        )

    async def generate(self, request: AIProviderRequest) -> AIProviderResponse:
        self.requests.append(request)
        user_message = request.messages[-1].content
        return AIProviderResponse(
            content=f"TEST RESPONSE: {user_message}",
            provider_name="test-fake",
            model_name="deterministic-test-model",
            input_tokens=10,
            output_tokens=5,
        )

    async def close(self) -> None:
        return None
