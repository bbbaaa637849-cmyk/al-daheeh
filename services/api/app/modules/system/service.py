from __future__ import annotations

from sqlalchemy.exc import SQLAlchemyError

from app.core.config import Settings
from app.core.errors import ServiceUnavailableError
from app.db.database import Database
from app.modules.system.schemas import HealthResponse, ReadinessResponse


class SystemService:
    def __init__(self, *, database: Database, settings: Settings) -> None:
        self._database = database
        self._settings = settings

    def liveness(self) -> HealthResponse:
        return HealthResponse(
            status="ok",
            service=self._settings.app_name,
            version=self._settings.app_version,
        )

    async def readiness(self) -> ReadinessResponse:
        try:
            await self._database.check_connection()
        except (OSError, SQLAlchemyError) as error:
            raise ServiceUnavailableError("The database is not available.") from error
        return ReadinessResponse(
            status="ok",
            service=self._settings.app_name,
            version=self._settings.app_version,
            database="connected",
        )
