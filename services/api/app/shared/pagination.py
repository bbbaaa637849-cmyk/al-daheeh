from __future__ import annotations

import base64
import binascii
from dataclasses import dataclass
from datetime import UTC, datetime
from uuid import UUID

from app.core.errors import InvalidRequestError


@dataclass(frozen=True, slots=True)
class SortCursor:
    sort_order: int
    id: UUID


@dataclass(frozen=True, slots=True)
class DateTimeCursor:
    instant: datetime
    id: UUID


def encode_uuid_cursor(value: UUID) -> str:
    return base64.urlsafe_b64encode(value.bytes).decode("ascii").rstrip("=")


def decode_uuid_cursor(value: str | None) -> UUID | None:
    if value is None:
        return None
    try:
        padded = value + "=" * (-len(value) % 4)
        decoded = base64.b64decode(padded, altchars=b"-_", validate=True)
        if len(decoded) != 16:
            raise ValueError("Invalid UUID cursor length")
        return UUID(bytes=decoded)
    except (binascii.Error, ValueError) as error:
        raise InvalidRequestError(
            code="invalid_cursor", detail="The pagination cursor is invalid."
        ) from error


def encode_sort_cursor(sort_order: int, value: UUID) -> str:
    payload = sort_order.to_bytes(4, "big", signed=False) + value.bytes
    return base64.urlsafe_b64encode(payload).decode("ascii").rstrip("=")


def decode_sort_cursor(value: str | None) -> SortCursor | None:
    if value is None:
        return None
    try:
        padded = value + "=" * (-len(value) % 4)
        decoded = base64.b64decode(padded, altchars=b"-_", validate=True)
        if len(decoded) != 20:
            raise ValueError("Invalid sorted cursor length")
        return SortCursor(
            sort_order=int.from_bytes(decoded[:4], "big", signed=False),
            id=UUID(bytes=decoded[4:]),
        )
    except (binascii.Error, ValueError) as error:
        raise InvalidRequestError(
            code="invalid_cursor", detail="The pagination cursor is invalid."
        ) from error


def encode_datetime_cursor(instant: datetime, value: UUID) -> str:
    utc_instant = instant.astimezone(UTC)
    microseconds = int(utc_instant.timestamp() * 1_000_000)
    payload = microseconds.to_bytes(8, "big", signed=False) + value.bytes
    return base64.urlsafe_b64encode(payload).decode("ascii").rstrip("=")


def decode_datetime_cursor(value: str | None) -> DateTimeCursor | None:
    if value is None:
        return None
    try:
        padded = value + "=" * (-len(value) % 4)
        decoded = base64.b64decode(padded, altchars=b"-_", validate=True)
        if len(decoded) != 24:
            raise ValueError("Invalid date-time cursor length")
        microseconds = int.from_bytes(decoded[:8], "big", signed=False)
        instant = datetime.fromtimestamp(microseconds / 1_000_000, UTC)
        return DateTimeCursor(instant=instant, id=UUID(bytes=decoded[8:]))
    except (binascii.Error, OverflowError, OSError, ValueError) as error:
        raise InvalidRequestError(
            code="invalid_cursor", detail="The pagination cursor is invalid."
        ) from error
