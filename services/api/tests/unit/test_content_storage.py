from __future__ import annotations

from collections.abc import AsyncIterator
from pathlib import Path
from uuid import uuid4

import pytest

from app.core.errors import InvalidRequestError, PayloadTooLargeError
from app.providers.storage import LocalStorageProvider
from app.shared.pagination import decode_sort_cursor, encode_sort_cursor


async def _chunks(*values: bytes) -> AsyncIterator[bytes]:
    for value in values:
        yield value


async def test_local_storage_stages_promotes_ranges_and_deletes(tmp_path: Path) -> None:
    storage = LocalStorageProvider(tmp_path / "storage")
    staged = await storage.stage(_chunks(b"%PDF-", b"content"), max_bytes=1024)

    key = await storage.promote(staged)

    assert not staged.path.exists()
    assert await storage.exists(key)
    assert b"".join(
        [chunk async for chunk in storage.iter_range(key, start=1, end_inclusive=5)]
    ) == (b"PDF-c")
    await storage.delete(key)
    assert not await storage.exists(key)


async def test_local_storage_rejects_oversized_and_escaping_keys(tmp_path: Path) -> None:
    storage = LocalStorageProvider(tmp_path / "storage")

    with pytest.raises(PayloadTooLargeError):
        await storage.stage(_chunks(b"12345", b"67890"), max_bytes=8)
    with pytest.raises(ValueError, match="escapes"):
        await storage.exists("../outside")


def test_sorted_cursor_round_trips_and_rejects_uuid_only_cursor() -> None:
    identifier = uuid4()

    decoded = decode_sort_cursor(encode_sort_cursor(42, identifier))

    assert decoded is not None
    assert decoded.sort_order == 42
    assert decoded.id == identifier
    with pytest.raises(InvalidRequestError, match="cursor"):
        decode_sort_cursor("not-a-valid-cursor")
