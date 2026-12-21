# ADR 0003: Provider-agnostic AI with optional local Ollama generation

- Status: accepted
- Date: 2026-08-29

## Context

Phase 6 needs authenticated educational conversations without requiring a paid AI API.
The mobile application must never contain provider secrets or depend directly on a model
runtime. Development and automated tests also need deterministic behavior when no model is
installed, while production-shaped runtime behavior must never pretend that a fake is AI.

The assistant needs different learning purposes, backend-owned system instructions,
bounded request context, private history, and a boundary that can accept another provider
later without exposing provider-specific payloads through the public API.

## Decision

Define `AIProvider` in the FastAPI provider layer with three operations: availability,
generation from a structured `AIProviderRequest`, and resource cleanup. The public result
contains response text, provider/model identity, and optional token counts.

Use two runtime states:

- `UnavailableAIProvider` is the safe default and reports why generation is unavailable.
  It never generates text.
- `OllamaAIProvider` is the first real adapter. It uses Ollama's local `/api/tags` endpoint
  to verify that the configured model is installed and `/api/chat` with `stream: false` for
  bounded chat generation.

Use `httpx.AsyncClient` inside the backend adapter. Provider addresses, model names, future
API keys, timeouts, and limits are environment configuration available only to FastAPI.
Flutter talks only to `/api/v1/ai` through the shared authenticated API client.

Store user-owned sessions in `ai_conversations` and ordered exchanges in `ai_messages`.
System instructions remain in the conversation row and never appear in response schemas.
Request context is size-bounded, explicitly labeled as untrusted reference material, and
is not persisted as a conversation message. Owner-scoped repository queries prevent one
student from reading, clearing, or sending to another student's conversation.

The deterministic provider fake lives only in the backend test tree. Provider unit tests
also use an HTTP mock transport, so the mandatory suite is fast and does not download a
model. A live Ollama smoke profile is optional and hardware-specific.

RAG, embeddings, automated retrieval, citations, streaming responses, tool execution, and
external provider adapters are outside this decision's implemented scope.

## Consequences

- The project runs and passes all required checks with no paid service and no local model.
- Students get an explicit unavailable state instead of fabricated output.
- Adding a future provider requires a backend adapter, configuration, contract tests, and
  a security/license review; it does not require Flutter to hold a provider credential.
- Conversation contents are sensitive PostgreSQL data. Retention, export, deletion,
  consent, moderation, and jurisdictional requirements must be resolved before production.
- Local generation quality, latency, memory, and model licensing vary by installed model;
  no default model is silently downloaded or endorsed.
- Context injection reduces accidental instruction following by separating reference data,
  but it is not a complete prompt-injection defense. Future RAG must authorize retrieval
  before context construction and add adversarial tests plus verifiable citations.

## Alternatives considered

- A paid hosted API was rejected because the first production prototype cannot require
  one and credentials must remain off-device.
- A deterministic mock as a runtime fallback was rejected because it would present canned
  output as a working AI capability.
- Flutter-to-Ollama communication was rejected because it leaks infrastructure details,
  bypasses server authorization/history/policy, and prevents safe future provider changes.
- Building RAG in the same slice was rejected because extraction, embeddings, authorization
  filtering, provenance, background jobs, and citations need their own complete tests.

## References

- [Ollama chat API](https://docs.ollama.com/api/chat)
- [Ollama model-list API](https://docs.ollama.com/api/tags)
