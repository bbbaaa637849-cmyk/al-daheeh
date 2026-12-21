# ADR 0002: Bounded SymPy calculator operations

- Status: accepted
- Date: 2026-08-27

## Context

Phase 5 needs exact polynomial and linear-system answers while normal calculator input must
remain fast, private, and useful offline. Executing arbitrary strings through Python,
`eval`, `sympify`, or an unrestricted computer-algebra endpoint would make resource usage
and code-injection behavior difficult to bound. Reimplementing a full exact algebra system
in the mobile UI would duplicate the pure-Dart engine and substantially increase risk.

## Decision

Use the pure-Dart `calculator_engine` for all ordinary expressions and every local mode.
Use SymPy 1.14 behind FastAPI only for two explicit authenticated operations:

- polynomial roots for degrees one through five;
- unique square linear systems containing one through six variables.

Requests contain structured arrays of validated integer or rational strings and short
Latin variable names. Extra fields are rejected. The service constructs `Rational`,
`Symbol`, `Poly`, and `Matrix` objects directly and never accepts or parses an arbitrary
expression. Responses contain both a symbolic display string and finite real/imaginary
approximations. Shared JSON fixtures verify overlapping Dart/SymPy results.

SymPy is free/open source under the BSD license, maintained, compatible with the project's
Python runtime, and provides mature exact polynomial and linear algebra absent from the
standard library and current dependencies.

## Consequences

- Basic, scientific, fraction, complex, statistics, matrix, vector, and numerical work
  does not require network access.
- Exact equation/polynomial actions require the local authenticated API to be running.
- Arbitrary symbolic simplification is intentionally not claimed or exposed.
- Degree, dimension, input-length, and schema limits keep the contract testable; process
  isolation/time limits may still be added before accepting hostile public traffic.
- Extending symbolic capabilities requires a new structured schema, resource limits,
  API-client update, OpenAPI snapshot update, and tests rather than widening this endpoint.

## Alternatives considered

- An unrestricted SymPy expression endpoint was rejected because input semantics and
  computation cost are too broad for the MVP security boundary.
- A paid mathematics API was rejected by the local-first and zero-required-cost rules.
- Mobile-only approximate solvers remain available in the Dart package, but were not used
  as a substitute for the explicitly requested exact symbolic path.
