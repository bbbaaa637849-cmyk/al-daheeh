# ADR 0019: Local Arabic/English OCR Pipeline for Scanned PDFs

## Status

Accepted.

## Context

Scanned or image-only PDFs are uploaded with `text_available = false`. Previously, they were
readable in the mobile viewer, but neither searchable by students nor indexable for RAG.
The platform must remain locally runnable with free open-source tools and must report honest
unavailability when OCR binaries are absent.

## Decision

1. **Replaceable `OcrProvider` Boundary (`services/api/app/providers/ocr.py`)**:
   - Define `OcrProvider` with `availability()` and `extract_pdf_pages(...)`.
   - `DisabledOcrProvider` is the default (`OCR_PROVIDER=disabled`) and returns an honest
     unavailable state without fabricating text.
   - `TesseractOcrProvider` (`OCR_PROVIDER=tesseract`) runs local `pdftoppm` and `tesseract`
     via `asyncio.create_subprocess_exec` (no shell execution), bounded by `OCR_MAX_PAGES`,
     `OCR_DPI`, `OCR_LANGUAGES` (default `ara+eng`), and wall-clock `OCR_TIMEOUT_SECONDS`.
     Missing local binaries are reported honestly by `availability()`.

2. **PostgreSQL Storage & Background Queue (`20261202_21_pdf_ocr.py`)**:
   - Add `ocr_status` (`not_needed | not_requested | queued | processing | completed | failed`)
     and `ocr_error_detail` to `stored_files`.
   - Store per-page extracted OCR text in `stored_file_ocr_pages` (`UNIQUE(stored_file_id, page_number)`).
   - Queue OCR work in `ocr_jobs` using PostgreSQL `FOR UPDATE SKIP LOCKED` leasing, processed
     by the existing local worker (`python -m app.workers.rag`) without adding Redis.

3. **Authorized Search, RAG Integration, and Client UI**:
   - Admin endpoints: `GET /api/v1/admin/files/ocr/capability`, `GET/POST /api/v1/admin/files/{file_id}/ocr`.
   - Student/Admin search endpoint: `GET /api/v1/files/{file_id}/ocr-search?q=...` enforces the
     exact publication/visibility boundary used by protected file downloads and returns `409`
     (`ocr_not_completed`) if OCR has not finished.
   - RAG discovery and extraction consume completed `stored_file_ocr_pages` with real page
     citations for scanned PDFs.
   - Admin Web surfaces OCR status badges and a **Run OCR** action for scanned PDFs; Mobile
     enables search on scanned PDFs only when `ocr_status == "completed"`.
