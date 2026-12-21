# 0013 — Shared Flutter design system

Status: accepted (Phase 16)

## Context

The student and admin apps had separate seed themes. Global Material defaults left
fields, cards, dialogs, and navigation inconsistent, and the admin app lacked a dark
theme. Seven phone bottom destinations were too crowded. Improving presentation must
not change repository behavior or educational calculations.

## Decision

- Add the local Flutter-only `packages/design_system` package. `StudyTheme.light/dark`
  owns semantic Material 3 colors and component themes; `StudySpace`, `StudyRadius`,
  and `StudyElevation` are the documented layout scale. `StudyPalette` carries only
  semantic accents that `ColorScheme` does not name. No hosted font or image is needed.
- Let operating-system brightness select the theme in both applications. Use Flutter's
  platform font fallback for Arabic and English; the design system changes hierarchy,
  weights, and line heights without embedding a font that may lack Arabic glyphs.
- Keep buttons and icon targets at least 44–48 logical pixels. Use directional spacing,
  localized labels/tooltips, semantic states, visible focus indicators, and tested RTL
  layout. Avoid color-only status communication.
- Give phones five direct student destinations plus a labeled More sheet for Workspace
  and Profile; use a full rail on larger viewports. Use a scrollable admin rail on wide
  screens and a drawer on compact screens. Preserve screen state in the student stack.
- Use `StudyStateView` for recurring loading/empty/error patterns with an optional real
  retry callback. Existing feature-owned messages remain localized in ARB catalogs.

## Consequences and rollback

Visual changes propagate to both clients without touching backend APIs. Some old widget
tests depend on exact placement; they must be re-run whenever global component density
changes. New features should consume tokens instead of introducing arbitrary values.
Rollback consists of removing the path dependency and restoring the previous app themes;
no database migration or user data conversion is involved.

## Student night-mode extension (November 2026)

The student app now persists an explicit `light`, `dark`, or `system` choice in local
platform storage. Its composition root reads this value before the first Flutter frame;
the admin app continues to follow the OS. The Android launch window uses the dark canvas
so a saved dark preference does not expose a white native splash while storage loads.

The dark semantic palette has a `#0B132B` canvas, `#1E293B` surfaces, `#334155`
borders, cyan/turquoise accents, light primary text and slate secondary text. Cards,
dialogs, sheets, the floating phone dock and system bars derive from these tokens.
Shared gradient progress bars and progress charts display only stored measurements.
The seven student feature screens adapt through the shared theme and their own semantic
accents; the calculator keeps its distinct instrument palette.

The PDF reader filters rendered pages to a `#111827` night surface, while keeping its
toolbar outside the filter. Search highlights are pre-adjusted to remain cyan after
filtering. Since `pdfrx` renders a complete page, embedded photos and diagrams are
color-transformed too; the reader does not claim a text-only PDF recoloring capability.
Reader chrome hides when the student pans/zooms and returns on a page tap.

## Bidirectional language extension (December 2026)

The two Flutter clients continue to use matching JSON-formatted ARB message catalogs
and generated typed localizations. Arabic is the default when the student has no saved
language or account preference. The student composition root loads onboarding and
language preferences before the first frame; profile changes update the local choice
and the authenticated account preference. The admin entry point loads its UI language
from browser `localStorage` and synchronizes the root HTML `lang` and `dir` attributes.
The small `package:web` dependency is already part of Flutter Web's dependency tree
and provides typed browser storage and document access without a JavaScript shim.

The shared theme uses the existing Cairo asset for Arabic and a bundled Inter variable
font for English. The Inter asset and its SIL Open Font License are kept together in
`packages/design_system/assets/fonts`. Flutter `Directionality`, directional padding
and alignment, and Material's direction-aware icons mirror navigation and control order.
Mathematical notation and scientific-calculator keys keep their fixed orientation.
Changing language does not alter stored educational content or server data.
