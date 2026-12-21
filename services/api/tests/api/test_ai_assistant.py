from __future__ import annotations

import httpx
from fastapi import FastAPI

from tests.fakes.ai import DeterministicFakeAIProvider


async def _headers(
    client: httpx.AsyncClient, email: str, *, ui_locale: str = "en"
) -> dict[str, str]:
    response = await client.post(
        "/api/v1/auth/register",
        json={
            "email": email,
            "display_name": "AI Student",
            "password": "correct horse battery staple",
            "password_confirmation": "correct horse battery staple",
            "preferred_ui_locale": ui_locale,
            "preferred_content_locale": "en",
        },
    )
    assert response.status_code == 201, response.text
    return {"Authorization": f"Bearer {response.json()['tokens']['access_token']}"}


async def _conversation(
    client: httpx.AsyncClient,
    headers: dict[str, str],
    *,
    title: str = "Physics help",
    purpose: str = "explain_concept",
) -> dict[str, object]:
    response = await client.post(
        "/api/v1/ai/conversations",
        headers=headers,
        json={"title": title, "purpose": purpose},
    )
    assert response.status_code == 201, response.text
    return response.json()


async def test_ai_endpoints_require_authentication(client: httpx.AsyncClient) -> None:
    capabilities = await client.get("/api/v1/ai/capabilities")
    conversations = await client.get("/api/v1/ai/conversations")

    assert capabilities.status_code == 401
    assert conversations.status_code == 401


async def test_disabled_provider_reports_unavailable_and_persists_no_fake_answer(
    client: httpx.AsyncClient,
) -> None:
    headers = await _headers(client, "disabled.ai@example.com")
    capabilities = await client.get("/api/v1/ai/capabilities", headers=headers)
    conversation = await _conversation(client, headers)

    generated = await client.post(
        f"/api/v1/ai/conversations/{conversation['id']}/messages",
        headers=headers,
        json={"content": "Explain gravity."},
    )
    detail = await client.get(f"/api/v1/ai/conversations/{conversation['id']}", headers=headers)

    assert capabilities.status_code == 200
    assert capabilities.json()["available"] is False
    assert capabilities.json()["reason_code"] == "provider_not_configured"
    assert generated.status_code == 503
    assert generated.json()["code"] == "ai_provider_unavailable"
    assert detail.json()["messages"] == []


async def test_conversation_history_context_and_system_instruction_are_persisted_safely(
    client: httpx.AsyncClient,
    test_app: FastAPI,
) -> None:
    provider = DeterministicFakeAIProvider()
    test_app.state.ai_provider = provider
    headers = await _headers(client, "history.ai@example.com")
    conversation = await _conversation(client, headers)
    empty_conversation = await _conversation(client, headers, title="Empty")

    generated = await client.post(
        f"/api/v1/ai/conversations/{conversation['id']}/messages",
        headers=headers,
        json={
            "content": "Explain gravity.",
            "context": [
                {
                    "label": "Physics note",
                    "content": "Objects attract each other.",
                    "source_id": "student-note-1",
                }
            ],
        },
    )
    detail = await client.get(f"/api/v1/ai/conversations/{conversation['id']}", headers=headers)
    history = await client.get("/api/v1/ai/conversations", headers=headers)

    assert generated.status_code == 201, generated.text
    assert generated.json()["assistant_message"]["content"] == ("TEST RESPONSE: Explain gravity.")
    assert [message["role"] for message in detail.json()["messages"]] == [
        "user",
        "assistant",
    ]
    assert detail.json()["messages"][1]["provider_name"] == "test-fake"
    assert history.json()["items"][0]["message_count"] == 2
    assert history.json()["items"][0]["last_message_preview"] == ("TEST RESPONSE: Explain gravity.")
    assert any(
        item["id"] == empty_conversation["id"]
        and item["message_count"] == 0
        and item["last_message_preview"] is None
        for item in history.json()["items"]
    )
    assert "system_instruction" not in detail.json()
    assert "Current task:" in provider.requests[0].system_instruction
    assert provider.requests[0].context[0].source_id == "student-note-1"

    second = await client.post(
        f"/api/v1/ai/conversations/{conversation['id']}/messages",
        headers=headers,
        json={"content": "Give one example."},
    )
    assert second.status_code == 201
    assert [message.role for message in provider.requests[1].messages] == [
        "user",
        "assistant",
        "user",
    ]
    updated_history = await client.get("/api/v1/ai/conversations", headers=headers)
    assert updated_history.json()["items"][0]["message_count"] == 4
    assert updated_history.json()["items"][0]["last_message_preview"] == (
        "TEST RESPONSE: Give one example."
    )


async def test_language_neutral_question_uses_students_ui_locale(
    client: httpx.AsyncClient,
    test_app: FastAPI,
) -> None:
    provider = DeterministicFakeAIProvider()
    test_app.state.ai_provider = provider
    for locale in ("ar", "en"):
        headers = await _headers(client, f"{locale}.language.ai@example.com", ui_locale=locale)
        conversation = await _conversation(client, headers)
        response = await client.post(
            f"/api/v1/ai/conversations/{conversation['id']}/messages",
            headers=headers,
            json={"content": "2+2"},
        )
        assert response.status_code == 201, response.text

    assert "Respond in Modern Standard Arabic" in provider.requests[0].system_instruction
    assert "Respond in English" in provider.requests[1].system_instruction
    assert all("plain text" in request.system_instruction for request in provider.requests)


async def test_clear_conversation_removes_messages_but_keeps_the_session(
    client: httpx.AsyncClient,
    test_app: FastAPI,
) -> None:
    test_app.state.ai_provider = DeterministicFakeAIProvider()
    headers = await _headers(client, "clear.ai@example.com")
    conversation = await _conversation(client, headers)
    path = f"/api/v1/ai/conversations/{conversation['id']}"
    await client.post(f"{path}/messages", headers=headers, json={"content": "Question"})

    cleared = await client.delete(f"{path}/messages", headers=headers)
    detail = await client.get(path, headers=headers)

    assert cleared.status_code == 204
    assert detail.status_code == 200
    assert detail.json()["message_count"] == 0
    assert detail.json()["messages"] == []


async def test_conversations_are_isolated_between_students(
    client: httpx.AsyncClient,
    test_app: FastAPI,
) -> None:
    test_app.state.ai_provider = DeterministicFakeAIProvider()
    owner = await _headers(client, "owner.ai@example.com")
    other = await _headers(client, "other.ai@example.com")
    conversation = await _conversation(client, owner)
    path = f"/api/v1/ai/conversations/{conversation['id']}"

    read = await client.get(path, headers=other)
    send = await client.post(f"{path}/messages", headers=other, json={"content": "Intrude"})
    clear = await client.delete(f"{path}/messages", headers=other)

    assert read.status_code == 404
    assert send.status_code == 404
    assert clear.status_code == 404


async def test_ai_request_validation_rejects_unbounded_or_unknown_inputs(
    client: httpx.AsyncClient,
) -> None:
    headers = await _headers(client, "validation.ai@example.com")
    invalid_purpose = await client.post(
        "/api/v1/ai/conversations",
        headers=headers,
        json={"purpose": "pretend_capability"},
    )
    conversation = await _conversation(client, headers)
    path = f"/api/v1/ai/conversations/{conversation['id']}/messages"
    blank = await client.post(path, headers=headers, json={"content": "   "})
    extra = await client.post(
        path,
        headers=headers,
        json={"content": "Question", "api_key": "must-not-be-accepted"},
    )
    excessive_context = await client.post(
        path,
        headers=headers,
        json={
            "content": "Question",
            "context": [{"label": f"part-{index}", "content": "x" * 3000} for index in range(5)],
        },
    )

    for response in (invalid_purpose, blank, extra, excessive_context):
        assert response.status_code == 422
        assert response.json()["code"] == "validation_error"


async def test_conversation_lists_use_bounded_cursor_pagination(
    client: httpx.AsyncClient,
) -> None:
    headers = await _headers(client, "pagination.ai@example.com")
    for index in range(3):
        await _conversation(client, headers, title=f"Conversation {index}", purpose="general")

    first = await client.get("/api/v1/ai/conversations?limit=2", headers=headers)
    cursor = first.json()["next_cursor"]
    second = await client.get(
        "/api/v1/ai/conversations",
        headers=headers,
        params={"limit": 2, "cursor": cursor},
    )

    assert first.status_code == 200
    assert len(first.json()["items"]) == 2
    assert cursor is not None
    assert second.status_code == 200
    assert len(second.json()["items"]) == 1
    assert second.json()["next_cursor"] is None
    identifiers = {item["id"] for item in first.json()["items"] + second.json()["items"]}
    assert len(identifiers) == 3
