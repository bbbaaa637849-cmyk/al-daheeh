import pytest

from app.core.errors import TooManyRequestsError
from app.core.rate_limit import AuthRateLimiter
from app.core.security import PasswordManager, hash_refresh_token


def test_password_manager_uses_argon2id_and_verifies_without_storing_plaintext() -> None:
    manager = PasswordManager()
    password = "correct horse battery staple"

    encoded = manager.hash(password)

    assert encoded.startswith("$argon2id$")
    assert password not in encoded
    assert manager.verify(encoded, password)
    assert not manager.verify(encoded, "wrong password")


def test_refresh_token_hash_is_deterministic_and_not_reversible_storage() -> None:
    token_hash = hash_refresh_token("a-high-entropy-token")

    assert len(token_hash) == 64
    assert token_hash == hash_refresh_token("a-high-entropy-token")
    assert "a-high-entropy-token" not in token_hash


async def test_auth_rate_limit_is_per_client_and_expires() -> None:
    now = 0.0
    limiter = AuthRateLimiter(max_attempts=2, window_seconds=60, clock=lambda: now)
    await limiter.check(client_host="127.0.0.1", route="/api/v1/auth/login")
    await limiter.check(client_host="127.0.0.1", route="/api/v1/admin/auth/login")
    with pytest.raises(TooManyRequestsError) as error:
        await limiter.check(client_host="127.0.0.1", route="/api/v1/auth/login")
    assert error.value.headers["Retry-After"] == "60"

    await limiter.check(client_host="127.0.0.2", route="/api/v1/auth/login")
    now = 60.0
    await limiter.check(client_host="127.0.0.1", route="/api/v1/auth/login")
