# 0017 — First-run onboarding and bootstrap routing

Status: accepted

## Context

The mobile app previously showed authentication or the protected home as soon as
session restoration finished. New students had no introduction to the library,
assistant, planner, or language choice. The existing authentication controller already
owns refresh-token restoration and its offline-safe error state.

## Decision

- Keep session restoration in the existing Riverpod authentication controller. A root
  gate shows a branded Flutter splash for at least 1.7 seconds and until the relevant
  local preference and session reads finish.
- Route a valid restored session to the protected home. Route an unauthenticated
  returning student to sign-in. Route a first-run student to three swipeable onboarding
  pages; skip and both final actions persist completion before opening the selected
  authentication tab.
- Store only the non-sensitive completion flag and initial locale choice with the
  already-deployed OS-backed storage dependency. A restored authenticated user marks
  onboarding complete so existing installs do not see it after logging out.
- Keep Arabic as the first-run default while preserving an existing student's account
  locale and the returning device's locale. The onboarding language switch updates
  Flutter localization and direction immediately and persists the choice.
- Reuse the shared light/dark themes, bundled typography, existing brand art, and local
  replaceable onboarding illustrations. No network service is required for these pages.
- Preserve the authentication retry screen if session restoration fails; a temporary
  network error is not treated as a first launch.

## Consequences

The first launch takes a predictable short pause while session state is checked. The
onboarding flag survives normal sign-out because sign-out deletes only authentication
credentials. Clearing application storage resets the flag. A storage read error has a
retry state rather than silently choosing a destination.
