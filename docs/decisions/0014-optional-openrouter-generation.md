# 0014 — Optional OpenRouter generation

## Context

The local MVP already has an `AIProvider` interface and an Ollama-compatible
implementation. The user requested a suitable provider from Bytez, NVIDIA NIM
Operator, and OpenRouter. NVIDIA's linked Operator manages NIM services on
Kubernetes, which adds infrastructure the local Windows MVP does not use. Bytez
offers a hosted model API, but its integration adds another protocol. OpenRouter
documents an HTTP chat-completions endpoint and a free-model router that fits the
existing message/response boundary without a new runtime dependency.

## Decision

Add `AI_PROVIDER=openrouter` as an opt-in backend generation adapter. Keep
`AI_PROVIDER=disabled` as the default and retain local Ollama. The backend alone
reads `OPENROUTER_API_KEY`; Flutter never receives it. The default model is
`openrouter/free`, and a model override is explicit. Availability checks the
current key endpoint. Generation sends bounded conversation and context to
`/api/v1/chat/completions`, rejects incomplete/oversized responses, and stores the
actual returned provider/model metadata through the existing service. No database
or public API schema change is needed.

OpenRouter free requests have rate limits and provider availability can change.
Generation failure keeps the existing honest unavailable/error behavior and does
not persist a fabricated exchange. A hosted request transmits conversation text
and any selected educational context to OpenRouter and the routed model provider;
deployment owners must review that data flow before enabling real student traffic.
The student-facing assistant is branded as `da7hee7` and does not render provider or
model identifiers. The hosted data flow remains documented for deployment owners;
a suitable privacy notice must be reviewed before real student traffic.
RAG embeddings remain an independent local provider/worker configuration.

## Consequences

This adapter requires no new Python package or paid service for the first release.
The default local MVP still runs with generation disabled. Live operation requires
an account key and a network connection; deterministic mock transport tests cover
serialization, auth failure, and invalid output without incurring API use.

Sources reviewed on 2026-11-13: [OpenRouter chat API](https://openrouter.ai/docs/api/api-reference/chat/send-chat-completion-request),
[free-model route and limits](https://openrouter.ai/collections/free-models/),
[NVIDIA NIM Operator](https://docs.nvidia.com/nim-operator/latest/index.html),
and [Bytez pricing](https://bytez.com/api/pricing).
