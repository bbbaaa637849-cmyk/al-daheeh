"""Isolated PDF inspection entrypoint executed in a bounded child process."""

from __future__ import annotations

import json
import sys
from pathlib import Path

from pypdf import PdfReader
from pypdf.errors import PdfReadError


def _apply_posix_limits() -> None:
    if sys.platform == "win32":
        return
    try:
        import resource

        # Limit child CPU time (30s) and address space (512 MiB) on POSIX hosts.
        resource.setrlimit(resource.RLIMIT_CPU, (30, 30))
        if hasattr(resource, "RLIMIT_AS"):
            limit = 512 * 1024 * 1024
            resource.setrlimit(resource.RLIMIT_AS, (limit, limit))
    except Exception:
        # Restricted containers may not permit raising/setting POSIX rlimits.
        return


def inspect_pdf_file(path: Path, max_pages: int) -> dict[str, object]:
    if not path.exists() or path.stat().st_size == 0:
        return {
            "ok": False,
            "code": "invalid_pdf_signature",
            "detail": "The uploaded bytes do not have a valid PDF signature.",
        }
    with path.open("rb") as handle:
        header = handle.read(8)
    if not header.startswith(b"%PDF-"):
        return {
            "ok": False,
            "code": "invalid_pdf_signature",
            "detail": "The uploaded bytes do not have a valid PDF signature.",
        }
    try:
        reader = PdfReader(path, strict=True)
        if reader.is_encrypted:
            return {
                "ok": False,
                "code": "encrypted_pdf_not_supported",
                "detail": "Encrypted PDF files are not supported.",
            }
        page_count = len(reader.pages)
        if page_count < 1:
            return {
                "ok": False,
                "code": "empty_pdf",
                "detail": "The PDF must contain at least one page.",
            }
        if page_count > max_pages:
            return {
                "ok": False,
                "code": "pdf_page_limit_exceeded",
                "detail": f"The PDF must not exceed {max_pages} pages.",
            }
        text_available = any(
            bool((reader.pages[index].extract_text() or "").strip())
            for index in range(min(page_count, 20))
        )
        return {
            "ok": True,
            "page_count": page_count,
            "text_available": text_available,
        }
    except (PdfReadError, OSError, ValueError):
        return {
            "ok": False,
            "code": "malformed_pdf",
            "detail": "The uploaded PDF is malformed or unreadable.",
        }


def main(argv: list[str] | None = None) -> int:
    _apply_posix_limits()
    args = sys.argv[1:] if argv is None else argv
    if len(args) != 2:
        sys.stdout.write(
            json.dumps(
                {
                    "ok": False,
                    "code": "malformed_pdf",
                    "detail": "Invalid inspector arguments.",
                }
            )
        )
        return 2
    path = Path(args[0])
    try:
        max_pages = int(args[1])
    except ValueError:
        sys.stdout.write(
            json.dumps(
                {
                    "ok": False,
                    "code": "malformed_pdf",
                    "detail": "Invalid page limit.",
                }
            )
        )
        return 2
    result = inspect_pdf_file(path, max_pages)
    sys.stdout.write(json.dumps(result))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
