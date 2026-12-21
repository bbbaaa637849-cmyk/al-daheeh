from __future__ import annotations

import httpx
from fastapi import FastAPI
from sqlalchemy import text


async def test_identity_migration_and_seeded_roles(
    client: httpx.AsyncClient,
    test_app: FastAPI,
) -> None:
    del client
    async with test_app.state.database.engine.connect() as connection:
        revision = await connection.scalar(text("SELECT version_num FROM alembic_version"))
        roles = (
            (await connection.execute(text("SELECT name FROM roles ORDER BY name"))).scalars().all()
        )
        content_tables = (
            (
                await connection.execute(
                    text(
                        "SELECT table_name FROM information_schema.tables "
                        "WHERE table_schema = 'public' "
                        "AND table_name IN ('subjects', 'content_items', 'stored_files', "
                        "'favorites', 'recent_content_views', 'reading_progress', "
                        "'page_bookmarks', 'ai_conversations', 'ai_messages') "
                        "OR (table_schema = 'public' AND table_name IN "
                        "('embedding_models', 'document_ingestions', 'document_chunks', "
                        "'chunk_embeddings', 'background_jobs', 'ai_message_citations', "
                        "'questions', 'question_revisions', 'question_revision_translations', "
                        "'question_options', 'question_option_translations', "
                        "'practice_question_attempts', 'quizzes', 'quiz_revisions', "
                        "'quiz_revision_translations', 'quiz_revision_questions', "
                        "'quiz_attempts', 'quiz_attempt_questions', "
                        "'quiz_attempt_answers', 'password_reset_codes', "
                        "'study_tasks', 'study_sessions', 'personal_notes', "
                        "'lesson_completions', 'admin_audit_events', "
                        "'saved_questions', 'notification_groups', "
                        "'notification_group_members', 'notification_campaigns', "
                        "'user_notifications', 'reading_sync_mutations', "
                        "'stored_file_ocr_pages', 'ocr_jobs', "
                        "'auth_rate_limit_events', 'privacy_deletion_audits')) "
                        "ORDER BY table_name"
                    )
                )
            )
            .scalars()
            .all()
        )

        vector_extension = await connection.scalar(
            text("SELECT extversion FROM pg_extension WHERE extname = 'vector'")
        )
        audit_action_constraint = await connection.scalar(
            text(
                "SELECT conname FROM pg_constraint "
                "WHERE conrelid = 'admin_audit_events'::regclass "
                "AND conname = 'ck_admin_audit_events_action_allowed'"
            )
        )
        avatar_columns = set(
            (
                await connection.execute(
                    text(
                        "SELECT column_name FROM information_schema.columns "
                        "WHERE table_schema = 'public' AND table_name = 'users' "
                        "AND column_name LIKE 'avatar_%'"
                    )
                )
            )
            .scalars()
            .all()
        )
        quiz_start_column = await connection.scalar(
            text(
                "SELECT column_name FROM information_schema.columns "
                "WHERE table_schema = 'public' AND table_name = 'quiz_revisions' "
                "AND column_name = 'starts_at'"
            )
        )
        question_columns = set(
            (
                await connection.execute(
                    text(
                        "SELECT column_name FROM information_schema.columns "
                        "WHERE table_schema = 'public' AND table_name = 'question_revisions' "
                        "AND column_name IN ('unit', 'partial_credit_keywords')"
                    )
                )
            )
            .scalars()
            .all()
        )

        assert revision == "20261202_22"
    assert quiz_start_column == "starts_at"
    assert question_columns == {"unit", "partial_credit_keywords"}
    assert roles == ["admin", "student"]
    assert content_tables == [
        "admin_audit_events",
        "ai_conversations",
        "ai_message_citations",
        "ai_messages",
        "auth_rate_limit_events",
        "background_jobs",
        "chunk_embeddings",
        "content_items",
        "document_chunks",
        "document_ingestions",
        "embedding_models",
        "favorites",
        "lesson_completions",
        "notification_campaigns",
        "notification_group_members",
        "notification_groups",
        "ocr_jobs",
        "page_bookmarks",
        "password_reset_codes",
        "personal_notes",
        "practice_question_attempts",
        "privacy_deletion_audits",
        "question_option_translations",
        "question_options",
        "question_revision_translations",
        "question_revisions",
        "questions",
        "quiz_attempt_answers",
        "quiz_attempt_questions",
        "quiz_attempts",
        "quiz_revision_questions",
        "quiz_revision_translations",
        "quiz_revisions",
        "quizzes",
        "reading_progress",
        "reading_sync_mutations",
        "recent_content_views",
        "saved_questions",
        "stored_file_ocr_pages",
        "stored_files",
        "study_sessions",
        "study_tasks",
        "subjects",
        "user_notifications",
    ]
    assert vector_extension is not None
    assert audit_action_constraint == "ck_admin_audit_events_action_allowed"
    assert avatar_columns == {
        "avatar_mime_type",
        "avatar_sha256",
        "avatar_size_bytes",
        "avatar_storage_key",
        "avatar_updated_at",
    }
