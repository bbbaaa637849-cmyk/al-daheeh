from __future__ import annotations

import asyncio
import ipaddress
import math
import time
from collections import deque
from collections.abc import Callable
from datetime import UTC, datetime, timedelta
from uuid import uuid4

from fastapi import Request
from sqlalchemy import delete, select, text
from sqlalchemy.ext.asyncio import AsyncSession, async_sessionmaker

from app.core.errors import TooManyRequestsError
from app.modules.auth.models import AuthRateLimitEvent

IPNetwork = ipaddress.IPv4Network | ipaddress.IPv6Network


def parse_trusted_networks(cidrs: list[str]) -> tuple[IPNetwork, ...]:
    return tuple(ipaddress.ip_network(raw.strip(), strict=False) for raw in cidrs)


def extract_client_ip(
    request: Request,
    trusted_networks: tuple[IPNetwork, ...] = (),
) -> str:
    peer_host = request.client.host if request.client is not None else "unknown"
    if not trusted_networks:
        return peer_host
    try:
        peer_ip = ipaddress.ip_address(peer_host)
    except ValueError:
        return peer_host
    if not any(peer_ip in network for network in trusted_networks):
        # Never trust X-Forwarded-For when the direct peer is not an explicit trusted proxy.
        return peer_host
    forwarded_for = request.headers.get("x-forwarded-for")
    if not forwarded_for:
        return peer_host
    candidates = [part.strip() for part in forwarded_for.split(",") if part.strip()]
    for candidate in reversed(candidates):
        try:
            ip = ipaddress.ip_address(candidate)
        except ValueError:
            continue
        if not any(ip in network for network in trusted_networks):
            return str(ip)
    return peer_host


def _route_bucket(route: str) -> str:
    return "login" if route.endswith("/login") else route


class AuthRateLimiter:
    """In-memory per-process guard for public authentication routes in local development."""

    def __init__(
        self,
        *,
        max_attempts: int,
        window_seconds: int = 60,
        clock: Callable[[], float] = time.monotonic,
        trusted_proxy_cidrs: list[str] | None = None,
    ) -> None:
        self._max_attempts = max_attempts
        self._window_seconds = window_seconds
        self._clock = clock
        self._trusted_networks = parse_trusted_networks(trusted_proxy_cidrs or [])
        self._events: dict[tuple[str, str], deque[float]] = {}
        self._lock = asyncio.Lock()

    @property
    def trusted_networks(self) -> tuple[IPNetwork, ...]:
        return self._trusted_networks

    async def check(self, *, client_host: str, route: str) -> None:
        now = self._clock()
        key = (client_host, _route_bucket(route))
        async with self._lock:
            if len(self._events) >= 4096:
                self._events = {
                    item_key: events
                    for item_key, events in self._events.items()
                    if events and events[-1] > now - self._window_seconds
                }
                if len(self._events) >= 4096 and key not in self._events:
                    raise TooManyRequestsError(retry_after_seconds=self._window_seconds)
            events = self._events.setdefault(key, deque())
            while events and events[0] <= now - self._window_seconds:
                events.popleft()
            if len(events) >= self._max_attempts:
                retry_after = max(1, math.ceil(events[0] + self._window_seconds - now))
                raise TooManyRequestsError(retry_after_seconds=retry_after)
            events.append(now)


class DatabaseAuthRateLimiter:
    """PostgreSQL-backed rate limiter safe across multiple API worker processes."""

    def __init__(
        self,
        *,
        max_attempts: int,
        window_seconds: int = 60,
        trusted_proxy_cidrs: list[str] | None = None,
    ) -> None:
        self._max_attempts = max_attempts
        self._window_seconds = window_seconds
        self._trusted_networks = parse_trusted_networks(trusted_proxy_cidrs or [])

    @property
    def trusted_networks(self) -> tuple[IPNetwork, ...]:
        return self._trusted_networks

    async def check_with_session(
        self,
        *,
        session_factory: async_sessionmaker[AsyncSession],
        client_host: str,
        route: str,
    ) -> None:
        now = datetime.now(UTC)
        cutoff = now - timedelta(seconds=self._window_seconds)
        bucket = _route_bucket(route)[:160]
        client_key = client_host[:128] or "unknown"
        lock_key = f"{client_key}:{bucket}"

        async with session_factory() as session:
            async with session.begin():
                await session.execute(
                    text("SELECT pg_advisory_xact_lock(hashtext(:lock_key))"),
                    {"lock_key": lock_key},
                )
                await session.execute(
                    delete(AuthRateLimitEvent).where(AuthRateLimitEvent.created_at <= cutoff)
                )
                rows = list(
                    (
                        await session.scalars(
                            select(AuthRateLimitEvent.created_at)
                            .where(
                                AuthRateLimitEvent.client_key == client_key,
                                AuthRateLimitEvent.route_bucket == bucket,
                                AuthRateLimitEvent.created_at > cutoff,
                            )
                            .order_by(AuthRateLimitEvent.created_at.asc())
                        )
                    ).all()
                )
                if len(rows) >= self._max_attempts:
                    oldest = rows[0]
                    elapsed = (now - oldest).total_seconds()
                    retry_after = max(1, math.ceil(self._window_seconds - elapsed))
                    raise TooManyRequestsError(retry_after_seconds=retry_after)
                session.add(
                    AuthRateLimitEvent(
                        id=uuid4(),
                        client_key=client_key,
                        route_bucket=bucket,
                        created_at=now,
                    )
                )
                await session.flush()


async def limit_auth_requests(request: Request) -> None:
    limiter = request.app.state.auth_rate_limiter
    client_host = extract_client_ip(request, limiter.trusted_networks)
    if isinstance(limiter, DatabaseAuthRateLimiter):
        await limiter.check_with_session(
            session_factory=request.app.state.database.session_factory,
            client_host=client_host,
            route=request.url.path,
        )
    else:
        await limiter.check(client_host=client_host, route=request.url.path)
