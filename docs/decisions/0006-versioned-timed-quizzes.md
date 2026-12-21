# ADR 0006: Versioned quizzes with server-timed attempts

## Status

Accepted for Phase 9 on 2026-09-14.

## Context

Students need timed quizzes assembled from the Question Bank, with stable randomization,
resumable answers, trustworthy scores, and post-submission explanations. Administrators
must be able to update or unpublish a quiz without changing an attempt already in progress
or invalidating a historical result.

A client-owned timer or score can be modified. A mutable quiz composition can also cause
the questions, pass rule, or maximum score of an old attempt to change after submission.

## Decision

- `quizzes` is the stable categorized identity. Each create/edit/question-set change
  appends an immutable `quiz_revisions` row with translations and exact available question
  revisions.
- Publishing marks the current revision as the composition used for new attempts.
  Unpublishing blocks discovery and new starts, but an authorized owner can finish an
  existing attempt against its original revision.
- Starting a quiz locks creation and enforces at most one active attempt for each
  `(user, quiz)` pair. A repeated start resumes that attempt.
- `quiz_attempt_questions` snapshots the selected question revisions and randomized
  question/option order. This makes resume and historical review deterministic.
- Answers are validated and stored by the backend. Active-attempt schemas never contain
  correct answers, explanations, awarded marks, or correctness.
- PostgreSQL UTC timestamps and the configured time limit determine expiry. Submission
  locks and finalizes the attempt exactly once, calculates all scores and statistics on
  the server, and rejects duplicate submissions.
- Finalized results include score, maximum score, percentage, pass state, time spent,
  correct/wrong/unanswered counts, weak topics, and an explanation-bearing review.

## Consequences

- Revision and attempt snapshots consume additional rows but preserve reproducible scores.
- Random selection cannot be recalculated on resume; persisted ordering is authoritative.
- Saving an answer is an authenticated server write, so this phase does not claim offline
  quiz support.
- Backend admin APIs are complete, while the Flutter Web quiz panel remains deferred by
  explicit product direction.

## Alternatives rejected

- Client-side timing and scoring were rejected because a modified client can bypass both.
- Reusing mutable current questions at submission was rejected because edits could change
  the meaning of an in-progress attempt.
- Creating a new attempt on every start was rejected because it enables duplicate active
  attempts and inconsistent timing.
- Re-randomizing on each read was rejected because navigation and resume would be unstable.
