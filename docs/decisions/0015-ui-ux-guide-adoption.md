# 0015 - Adopt the Student Learning UI/UX design guide

Status: accepted

## Context

The implemented student and admin applications already expose the real workflows shown
in the approved UI/UX guide, but the Phase 16 theme used a teal seed and several screens
assembled their own hero, navigation, and card treatments. The guide defines a clearer
shared identity: royal blue and sky blue for trust and navigation, cyan and turquoise for
active/progress accents, soft subject cards, and a deep navy study surface in dark mode.

The guide also illustrates controls that change product behavior, including a manual
theme selector. Repository rules require every control to have real persisted and tested
behavior. The profile redesign was later explicitly requested, so the selector now stores
its light/dark choice in OS-backed local storage; before the first choice, the application
continues to follow the operating-system theme.

## Decision

- Make `packages/design_system` the source of truth for the guide's brand colors:
  `#0F4C81`, `#0284C7`, `#06B6D4`, `#14B8A6`, `#0B132B`, and `#1E293B`, plus the
  documented success, warning, and error semantics.
- Expose the palette through Material `ColorScheme`, `StudyPalette`, and reusable
  gradient, section-header, and tonal-icon components. Both Flutter applications consume
  the same light/dark implementation.
- Bundle the bilingual Cairo variable font in `packages/design_system` under the SIL
  Open Font License 1.1. The shared theme uses it for both Arabic and English so the
  typography remains stable when a device has a custom system font installed. The font
  is packaged with the apps and is never fetched at runtime.
- Restyle the mobile authentication and subjects home screens around the guide's gradient
  identity, paired quick actions, and soft subject grid. Restyle the admin wide navigation
  and metric cards around the same identity. Existing feature screens inherit the updated
  fields, cards, buttons, dialogs, chips, states, and navigation themes.
- Preserve locale-driven RTL/LTR mirroring, the system theme as the initial default,
  persisted manual light/dark selection, minimum target sizes, enlarged-text behavior,
  and real loading/empty/error states.
- Do not copy screenshots or load remote runtime assets. Do not add illustrated controls
  that are not backed by existing behavior.

## Consequences and rollback

The change is presentation-only: API contracts, repositories, authorization, stored
data, and calculator behavior do not change. Central tokens keep the mobile and admin
applications synchronized and make future guide refinements local to the shared package.

The theme preference is device-local and deliberately separate from the server-owned
student profile. Rollback consists of restoring the previous shared theme and screen
compositions and removing the local preference key; no database migration or user-data
conversion is involved.
