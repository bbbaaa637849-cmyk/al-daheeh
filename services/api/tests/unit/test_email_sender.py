from __future__ import annotations

from email.message import EmailMessage
from typing import Self

import pytest

from app.core.config import Settings
from app.providers.email import SMTPEmailSender


class RecordingSMTP:
    def __init__(self) -> None:
        self.started_tls = False
        self.login_pair: tuple[str, str] | None = None
        self.sent: tuple[EmailMessage, str, list[str]] | None = None

    def __enter__(self) -> Self:
        return self

    def __exit__(self, *_arguments: object) -> None:
        return None

    def ehlo(self) -> None:
        return None

    def starttls(self, *, context: object) -> None:
        del context
        self.started_tls = True

    def login(self, username: str, password: str) -> None:
        self.login_pair = (username, password)

    def send_message(self, message: EmailMessage, *, from_addr: str, to_addrs: list[str]) -> None:
        self.sent = (message, from_addr, to_addrs)


async def test_smtp_reset_message_uses_tls_and_the_intended_recipient(
    configured_settings: Settings, monkeypatch: pytest.MonkeyPatch
) -> None:
    relay = RecordingSMTP()
    monkeypatch.setattr("app.providers.email.smtplib.SMTP", lambda *_args, **_kwargs: relay)
    settings = configured_settings.model_copy(
        update={
            "smtp_host": "smtp.example.com",
            "smtp_port": 587,
            "smtp_security": "starttls",
            "smtp_from_email": "no-reply@example.com",
            "smtp_username": None,
            "smtp_password": None,
        }
    )
    sender = SMTPEmailSender(settings)

    await sender.send_password_reset(
        recipient="student@example.com",
        code="1234567890",
        locale="ar",
        expires_in_minutes=15,
    )

    assert relay.started_tls
    assert relay.login_pair is None
    assert relay.sent is not None
    message, from_address, recipients = relay.sent
    assert from_address == "no-reply@example.com"
    assert recipients == ["student@example.com"]
    assert "1234567890" in message.get_content()
    assert "15" in message.get_content()
    assert "student@example.com" not in message.get_content()


def test_plaintext_smtp_rejected_for_non_loopback() -> None:
    with pytest.raises(ValueError, match="Unencrypted SMTP"):
        Settings(
            database_url="postgresql+asyncpg://student:password@localhost/test",
            mail_provider="smtp",
            smtp_host="smtp.example.com",
            smtp_from_email="no-reply@example.com",
            smtp_security="none",
        )
