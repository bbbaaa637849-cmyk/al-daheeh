from __future__ import annotations

import argparse
import asyncio

from sqlalchemy import select

from app.core.config import Settings
from app.db.database import Database
from app.modules.users.models import ADMIN_ROLE_ID, User, UserRole


async def grant_admin(email: str) -> bool:
    settings = Settings()
    if settings.app_env == "production":
        raise RuntimeError("The development admin grant command is disabled in production.")
    database = Database.from_settings(settings)
    try:
        async with database.session_factory() as session:
            user_id = await session.scalar(select(User.id).where(User.email == email))
            if user_id is None:
                raise LookupError(
                    "No local user has that email. Register the account in the mobile app first."
                )
            existing = await session.get(
                UserRole,
                {"user_id": user_id, "role_id": ADMIN_ROLE_ID},
            )
            if existing is not None:
                return False
            session.add(UserRole(user_id=user_id, role_id=ADMIN_ROLE_ID))
            await session.commit()
            return True
    finally:
        await database.dispose()


def main() -> None:
    parser = argparse.ArgumentParser(
        description="Grant the admin role to an existing local development user."
    )
    parser.add_argument("email", help="The registered user's email address.")
    arguments = parser.parse_args()
    normalized_email = arguments.email.strip().lower()
    if not normalized_email or "@" not in normalized_email:
        parser.error("email must be a valid registered email address")
    try:
        changed = asyncio.run(grant_admin(normalized_email))
    except LookupError as error:
        parser.error(str(error))
    print("Admin role granted." if changed else "The user already has the admin role.")


if __name__ == "__main__":
    main()
