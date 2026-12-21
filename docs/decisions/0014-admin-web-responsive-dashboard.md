# ADR 0014: Responsive admin web dashboard and stored metrics

Status: Accepted (2026-11-20)

## Context

The separate Flutter Web admin app already owns authenticated catalog, account,
assessment, RAG, and announcement workflows. Its original long navigation rail and
list-only overview did not match the requested desktop/mobile layout. The repository
forbids fabricated operational statistics and client-only access control.

## Decision

- Keep the Flutter Web app and its existing repository/API boundaries. A right-side
  Arabic sidebar becomes an RTL drawer with a five-destination bottom bar below 960 px.
- Keep the backend's `admin` role check on every protected endpoint. The web composition
  root also refuses to render the admin shell for a restored non-admin account.
- Extend the dashboard read model without storing aggregates. Completed quizzes count
  submitted quiz attempts. Study hours sum the duration of completed study sessions.
  Indexed sources count distinct published content with completed document ingestion.
  The weekly chart uses completed session duration by UTC end date and submitted quiz
  attempts. These definitions can be changed only with contract and test updates.
- Use the existing brand icon in a web manifest for standalone PWA installation. Admin
  authentication still requires the same-origin secure cookie and a production HTTPS
  origin; installation adds no offline data capability.

## Consequences

The dashboard stays honest when its tables are empty and can be refreshed from the API.
The visual shell does not add a second account or authorization model. Search in the
top bar locates admin sections; resource lists retain their own server-side searches.
The existing backend supports only `student` and `admin` roles, so no supervisor role is
represented until a separately authorized role slice is implemented.
