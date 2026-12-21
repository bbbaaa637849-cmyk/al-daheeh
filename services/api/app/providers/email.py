from __future__ import annotations

import asyncio
import smtplib
import ssl
from email.message import EmailMessage
from typing import Protocol

from app.core.config import Settings


class EmailSender(Protocol):
    @property
    def available(self) -> bool: ...

    async def send_password_reset(
        self, *, recipient: str, code: str, locale: str, expires_in_minutes: int
    ) -> None: ...


class DisabledEmailSender:
    @property
    def available(self) -> bool:
        return False

    async def send_password_reset(
        self, *, recipient: str, code: str, locale: str, expires_in_minutes: int
    ) -> None:
        raise RuntimeError("SMTP email delivery is not configured")


class SMTPEmailSender:
    def __init__(self, settings: Settings) -> None:
        if settings.smtp_host is None or settings.smtp_from_email is None:
            raise ValueError("SMTP configuration is incomplete")
        self._host = settings.smtp_host
        self._port = settings.smtp_port
        self._security = settings.smtp_security
        self._username = settings.smtp_username
        self._password = (
            settings.smtp_password.get_secret_value() if settings.smtp_password else None
        )
        self._from_email = str(settings.smtp_from_email)
        self._timeout = settings.smtp_timeout_seconds

    @property
    def available(self) -> bool:
        return True

    async def send_password_reset(
        self, *, recipient: str, code: str, locale: str, expires_in_minutes: int
    ) -> None:
        message = EmailMessage()
        message["From"] = self._from_email
        message["To"] = recipient
        if locale == "ar":
            message["Subject"] = "رمز إعادة تعيين كلمة المرور — التعلّم للطلاب"
            message.set_content(
                f"رمز إعادة تعيين كلمة المرور: {code}\n\n"
                f"تنتهي صلاحية الرمز بعد {expires_in_minutes} دقيقة. "
                "أدخل الرمز في التطبيق مع كلمة المرور الجديدة.\n"
                "إذا لم تطلب هذا التغيير، تجاهل هذه الرسالة.\n"
            )
        else:
            message["Subject"] = "Student Learning password reset code"
            message.set_content(
                f"Your password reset code is: {code}\n\n"
                f"It expires in {expires_in_minutes} minutes. "
                "Enter it in the app with your new password.\n"
                "If you did not request this, ignore this message.\n"
            )
        await asyncio.to_thread(self._send_message, message, recipient)

    def _send_message(self, message: EmailMessage, recipient: str) -> None:
        context = ssl.create_default_context()
        if self._security == "ssl":
            with smtplib.SMTP_SSL(
                self._host, self._port, timeout=self._timeout, context=context
            ) as connection:
                self._authenticate_and_send(connection, message, recipient)
            return
        with smtplib.SMTP(self._host, self._port, timeout=self._timeout) as connection:
            if self._security == "starttls":
                connection.ehlo()
                connection.starttls(context=context)
                connection.ehlo()
            self._authenticate_and_send(connection, message, recipient)

    def _authenticate_and_send(
        self, connection: smtplib.SMTP, message: EmailMessage, recipient: str
    ) -> None:
        if self._username is not None and self._password is not None:
            connection.login(self._username, self._password)
        connection.send_message(message, from_addr=self._from_email, to_addrs=[recipient])


def build_email_sender(settings: Settings) -> EmailSender:
    if settings.mail_provider == "smtp":
        return SMTPEmailSender(settings)
    return DisabledEmailSender()
