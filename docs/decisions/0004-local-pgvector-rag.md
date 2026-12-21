# ADR 0004: Local educational RAG with PostgreSQL/pgvector and Ollama embeddings

- Status: accepted
- Date: 2026-09-05

## Context

Phase 7 must retrieve relevant Arabic or English material from authorized books, lessons,
and summaries before an AI answer is generated. Development cannot require a paid vector
database or embedding API. Content files are protected local objects, model choices can
change, ingestion can be slow, and a student must never retrieve draft or otherwise
unauthorized content.

## Decision

Keep retrieval inside the FastAPI modular monolith and use explicit replaceable
interfaces: `DocumentExtractor`, `Chunker`, `EmbeddingProvider`, `VectorRepository`, and
`ContextBuilder`.

The initial implementation uses:

- `pypdf` extraction from a bounded stream supplied by `StorageProvider`; no client path
  and no arbitrary filesystem path is accepted.
- deterministic page-aware character chunks with overlap and source hashes;
- Ollama's local `/api/embed` endpoint, with `/api/tags` model digest as the embedding
  version;
- PostgreSQL 16 plus the open-source `vector` extension and exact cosine distance;
- a PostgreSQL job table claimed with row locks, `SKIP LOCKED`, leases, and bounded
  retries; and
- structured citation rows created only from the chunks returned by retrieval.

Embedding identity is `(provider, model, version, dimensions)`. A variable-dimension
pgvector column permits replaceable models, while every query filters one exact identity.
No approximate index is created yet because the local corpus size and one long-lived model
dimension have not been measured. Reprocessing writes a new ingestion and supersedes the
previous successful source only after the replacement succeeds.

Student scope is exactly one published subject or a bounded list of published content
identifiers. The SQL vector query repeats catalog publication/hierarchy filters before
context construction. Missing or low-scoring context is an explicit error, not permission
to answer from invented sources. AI and embedding providers remain disabled by default.

## Consequences

- Local development needs a PostgreSQL installation that actually includes pgvector. The
  provided Compose image does; a plain portable PostgreSQL distribution may not.
- The API, database, Ollama (when enabled), and ingestion worker are separate local
  processes.
- Exact search is simple and correct for the MVP but will become slower as chunk count
  grows. Add a dimension-specific partial HNSW/IVFFlat index only after benchmarks and a
  migration plan.
- Changing the embedding model/digest requires explicit reprocessing. Old and new vector
  identities are never compared.
- `pypdf` does not provide OCR. Scanned PDFs honestly remain unsearchable until a separate,
  sandboxed, tested OCR slice is approved.
- Historical citations retain title/page/excerpt snapshots if an administrator removes
  the backing chunks; the live chunk foreign key becomes null.

## Alternatives rejected

- Hosted vector databases or paid embedding APIs: violate the local zero-paid-service
  baseline and add secret/vendor coupling.
- PostgreSQL arrays plus application-side cosine similarity: bypass the required vector
  abstraction and become an unindexed fake substitute for pgvector.
- Flutter-side extraction, embeddings, or direct Ollama access: exposes infrastructure,
  weakens authorization, and duplicates source-of-truth rules.
- In-request ingestion: creates unbounded latency and cannot provide durable status,
  retries, or safe reprocessing.
- Redis/Celery: unnecessary infrastructure for the measured local MVP; the database queue
  already supplies durable transactions and locking.

## References

- [pgvector](https://github.com/pgvector/pgvector)
- [pgvector Python SQLAlchemy integration](https://github.com/pgvector/pgvector-python)
- [Ollama embeddings API](https://docs.ollama.com/api/embed)
