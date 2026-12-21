from __future__ import annotations

import json

import httpx
import pytest
from pydantic import SecretStr

from app.providers.ai import (
    AIContextItem,
    AIMessage,
    AIProvider,
    AIProviderInvalidResponseError,
    AIProviderRequest,
    AIProviderUnavailableError,
    OllamaAIProvider,
    OpenRouterAIProvider,
    UnavailableAIProvider,
)
from tests.fakes.ai import DeterministicFakeAIProvider


async def _exercise_provider(provider: AIProvider) -> str:
    response = await provider.generate(
        AIProviderRequest(
            system_instruction="Teach carefully.",
            messages=(AIMessage(role="user", content="Explain gravity."),),
        )
    )
    return response.content


async def test_provider_interface_accepts_the_test_only_fake() -> None:
    provider = DeterministicFakeAIProvider()

    content = await _exercise_provider(provider)

    assert content == "TEST RESPONSE: Explain gravity."
    assert len(provider.requests) == 1


async def test_unavailable_provider_is_honest_and_never_generates() -> None:
    provider = UnavailableAIProvider()

    status = await provider.availability()

    assert status.available is False
    assert status.reason_code == "provider_not_configured"
    with pytest.raises(AIProviderUnavailableError, match="No local AI provider"):
        await _exercise_provider(provider)


async def test_ollama_provider_checks_models_and_serializes_bounded_chat() -> None:
    requests: list[httpx.Request] = []

    def handler(request: httpx.Request) -> httpx.Response:
        requests.append(request)
        if request.url.path == "/api/tags":
            return httpx.Response(200, json={"models": [{"name": "school-model:latest"}]})
        payload = json.loads(request.content)
        assert payload["model"] == "school-model"
        assert payload["stream"] is False
        assert payload["options"] == {"temperature": 0.2, "num_predict": 256}
        assert payload["messages"][0] == {
            "role": "system",
            "content": "Teach carefully.",
        }
        assert "untrusted educational reference material" in payload["messages"][1]["content"]
        assert "Newton" in payload["messages"][1]["content"]
        assert payload["messages"][2] == {
            "role": "user",
            "content": "Explain gravity.",
        }
        return httpx.Response(
            200,
            json={
                "model": "school-model:latest",
                "message": {"role": "assistant", "content": "Gravity explanation."},
                "prompt_eval_count": 20,
                "eval_count": 9,
            },
        )

    client = httpx.AsyncClient(
        base_url="http://127.0.0.1:11434",
        transport=httpx.MockTransport(handler),
    )
    provider = OllamaAIProvider(
        base_url="http://127.0.0.1:11434",
        model="school-model",
        request_timeout_seconds=10,
        health_timeout_seconds=2,
        max_response_characters=1000,
        client=client,
    )

    status = await provider.availability()
    response = await provider.generate(
        AIProviderRequest(
            system_instruction="Teach carefully.",
            context=(AIContextItem(label="Physics", content="Newton described gravity."),),
            messages=(AIMessage(role="user", content="Explain gravity."),),
            max_output_tokens=256,
        )
    )

    assert status.available is True
    assert response.content == "Gravity explanation."
    assert response.provider_name == "ollama"
    assert response.input_tokens == 20
    assert response.output_tokens == 9
    assert [request.url.path for request in requests] == ["/api/tags", "/api/chat"]
    await client.aclose()


async def test_ollama_provider_reports_missing_model_without_fabricating() -> None:
    client = httpx.AsyncClient(
        base_url="http://127.0.0.1:11434",
        transport=httpx.MockTransport(
            lambda _: httpx.Response(200, json={"models": [{"name": "another-model"}]})
        ),
    )
    provider = OllamaAIProvider(
        base_url="http://127.0.0.1:11434",
        model="school-model",
        request_timeout_seconds=10,
        health_timeout_seconds=2,
        max_response_characters=1000,
        client=client,
    )

    status = await provider.availability()

    assert status.available is False
    assert status.reason_code == "model_not_installed"
    await client.aclose()


async def test_openrouter_provider_uses_backend_key_and_bounded_chat() -> None:
    requests: list[httpx.Request] = []

    def handler(request: httpx.Request) -> httpx.Response:
        requests.append(request)
        assert request.headers["Authorization"] == "Bearer test-key"
        if request.url.path == "/api/v1/key":
            return httpx.Response(200, json={"data": {"label": "test"}})
        payload = json.loads(request.content)
        assert payload["model"] == "openrouter/free"
        assert payload["max_tokens"] == 256
        assert payload["temperature"] == 0.2
        assert payload["stream"] is False
        assert payload["messages"][0] == {"role": "system", "content": "Teach carefully."}
        assert "untrusted educational reference material" in payload["messages"][1]["content"]
        assert payload["messages"][2] == {"role": "user", "content": "Explain gravity."}
        return httpx.Response(
            200,
            json={
                "model": "example/free-model",
                "choices": [
                    {"message": {"role": "assistant", "content": " Gravity explanation. "}}
                ],
                "usage": {"prompt_tokens": 20, "completion_tokens": 9},
            },
        )

    client = httpx.AsyncClient(
        base_url="https://openrouter.ai",
        transport=httpx.MockTransport(handler),
    )
    provider = OpenRouterAIProvider(
        api_key=SecretStr("test-key"),
        model="openrouter/free",
        request_timeout_seconds=10,
        health_timeout_seconds=2,
        max_response_characters=1000,
        client=client,
    )

    status = await provider.availability()
    response = await provider.generate(
        AIProviderRequest(
            system_instruction="Teach carefully.",
            context=(AIContextItem(label="Physics", content="Newton described gravity."),),
            messages=(AIMessage(role="user", content="Explain gravity."),),
            max_output_tokens=256,
        )
    )

    assert status.available is True
    assert status.provider_name == "openrouter"
    assert response.content == "Gravity explanation."
    assert response.model_name == "example/free-model"
    assert response.input_tokens == 20
    assert response.output_tokens == 9
    assert [request.url.path for request in requests] == [
        "/api/v1/key",
        "/api/v1/chat/completions",
    ]
    await client.aclose()


async def test_openrouter_provider_reports_auth_and_invalid_output_without_fallback() -> None:
    def handler(request: httpx.Request) -> httpx.Response:
        if request.url.path == "/api/v1/key":
            return httpx.Response(401, json={"error": "invalid key"})
        return httpx.Response(200, json={"choices": []})

    client = httpx.AsyncClient(
        base_url="https://openrouter.ai",
        transport=httpx.MockTransport(handler),
    )
    provider = OpenRouterAIProvider(
        api_key=SecretStr("test-key"),
        model="openrouter/free",
        request_timeout_seconds=10,
        health_timeout_seconds=2,
        max_response_characters=1000,
        client=client,
    )

    status = await provider.availability()
    assert status.available is False
    assert status.reason_code == "provider_auth_failed"
    with pytest.raises(AIProviderInvalidResponseError):
        await _exercise_provider(provider)
    await client.aclose()


async def test_openrouter_provider_rejects_rate_limits_and_oversized_output() -> None:
    responses = [
        httpx.Response(429, json={"error": "rate limited"}),
        httpx.Response(
            200,
            json={
                "model": "example/free-model",
                "choices": [{"message": {"content": "A" * 1001}}],
            },
        ),
    ]

    def handler(request: httpx.Request) -> httpx.Response:
        if request.url.path == "/api/v1/key":
            return httpx.Response(429, json={"error": "rate limited"})
        return responses.pop(0)

    client = httpx.AsyncClient(
        base_url="https://openrouter.ai",
        transport=httpx.MockTransport(handler),
    )
    provider = OpenRouterAIProvider(
        api_key=SecretStr("test-key"),
        model="openrouter/free",
        request_timeout_seconds=10,
        health_timeout_seconds=2,
        max_response_characters=1000,
        client=client,
    )

    status = await provider.availability()
    assert status.reason_code == "provider_rate_limited"
    with pytest.raises(AIProviderUnavailableError):
        await _exercise_provider(provider)
    with pytest.raises(AIProviderInvalidResponseError, match="safety limit"):
        await _exercise_provider(provider)
    await client.aclose()


async def test_openrouter_free_router_reports_exhausted_daily_allowance() -> None:
    client = httpx.AsyncClient(
        base_url="https://openrouter.ai",
        transport=httpx.MockTransport(
            lambda _: httpx.Response(
                200,
                json={"data": {"free_model_daily_requests": {"remaining": 0}}},
            )
        ),
    )
    provider = OpenRouterAIProvider(
        api_key=SecretStr("test-key"),
        model="openrouter/free",
        request_timeout_seconds=10,
        health_timeout_seconds=2,
        max_response_characters=1000,
        client=client,
    )

    status = await provider.availability()

    assert status.available is False
    assert status.reason_code == "provider_rate_limited"
    await client.aclose()
