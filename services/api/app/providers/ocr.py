from __future__ import annotations

import asyncio
import re
import shutil
import tempfile
import time
from dataclasses import dataclass
from pathlib import Path
from typing import Protocol

from app.core.config import Settings
from app.providers.document import clean_text

_PAGE_NUMBER_RE = re.compile(r"-(\d+)\.png$")


@dataclass(frozen=True, slots=True)
class OcrProviderAvailability:
    available: bool
    provider_name: str
    version: str
    languages: str
    reason: str | None = None


@dataclass(frozen=True, slots=True)
class OcrExtractedPage:
    page_number: int
    text: str


class OcrProviderError(Exception):
    """Raised when local OCR extraction fails."""


class OcrUnavailableError(OcrProviderError):
    """Raised when no local OCR runtime is configured or installed."""


class OcrProvider(Protocol):
    provider_name: str
    version: str

    async def availability(self) -> OcrProviderAvailability: ...

    async def extract_pdf_pages(
        self,
        pdf_path: Path,
        *,
        max_pages: int,
        languages: str,
    ) -> tuple[OcrExtractedPage, ...]: ...


class DisabledOcrProvider:
    provider_name = "disabled"
    version = "disabled-v1"

    def __init__(self, *, languages: str = "ara+eng") -> None:
        self._languages = languages

    async def availability(self) -> OcrProviderAvailability:
        return OcrProviderAvailability(
            available=False,
            provider_name=self.provider_name,
            version=self.version,
            languages=self._languages,
            reason="OCR is disabled in server configuration.",
        )

    async def extract_pdf_pages(
        self,
        pdf_path: Path,
        *,
        max_pages: int,
        languages: str,
    ) -> tuple[OcrExtractedPage, ...]:
        raise OcrUnavailableError("Local OCR is disabled in server configuration.")


class TesseractOcrProvider:
    provider_name = "tesseract"
    version = "tesseract-pdftoppm-v1"

    def __init__(
        self,
        *,
        tesseract_cmd: str = "tesseract",
        pdftoppm_cmd: str = "pdftoppm",
        languages: str = "ara+eng",
        dpi: int = 200,
        timeout_seconds: float = 120.0,
    ) -> None:
        self._tesseract_cmd = tesseract_cmd
        self._pdftoppm_cmd = pdftoppm_cmd
        self._languages = languages
        self._dpi = dpi
        self._timeout_seconds = timeout_seconds

    async def availability(self) -> OcrProviderAvailability:
        tesseract_bin = shutil.which(self._tesseract_cmd)
        pdftoppm_bin = shutil.which(self._pdftoppm_cmd)
        missing: list[str] = []
        if tesseract_bin is None:
            missing.append(self._tesseract_cmd)
        if pdftoppm_bin is None:
            missing.append(self._pdftoppm_cmd)
        if missing:
            return OcrProviderAvailability(
                available=False,
                provider_name=self.provider_name,
                version=self.version,
                languages=self._languages,
                reason=f"Required local OCR executable(s) not found: {', '.join(missing)}.",
            )
        return OcrProviderAvailability(
            available=True,
            provider_name=self.provider_name,
            version=self.version,
            languages=self._languages,
        )

    async def extract_pdf_pages(
        self,
        pdf_path: Path,
        *,
        max_pages: int,
        languages: str,
    ) -> tuple[OcrExtractedPage, ...]:
        status = await self.availability()
        if not status.available:
            raise OcrUnavailableError(status.reason or "Local OCR binaries are unavailable.")
        if max_pages < 1:
            raise OcrProviderError("max_pages must be positive.")

        deadline = time.monotonic() + self._timeout_seconds
        with tempfile.TemporaryDirectory(prefix="pdf-ocr-") as temp_dir:
            temp_path = Path(temp_dir)
            prefix = temp_path / "page"
            await _run_subprocess(
                [
                    self._pdftoppm_cmd,
                    "-png",
                    "-r",
                    str(self._dpi),
                    "-f",
                    "1",
                    "-l",
                    str(max_pages),
                    str(pdf_path),
                    str(prefix),
                ],
                deadline=deadline,
                error_label="PDF rasterization",
            )
            rendered = _sorted_rendered_pages(temp_path)
            pages: list[OcrExtractedPage] = []
            effective_languages = languages.strip() or self._languages
            for page_number, image_path in rendered:
                stdout = await _run_subprocess(
                    [
                        self._tesseract_cmd,
                        str(image_path),
                        "stdout",
                        "-l",
                        effective_languages,
                        "--psm",
                        "6",
                    ],
                    deadline=deadline,
                    error_label=f"OCR on page {page_number}",
                )
                cleaned = clean_text(stdout.decode("utf-8", errors="replace"))
                if cleaned:
                    pages.append(OcrExtractedPage(page_number=page_number, text=cleaned))
            return tuple(pages)


def _sorted_rendered_pages(directory: Path) -> list[tuple[int, Path]]:
    matched: list[tuple[int, Path]] = []
    for path in directory.glob("page-*.png"):
        match = _PAGE_NUMBER_RE.search(path.name)
        if match is not None:
            matched.append((int(match.group(1)), path))
    matched.sort(key=lambda item: item[0])
    return matched


async def _run_subprocess(
    command: list[str],
    *,
    deadline: float,
    error_label: str,
) -> bytes:
    remaining = deadline - time.monotonic()
    if remaining <= 0:
        raise OcrProviderError(f"{error_label} timed out.")
    process = await asyncio.create_subprocess_exec(
        *command,
        stdout=asyncio.subprocess.PIPE,
        stderr=asyncio.subprocess.PIPE,
    )
    try:
        stdout, stderr = await asyncio.wait_for(process.communicate(), timeout=remaining)
    except TimeoutError as error:
        process.kill()
        await process.wait()
        raise OcrProviderError(f"{error_label} timed out.") from error
    if process.returncode != 0:
        snippet = stderr.decode("utf-8", errors="replace").strip()[:200]
        raise OcrProviderError(f"{error_label} failed ({process.returncode}): {snippet}")
    return stdout


def build_ocr_provider(settings: Settings) -> OcrProvider:
    if settings.ocr_provider == "tesseract":
        return TesseractOcrProvider(
            tesseract_cmd=settings.ocr_tesseract_cmd,
            pdftoppm_cmd=settings.ocr_pdftoppm_cmd,
            languages=settings.ocr_languages,
            dpi=settings.ocr_dpi,
            timeout_seconds=settings.ocr_timeout_seconds,
        )
    return DisabledOcrProvider(languages=settings.ocr_languages)
