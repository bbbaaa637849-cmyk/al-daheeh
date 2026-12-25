from __future__ import annotations

import asyncio
import hashlib
import os
from collections.abc import AsyncIterable, AsyncIterator
from dataclasses import dataclass
from pathlib import Path
from typing import Protocol
from uuid import uuid4

from app.core.errors import PayloadTooLargeError

UPLOAD_CHUNK_SIZE = 64 * 1024


@dataclass(frozen=True, slots=True)
class StagedObject:
    path: Path
    size_bytes: int
    sha256: str
    signature: bytes


class StorageProvider(Protocol):
    async def stage(self, chunks: AsyncIterable[bytes], *, max_bytes: int) -> StagedObject: ...

    async def promote(self, staged: StagedObject, *, namespace: str = "objects") -> str: ...

    async def discard(self, staged: StagedObject) -> None: ...

    async def delete(self, storage_key: str) -> None: ...

    async def exists(self, storage_key: str) -> bool: ...

    def iter_range(
        self, storage_key: str, *, start: int, end_inclusive: int
    ) -> AsyncIterator[bytes]: ...


class LocalStorageProvider:
    def __init__(self, root: Path) -> None:
        self._root = root.resolve()
        self._quarantine = self._root / "quarantine"
        self._objects = self._root / "objects"
        self._quarantine.mkdir(parents=True, exist_ok=True)
        self._objects.mkdir(parents=True, exist_ok=True)

    async def stage(self, chunks: AsyncIterable[bytes], *, max_bytes: int) -> StagedObject:
        path = self._quarantine / f"{uuid4().hex}.upload"
        digest = hashlib.sha256()
        total = 0
        signature = bytearray()
        try:
            with path.open("xb") as destination:
                async for chunk in chunks:
                    if not chunk:
                        continue
                    total += len(chunk)
                    if total > max_bytes:
                        raise PayloadTooLargeError(f"Uploads must not exceed {max_bytes} bytes.")
                    if len(signature) < 8:
                        signature.extend(chunk[: 8 - len(signature)])
                    digest.update(chunk)
                    await asyncio.to_thread(destination.write, chunk)
                await asyncio.to_thread(destination.flush)
                await asyncio.to_thread(os.fsync, destination.fileno())
        except BaseException:
            path.unlink(missing_ok=True)
            raise
        return StagedObject(
            path=path,
            size_bytes=total,
            sha256=digest.hexdigest(),
            signature=bytes(signature),
        )

    async def promote(self, staged: StagedObject, *, namespace: str = "objects") -> str:
        if namespace not in {"objects", "avatars", "media"}:
            raise ValueError("Unsupported storage namespace.")
        relative = Path(namespace) / staged.sha256[:2] / staged.sha256[2:4] / staged.sha256
        destination = self._resolve_key(relative.as_posix())
        destination.parent.mkdir(parents=True, exist_ok=True)
        if destination.exists():
            staged.path.unlink(missing_ok=True)
        else:
            await asyncio.to_thread(os.replace, staged.path, destination)
        return relative.as_posix()

    async def discard(self, staged: StagedObject) -> None:
        staged.path.unlink(missing_ok=True)

    async def delete(self, storage_key: str) -> None:
        self._resolve_key(storage_key).unlink(missing_ok=True)

    async def exists(self, storage_key: str) -> bool:
        return self._resolve_key(storage_key).is_file()

    async def iter_range(
        self, storage_key: str, *, start: int, end_inclusive: int
    ) -> AsyncIterator[bytes]:
        path = self._resolve_key(storage_key)
        remaining = end_inclusive - start + 1
        with path.open("rb") as source:
            source.seek(start)
            while remaining > 0:
                chunk = await asyncio.to_thread(source.read, min(UPLOAD_CHUNK_SIZE, remaining))
                if not chunk:
                    break
                remaining -= len(chunk)
                yield chunk

    def _resolve_key(self, storage_key: str) -> Path:
        candidate = (self._root / storage_key).resolve()
        if not candidate.is_relative_to(self._root):
            raise ValueError("Storage key escapes the configured root.")
        return candidate
