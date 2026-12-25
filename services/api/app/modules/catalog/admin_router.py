from typing import Annotated
from uuid import UUID

from fastapi import APIRouter, Depends, Query, Response, status

from app.api.dependencies import get_catalog_service, require_admin
from app.modules.auth.entities import Principal
from app.modules.catalog.schemas import (
    AcademicStream,
    AcademicTerm,
    CategoryAdmin,
    CategoryAdminPage,
    CategoryCreate,
    CategoryUpdate,
    ChapterAdmin,
    ChapterAdminPage,
    ChapterCreate,
    ChapterUpdate,
    ContentAdmin,
    ContentAdminPage,
    ContentCreate,
    ContentKind,
    ContentUpdate,
    EducationStage,
    EducationTrack,
    GradeLevelAdmin,
    GradeLevelAdminPage,
    GradeLevelCreate,
    GradeLevelUpdate,
    PublicationStatus,
    ResourceType,
    SubjectAdmin,
    SubjectAdminPage,
    SubjectCreate,
    SubjectUpdate,
)
from app.modules.catalog.service import CatalogService

router = APIRouter(prefix="/admin", tags=["admin educational content"])
AdminPrincipal = Annotated[Principal, Depends(require_admin)]
CatalogDependency = Annotated[CatalogService, Depends(get_catalog_service)]


@router.get("/grade-levels", response_model=GradeLevelAdminPage)
async def list_grade_levels(
    _principal: AdminPrincipal,
    service: CatalogDependency,
    cursor: Annotated[str | None, Query(max_length=100)] = None,
    limit: Annotated[int, Query(ge=1, le=100)] = 50,
    stage: EducationStage | None = None,
    q: Annotated[str | None, Query(min_length=1, max_length=120)] = None,
    publication_status: PublicationStatus | None = None,
) -> GradeLevelAdminPage:
    return await service.admin_list_grade_levels(
        cursor=cursor, limit=limit, stage=stage, query=q, status=publication_status
    )


@router.post(
    "/grade-levels", response_model=GradeLevelAdmin, status_code=status.HTTP_201_CREATED
)
async def create_grade_level(
    request: GradeLevelCreate, _principal: AdminPrincipal, service: CatalogDependency
) -> GradeLevelAdmin:
    return await service.create_grade_level(request)


@router.patch("/grade-levels/{grade_level_id}", response_model=GradeLevelAdmin)
async def update_grade_level(
    grade_level_id: UUID,
    request: GradeLevelUpdate,
    _principal: AdminPrincipal,
    service: CatalogDependency,
) -> GradeLevelAdmin:
    return await service.update_grade_level(grade_level_id, request)


@router.delete("/grade-levels/{grade_level_id}", status_code=status.HTTP_204_NO_CONTENT)
async def delete_grade_level(
    grade_level_id: UUID, _principal: AdminPrincipal, service: CatalogDependency
) -> Response:
    await service.delete_grade_level(grade_level_id)
    return Response(status_code=status.HTTP_204_NO_CONTENT)


@router.get("/subjects", response_model=SubjectAdminPage)
async def list_subjects(
    _principal: AdminPrincipal,
    service: CatalogDependency,
    cursor: Annotated[str | None, Query(max_length=100)] = None,
    limit: Annotated[int, Query(ge=1, le=100)] = 50,
    q: Annotated[str | None, Query(min_length=1, max_length=160)] = None,
    publication_status: PublicationStatus | None = None,
    stage: EducationStage | None = None,
    grade_level_id: UUID | None = None,
    education_track: EducationTrack | None = None,
    stream: AcademicStream | None = None,
    term: AcademicTerm | None = None,
    academic_year: Annotated[str | None, Query(max_length=16)] = None,
) -> SubjectAdminPage:
    return await service.admin_list_subjects(
        cursor=cursor,
        limit=limit,
        query=q,
        status=publication_status,
        stage=stage,
        grade_level_id=grade_level_id,
        education_track=education_track,
        stream=stream,
        term=term,
        academic_year=academic_year,
    )


@router.post("/subjects", response_model=SubjectAdmin, status_code=status.HTTP_201_CREATED)
async def create_subject(
    request: SubjectCreate, _principal: AdminPrincipal, service: CatalogDependency
) -> SubjectAdmin:
    return await service.create_subject(request)


@router.patch("/subjects/{subject_id}", response_model=SubjectAdmin)
async def update_subject(
    subject_id: UUID,
    request: SubjectUpdate,
    _principal: AdminPrincipal,
    service: CatalogDependency,
) -> SubjectAdmin:
    return await service.update_subject(subject_id, request)


@router.delete("/subjects/{subject_id}", status_code=status.HTTP_204_NO_CONTENT)
async def delete_subject(
    subject_id: UUID, _principal: AdminPrincipal, service: CatalogDependency
) -> Response:
    await service.delete_subject(subject_id)
    return Response(status_code=status.HTTP_204_NO_CONTENT)


@router.get("/categories", response_model=CategoryAdminPage)
async def list_categories(
    _principal: AdminPrincipal,
    service: CatalogDependency,
    cursor: Annotated[str | None, Query(max_length=100)] = None,
    limit: Annotated[int, Query(ge=1, le=100)] = 50,
    q: Annotated[str | None, Query(min_length=1, max_length=160)] = None,
    publication_status: PublicationStatus | None = None,
) -> CategoryAdminPage:
    return await service.admin_list_categories(
        cursor=cursor, limit=limit, query=q, status=publication_status
    )


@router.post("/categories", response_model=CategoryAdmin, status_code=status.HTTP_201_CREATED)
async def create_category(
    request: CategoryCreate, _principal: AdminPrincipal, service: CatalogDependency
) -> CategoryAdmin:
    return await service.create_category(request)


@router.patch("/categories/{category_id}", response_model=CategoryAdmin)
async def update_category(
    category_id: UUID,
    request: CategoryUpdate,
    _principal: AdminPrincipal,
    service: CatalogDependency,
) -> CategoryAdmin:
    return await service.update_category(category_id, request)


@router.delete("/categories/{category_id}", status_code=status.HTTP_204_NO_CONTENT)
async def delete_category(
    category_id: UUID, _principal: AdminPrincipal, service: CatalogDependency
) -> Response:
    await service.delete_category(category_id)
    return Response(status_code=status.HTTP_204_NO_CONTENT)


@router.get("/chapters", response_model=ChapterAdminPage)
async def list_chapters(
    _principal: AdminPrincipal,
    service: CatalogDependency,
    subject_id: UUID | None = None,
    term: AcademicTerm | None = None,
    cursor: Annotated[str | None, Query(max_length=100)] = None,
    limit: Annotated[int, Query(ge=1, le=100)] = 50,
    q: Annotated[str | None, Query(min_length=1, max_length=160)] = None,
    publication_status: PublicationStatus | None = None,
) -> ChapterAdminPage:
    return await service.admin_list_chapters(
        subject_id=subject_id,
        cursor=cursor,
        limit=limit,
        query=q,
        status=publication_status,
        term=term,
    )


@router.post("/chapters", response_model=ChapterAdmin, status_code=status.HTTP_201_CREATED)
async def create_chapter(
    request: ChapterCreate, _principal: AdminPrincipal, service: CatalogDependency
) -> ChapterAdmin:
    return await service.create_chapter(request)


@router.patch("/chapters/{chapter_id}", response_model=ChapterAdmin)
async def update_chapter(
    chapter_id: UUID,
    request: ChapterUpdate,
    _principal: AdminPrincipal,
    service: CatalogDependency,
) -> ChapterAdmin:
    return await service.update_chapter(chapter_id, request)


@router.delete("/chapters/{chapter_id}", status_code=status.HTTP_204_NO_CONTENT)
async def delete_chapter(
    chapter_id: UUID, _principal: AdminPrincipal, service: CatalogDependency
) -> Response:
    await service.delete_chapter(chapter_id)
    return Response(status_code=status.HTTP_204_NO_CONTENT)


@router.get("/content", response_model=ContentAdminPage)
async def list_content(
    _principal: AdminPrincipal,
    service: CatalogDependency,
    kind: ContentKind | None = None,
    resource_type: ResourceType | None = None,
    subject_id: UUID | None = None,
    chapter_id: UUID | None = None,
    category_id: UUID | None = None,
    stage: EducationStage | None = None,
    grade_level_id: UUID | None = None,
    education_track: EducationTrack | None = None,
    stream: AcademicStream | None = None,
    term: AcademicTerm | None = None,
    academic_year: Annotated[str | None, Query(max_length=16)] = None,
    rag_indexed: bool | None = None,
    q: Annotated[str | None, Query(min_length=1, max_length=200)] = None,
    publication_status: PublicationStatus | None = None,
    cursor: Annotated[str | None, Query(max_length=100)] = None,
    limit: Annotated[int, Query(ge=1, le=100)] = 50,
) -> ContentAdminPage:
    return await service.admin_list_content(
        cursor=cursor,
        limit=limit,
        kind=kind,
        resource_type=resource_type,
        subject_id=subject_id,
        chapter_id=chapter_id,
        category_id=category_id,
        query=q,
        status=publication_status,
        stage=stage,
        grade_level_id=grade_level_id,
        education_track=education_track,
        stream=stream,
        term=term,
        academic_year=academic_year,
        rag_indexed=rag_indexed,
    )


@router.post("/content", response_model=ContentAdmin, status_code=status.HTTP_201_CREATED)
async def create_content(
    request: ContentCreate, _principal: AdminPrincipal, service: CatalogDependency
) -> ContentAdmin:
    return await service.create_content(request)


@router.patch("/content/{content_id}", response_model=ContentAdmin)
async def update_content(
    content_id: UUID,
    request: ContentUpdate,
    _principal: AdminPrincipal,
    service: CatalogDependency,
) -> ContentAdmin:
    return await service.update_content(content_id, request)


@router.delete("/content/{content_id}", status_code=status.HTTP_204_NO_CONTENT)
async def delete_content(
    content_id: UUID, _principal: AdminPrincipal, service: CatalogDependency
) -> Response:
    await service.delete_content(content_id)
    return Response(status_code=status.HTTP_204_NO_CONTENT)
