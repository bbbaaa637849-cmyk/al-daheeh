# ADR 0005: Immutable question revisions and server-side practice grading

## Status

Accepted for Phase 8 on 2026-09-13.

## Context

Students need to practice multiple-choice, true/false, numerical, and short-answer
questions without receiving an answer key before submission. Administrators also need to
correct and recategorize questions after publication without changing the meaning of
attempts that have already been graded.

Keeping the answer key on a mutable `questions` row would make historical results
unreproducible. Grading in Flutter would expose privileged data and allow modified clients
to award their own marks.

## Decision

- `questions` is the stable identity and current catalog classification.
- Every edit appends an immutable `question_revisions` row. The question points to its
  current revision, while attempts point to the exact revision that was answered.
- Localized prompts/explanations and options belong to a revision. Type-dependent correct
  answers and submitted answers use strictly validated JSONB scalar values.
- Student browse/detail responses intentionally omit both the correct answer and
  explanation. A protected submission endpoint validates, grades, persists the attempt,
  and only then returns feedback.
- Published visibility requires the question, revision, subject, optional chapter, and
  optional lesson to be published. Classification ownership is validated through the
  catalog service.
- Questions without attempts may be deleted. Once an attempt exists, deletion becomes
  archival so historical results remain valid.
- Admin import accepts bounded UTF-8 JSON or CSV content and runs in one transaction.

## Consequences

- Correcting a published question consumes more rows but preserves auditability and
  reproducible grading.
- Practice answers are private activity records and always include the authenticated user.
- Listing questions requires a join to the current revision and publication parents.
- The mobile UI can render questions without possessing answer keys. Offline answer
  grading is not claimed.
- Phase 8 exposes real admin APIs, but its Flutter Web management panel remains deferred
  by explicit product direction.

## Alternatives rejected

- Mutable answer keys were rejected because old scores could silently change meaning.
- Client-side grading was rejected because it leaks answers and trusts an untrusted client.
- One table with localized JSON blobs was rejected because translation uniqueness and
  option ordering need relational constraints and queryable ownership.
