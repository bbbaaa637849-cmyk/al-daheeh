from __future__ import annotations

from pathlib import Path

import pytest

from app.providers.ocr import (
    DisabledOcrProvider,
    OcrUnavailableError,
    TesseractOcrProvider,
    _sorted_rendered_pages,
)


async def test_disabled_ocr_provider_reports_honest_unavailable_state(tmp_path: Path) -> None:
    provider = DisabledOcrProvider(languages="ara+eng")
    availability = await provider.availability()

    assert availability.available is False
    assert availability.provider_name == "disabled"
    assert availability.languages == "ara+eng"
    assert availability.reason is not None

    with pytest.raises(OcrUnavailableError):
        await provider.extract_pdf_pages(tmp_path / "scan.pdf", max_pages=5, languages="ara+eng")


async def test_tesseract_provider_reports_missing_binaries_honestly(tmp_path: Path) -> None:
    provider = TesseractOcrProvider(
        tesseract_cmd="definitely-missing-tesseract-binary",
        pdftoppm_cmd="definitely-missing-pdftoppm-binary",
        languages="ara+eng",
    )
    availability = await provider.availability()

    assert availability.available is False
    assert availability.provider_name == "tesseract"
    assert "definitely-missing-tesseract-binary" in (availability.reason or "")
    assert "definitely-missing-pdftoppm-binary" in (availability.reason or "")

    with pytest.raises(OcrUnavailableError):
        await provider.extract_pdf_pages(tmp_path / "scan.pdf", max_pages=5, languages="ara+eng")


def test_sorted_rendered_pages_orders_numerically(tmp_path: Path) -> None:
    for name in ("page-10.png", "page-2.png", "page-1.png", "ignore.png"):
        (tmp_path / name).write_bytes(b"png")

    ordered = _sorted_rendered_pages(tmp_path)
    assert [page for page, _ in ordered] == [1, 2, 10]
