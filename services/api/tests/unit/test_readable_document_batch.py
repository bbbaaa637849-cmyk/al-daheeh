from __future__ import annotations

from types import SimpleNamespace
from uuid import UUID, uuid4

from app.core.config import Settings
from app.modules.files.service import FileService


class _Files:
    def __init__(self, rows: list[tuple[SimpleNamespace, SimpleNamespace]]) -> None:
        self.rows = rows

    async def associations_with_files(
        self, association_ids: list[UUID]
    ) -> list[tuple[SimpleNamespace, SimpleNamespace]]:
        return [row for row in self.rows if row[0].id in association_ids]


class _Catalog:
    def __init__(self, published_ids: set[UUID]) -> None:
        self.published_ids = published_ids
        self.calls = 0

    async def published_content_ids(self, content_ids: list[UUID]) -> set[UUID]:
        self.calls += 1
        return self.published_ids.intersection(content_ids)


class _Storage:
    def __init__(self, existing_keys: set[str]) -> None:
        self.existing_keys = existing_keys
        self.checked: list[str] = []

    async def exists(self, storage_key: str) -> bool:
        self.checked.append(storage_key)
        return storage_key in self.existing_keys


async def test_batch_readability_keeps_publication_and_storage_checks() -> None:
    published_id, draft_id = uuid4(), uuid4()
    public_file_id, draft_file_id, missing_file_id = uuid4(), uuid4(), uuid4()
    rows = [
        (
            SimpleNamespace(id=uuid4(), content_id=content_id),
            SimpleNamespace(id=file_id, storage_key=key, page_count=2),
        )
        for content_id, file_id, key in (
            (published_id, public_file_id, "present-public"),
            (draft_id, draft_file_id, "present-draft"),
            (published_id, missing_file_id, "missing"),
        )
    ]
    catalog = _Catalog({published_id})
    storage = _Storage({"present-public", "present-draft"})
    service = FileService(
        files=_Files(rows),  # type: ignore[arg-type]
        catalog=catalog,  # type: ignore[arg-type]
        storage=storage,  # type: ignore[arg-type]
        session=None,  # type: ignore[arg-type]
        settings=Settings.model_construct(max_pdf_upload_bytes=1, max_pdf_pages=1),
    )
    association_ids = [association.id for association, _stored in rows]

    student = await service.readable_documents(association_ids=association_ids, roles=("student",))
    assert set(student) == {rows[0][0].id}
    assert catalog.calls == 1
    assert "present-draft" not in storage.checked

    storage.checked.clear()
    admin = await service.readable_documents(association_ids=association_ids, roles=("admin",))
    assert set(admin) == {rows[0][0].id, rows[1][0].id}
    assert catalog.calls == 1
    assert set(storage.checked) == {"present-public", "present-draft", "missing"}
