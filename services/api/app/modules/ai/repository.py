from __future__ import annotations

from datetime import UTC, datetime
from uuid import UUID, uuid4

from sqlalchemy import and_, delete, func, select, tuple_
from sqlalchemy.ext.asyncio import AsyncSession

from app.modules.ai.context import CitationDraft
from app.modules.ai.models import AIConversation, AIMessageCitation, AIMessageRecord
from app.providers.ai import AIProviderResponse
from app.shared.pagination import DateTimeCursor


class AIRepository:
    def __init__(self, session: AsyncSession) -> None:
        self._session = session

    async def create_conversation(
        self,
        *,
        user_id: UUID,
        title: str,
        purpose: str,
        system_instruction: str,
    ) -> AIConversation:
        conversation = AIConversation(
            id=uuid4(),
            user_id=user_id,
            title=title,
            purpose=purpose,
            system_instruction=system_instruction,
        )
        self._session.add(conversation)
        await self._session.flush()
        return conversation

    async def list_conversations(
        self,
        *,
        user_id: UUID,
        cursor: DateTimeCursor | None,
        limit: int,
    ) -> list[AIConversation]:
        statement = (
            select(AIConversation)
            .where(AIConversation.user_id == user_id)
            .order_by(AIConversation.updated_at.desc(), AIConversation.id.desc())
            .limit(limit)
        )
        if cursor is not None:
            statement = statement.where(
                tuple_(AIConversation.updated_at, AIConversation.id) < (cursor.instant, cursor.id)
            )
        return list((await self._session.scalars(statement)).all())

    async def get_conversation(
        self,
        *,
        user_id: UUID,
        conversation_id: UUID,
        for_update: bool = False,
    ) -> AIConversation | None:
        statement = select(AIConversation).where(
            AIConversation.id == conversation_id,
            AIConversation.user_id == user_id,
        )
        if for_update:
            statement = statement.with_for_update()
        return (await self._session.scalars(statement)).one_or_none()

    async def list_messages(self, conversation_id: UUID) -> list[AIMessageRecord]:
        return list(
            (
                await self._session.scalars(
                    select(AIMessageRecord)
                    .where(AIMessageRecord.conversation_id == conversation_id)
                    .order_by(AIMessageRecord.sequence)
                )
            ).all()
        )

    async def citations_for_messages(
        self, message_ids: list[UUID]
    ) -> dict[UUID, list[AIMessageCitation]]:
        if not message_ids:
            return {}
        rows = list(
            (
                await self._session.scalars(
                    select(AIMessageCitation)
                    .where(AIMessageCitation.message_id.in_(message_ids))
                    .order_by(AIMessageCitation.message_id, AIMessageCitation.source_order)
                )
            ).all()
        )
        grouped: dict[UUID, list[AIMessageCitation]] = {}
        for row in rows:
            grouped.setdefault(row.message_id, []).append(row)
        return grouped

    async def message_summaries(
        self, conversation_ids: list[UUID]
    ) -> dict[UUID, tuple[int, str | None]]:
        if not conversation_ids:
            return {}
        counts = (
            select(
                AIMessageRecord.conversation_id.label("conversation_id"),
                func.count().label("message_count"),
                func.max(AIMessageRecord.sequence).label("last_sequence"),
            )
            .where(AIMessageRecord.conversation_id.in_(conversation_ids))
            .group_by(AIMessageRecord.conversation_id)
            .subquery()
        )
        summaries = (
            await self._session.execute(
                select(
                    counts.c.conversation_id,
                    counts.c.message_count,
                    func.left(AIMessageRecord.content, 160),
                ).join(
                    AIMessageRecord,
                    and_(
                        AIMessageRecord.conversation_id == counts.c.conversation_id,
                        AIMessageRecord.sequence == counts.c.last_sequence,
                    ),
                )
            )
        ).all()
        output: dict[UUID, tuple[int, str | None]] = {
            conversation_id: (0, None) for conversation_id in conversation_ids
        }
        for conversation_id, count, preview in summaries:
            output[conversation_id] = (count, preview)
        return output

    async def append_exchange(
        self,
        *,
        user_id: UUID,
        conversation_id: UUID,
        user_content: str,
        response: AIProviderResponse,
        citations: tuple[CitationDraft, ...] = (),
    ) -> tuple[AIMessageRecord, AIMessageRecord, list[AIMessageCitation]] | None:
        conversation = await self.get_conversation(
            user_id=user_id,
            conversation_id=conversation_id,
            for_update=True,
        )
        if conversation is None:
            return None
        last_sequence = await self._session.scalar(
            select(func.max(AIMessageRecord.sequence)).where(
                AIMessageRecord.conversation_id == conversation_id
            )
        )
        next_sequence = (last_sequence or 0) + 1
        created_at = datetime.now(UTC)
        user_message = AIMessageRecord(
            id=uuid4(),
            conversation_id=conversation_id,
            sequence=next_sequence,
            role="user",
            content=user_content,
            created_at=created_at,
        )
        assistant_message = AIMessageRecord(
            id=uuid4(),
            conversation_id=conversation_id,
            sequence=next_sequence + 1,
            role="assistant",
            content=response.content,
            provider_name=response.provider_name,
            model_name=response.model_name,
            input_tokens=response.input_tokens,
            output_tokens=response.output_tokens,
            created_at=created_at,
        )
        self._session.add_all([user_message, assistant_message])
        await self._session.flush()
        citation_rows = [
            AIMessageCitation(
                id=uuid4(),
                message_id=assistant_message.id,
                chunk_id=citation.chunk_id,
                content_id=citation.content_id,
                content_file_id=citation.content_file_id,
                source_order=citation.source_order,
                source_title=citation.source_title,
                locale=citation.locale,
                page_start=citation.page_start,
                page_end=citation.page_end,
                excerpt=citation.excerpt,
                created_at=created_at,
            )
            for citation in citations
        ]
        self._session.add_all(citation_rows)
        conversation.updated_at = created_at
        await self._session.flush()
        return user_message, assistant_message, citation_rows

    async def clear_messages(self, *, user_id: UUID, conversation_id: UUID) -> bool:
        conversation = await self.get_conversation(
            user_id=user_id,
            conversation_id=conversation_id,
            for_update=True,
        )
        if conversation is None:
            return False
        await self._session.execute(
            delete(AIMessageRecord).where(AIMessageRecord.conversation_id == conversation_id)
        )
        conversation.updated_at = datetime.now(UTC)
        await self._session.flush()
        return True
