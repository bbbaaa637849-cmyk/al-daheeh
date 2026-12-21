# ADR 0001: Use pdfrx behind a mobile PDF viewer adapter

- Status: accepted
- Date: 2026-08-27

## Context

Phase 4 needs an in-app Flutter PDF reader with local rendering, page navigation, zoom,
and text search when the validated PDF contains extractable text. The first release must
not depend on a paid renderer or hosted PDF service. Reading state and widget tests must
also remain independent of renderer internals.

## Decision

Use the MIT-licensed `pdfrx` Flutter package for the production renderer. Keep it behind
the app-owned `PdfViewerAdapter`, while document download, authorization, validation,
progress, and page bookmarks remain in the shared API client and reader domain.

The first implementation downloads an authenticated PDF through `ApiClient` into bounded
memory and then constructs `PdfViewer.data`. The client rejects responses above 50 MiB,
non-PDF MIME types, and bytes without the `%PDF-` signature. Search is exposed only when
backend inspection marks `text_available`; no OCR behavior is implied.

## Consequences

- Navigation, pinch/control zoom, and text-match highlighting work without a paid service.
- Widget tests substitute a deterministic adapter and do not initialize native PDFium.
- Access-token refresh and response validation stay in the existing network boundary.
- A full document is buffered before rendering. This is acceptable under the current
  tighter backend upload limit, but authenticated byte-range rendering should be measured
  on target devices before limits grow or offline downloads are introduced.
- Renderer upgrades require Flutter analysis/tests plus an Android/iOS build check because
  native PDFium packaging is part of the dependency.

## Sources

- [Package and platform/features](https://pub.dev/packages/pdfrx)
- [API documentation](https://pub.dev/documentation/pdfrx/latest/)
- [MIT license](https://github.com/espresso3389/pdfrx/blob/master/LICENSE)
