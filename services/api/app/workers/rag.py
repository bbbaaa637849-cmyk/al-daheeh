from __future__ import annotations

import argparse
import asyncio
import logging
import os
import socket
from uuid import uuid4

from app.core.config import get_settings
from app.core.logging import configure_logging
from app.db.database import Database
from app.modules.ai.chunking import DeterministicTextChunker
from app.modules.ai.context import BoundedContextBuilder
from app.modules.ai.rag_repository import PostgresVectorRepository, RAGRepository
from app.modules.ai.rag_service import RAGService
from app.modules.catalog.repository import CatalogRepository
from app.modules.files.ocr_service import FileOcrService
from app.modules.files.repository import FileRepository
from app.providers.document import LocalDocumentExtractor
from app.providers.embedding import build_embedding_provider
from app.providers.ocr import build_ocr_provider
from app.providers.storage import LocalStorageProvider

logger = logging.getLogger(__name__)


async def run_worker(*, once: bool) -> None:
    settings = get_settings()
    configure_logging(settings.log_level)
    database = Database.from_settings(settings)
    embedding = build_embedding_provider(settings)
    ocr_provider = build_ocr_provider(settings)
    storage = LocalStorageProvider(settings.resolved_storage_root)
    extractor = LocalDocumentExtractor()
    chunker = DeterministicTextChunker(
        size_characters=settings.rag_chunk_size_characters,
        overlap_characters=settings.rag_chunk_overlap_characters,
    )
    context_builder = BoundedContextBuilder(max_characters=settings.rag_max_context_characters)
    worker_id = f"{socket.gethostname()}:{os.getpid()}:{uuid4().hex[:8]}"
    logger.info("RAG/OCR worker started", extra={"worker_id": worker_id})
    try:
        while True:
            async with database.session_factory() as session:
                ocr_service = FileOcrService(
                    files=FileRepository(session),
                    catalog=CatalogRepository(session),
                    storage=storage,
                    ocr_provider=ocr_provider,
                    session=session,
                    settings=settings,
                )
                processed = await ocr_service.run_next_job(worker_id=worker_id)
                if not processed:
                    service = RAGService(
                        repository=RAGRepository(session),
                        vector_repository=PostgresVectorRepository(session),
                        embedding_provider=embedding,
                        storage=storage,
                        extractor=extractor,
                        chunker=chunker,
                        context_builder=context_builder,
                        session=session,
                        settings=settings,
                    )
                    processed = await service.run_next_job(worker_id=worker_id)
            if once:
                return
            if not processed:
                await asyncio.sleep(settings.rag_worker_poll_seconds)
    finally:
        await embedding.close()
        await database.dispose()


def main() -> None:
    parser = argparse.ArgumentParser(description="Process queued educational RAG jobs.")
    parser.add_argument(
        "--once",
        action="store_true",
        help="Process at most one available job and exit.",
    )
    arguments = parser.parse_args()
    asyncio.run(run_worker(once=arguments.once))


if __name__ == "__main__":
    main()
