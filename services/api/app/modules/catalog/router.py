from typing import Annotated
from uuid import UUID

from fastapi import APIRouter, Depends, Query, Response, status

from app.api.dependencies import get_catalog_service, get_current_principal
from app.modules.auth.entities import Principal
from app.modules.catalog.schemas import (
    AcademicStream,
    AcademicTerm,
    CategoryPage,
    ChapterPage,
    ContentKind,
    ContentPage,
    ContentView,
    EducationStage,
    EducationTrack,
    GradeLevelPage,
    LocaleCode,
    ResourceType,
    SubjectPage,
    SubjectView,
)
from app.modules.catalog.service import CatalogService

router = APIRouter(tags=["educational content"])


@router.get("/grade-levels", response_model=GradeLevelPage)
async def list_grade_levels(
    _principal: Annotated[Principal, Depends(get_current_principal)],
    service: Annotated[CatalogService, Depends(get_catalog_service)],
    locale: LocaleCode = "en",
    stage: EducationStage | None = None,
    cursor: Annotated[str | None, Query(max_length=100)] = None,
    limit: Annotated[int, Query(ge=1, le=100)] = 50,
) -> GradeLevelPage:
    return await service.list_grade_levels(
        locale=locale, stage=stage, cursor=cursor, limit=limit
    )


@router.get("/subjects", response_model=SubjectPage)
async def list_subjects(
    _principal: Annotated[Principal, Depends(get_current_principal)],
    service: Annotated[CatalogService, Depends(get_catalog_service)],
    locale: LocaleCode = "en",
    stage: EducationStage | None = None,
    grade_level_id: UUID | None = None,
    education_track: EducationTrack | None = None,
    stream: AcademicStream | None = None,
    term: AcademicTerm | None = None,
    academic_year: Annotated[str | None, Query(max_length=16)] = None,
    cursor: Annotated[str | None, Query(max_length=100)] = None,
    limit: Annotated[int, Query(ge=1, le=100)] = 25,
) -> SubjectPage:
    return await service.list_subjects(
        locale=locale,
        cursor=cursor,
        limit=limit,
        stage=stage,
        grade_level_id=grade_level_id,
        education_track=education_track,
        stream=stream,
        term=term,
        academic_year=academic_year,
    )


@router.get("/subjects/{subject_id}", response_model=SubjectView)
async def get_subject(
    subject_id: UUID,
    _principal: Annotated[Principal, Depends(get_current_principal)],
    service: Annotated[CatalogService, Depends(get_catalog_service)],
    locale: LocaleCode = "en",
) -> SubjectView:
    return await service.get_subject(subject_id, locale=locale)


@router.get("/subjects/{subject_id}/chapters", response_model=ChapterPage)
async def list_subject_chapters(
    subject_id: UUID,
    _principal: Annotated[Principal, Depends(get_current_principal)],
    service: Annotated[CatalogService, Depends(get_catalog_service)],
    locale: LocaleCode = "en",
    term: AcademicTerm | None = None,
    cursor: Annotated[str | None, Query(max_length=100)] = None,
    limit: Annotated[int, Query(ge=1, le=100)] = 25,
) -> ChapterPage:
    return await service.list_chapters(
        subject_id=subject_id, locale=locale, cursor=cursor, limit=limit, term=term
    )


@router.get("/chapters/{chapter_id}/lessons", response_model=ContentPage)
async def list_chapter_lessons(
    chapter_id: UUID,
    principal: Annotated[Principal, Depends(get_current_principal)],
    service: Annotated[CatalogService, Depends(get_catalog_service)],
    locale: LocaleCode = "en",
    cursor: Annotated[str | None, Query(max_length=100)] = None,
    limit: Annotated[int, Query(ge=1, le=100)] = 25,
) -> ContentPage:
    return await service.list_content(
        user_id=principal.user.id,
        locale=locale,
        cursor=cursor,
        limit=limit,
        kind="lesson",
        subject_id=None,
        chapter_id=chapter_id,
        category_id=None,
        query=None,
    )


@router.get("/categories", response_model=CategoryPage)
async def list_categories(
    _principal: Annotated[Principal, Depends(get_current_principal)],
    service: Annotated[CatalogService, Depends(get_catalog_service)],
    locale: LocaleCode = "en",
    cursor: Annotated[str | None, Query(max_length=100)] = None,
    limit: Annotated[int, Query(ge=1, le=100)] = 25,
) -> CategoryPage:
    return await service.list_categories(locale=locale, cursor=cursor, limit=limit)


@router.get("/content", response_model=ContentPage)
async def list_content(
    principal: Annotated[Principal, Depends(get_current_principal)],
    service: Annotated[CatalogService, Depends(get_catalog_service)],
    locale: LocaleCode = "en",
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
    q: Annotated[str | None, Query(min_length=1, max_length=200)] = None,
    cursor: Annotated[str | None, Query(max_length=100)] = None,
    limit: Annotated[int, Query(ge=1, le=100)] = 25,
) -> ContentPage:
    return await service.list_content(
        user_id=principal.user.id,
        locale=locale,
        cursor=cursor,
        limit=limit,
        kind=kind,
        resource_type=resource_type,
        subject_id=subject_id,
        chapter_id=chapter_id,
        category_id=category_id,
        query=q,
        stage=stage,
        grade_level_id=grade_level_id,
        education_track=education_track,
        stream=stream,
        term=term,
        academic_year=academic_year,
    )


@router.get("/content/{content_id}", response_model=ContentView)
async def get_content(
    content_id: UUID,
    principal: Annotated[Principal, Depends(get_current_principal)],
    service: Annotated[CatalogService, Depends(get_catalog_service)],
    locale: LocaleCode = "en",
) -> ContentView:
    return await service.get_content(content_id, user_id=principal.user.id, locale=locale)


@router.put("/me/favorites/{content_id}", status_code=status.HTTP_204_NO_CONTENT)
async def add_favorite(
    content_id: UUID,
    principal: Annotated[Principal, Depends(get_current_principal)],
    service: Annotated[CatalogService, Depends(get_catalog_service)],
) -> Response:
    await service.add_favorite(content_id, user_id=principal.user.id)
    return Response(status_code=status.HTTP_204_NO_CONTENT)


@router.delete("/me/favorites/{content_id}", status_code=status.HTTP_204_NO_CONTENT)
async def remove_favorite(
    content_id: UUID,
    principal: Annotated[Principal, Depends(get_current_principal)],
    service: Annotated[CatalogService, Depends(get_catalog_service)],
) -> Response:
    await service.remove_favorite(content_id, user_id=principal.user.id)
    return Response(status_code=status.HTTP_204_NO_CONTENT)


@router.get("/me/favorites", response_model=ContentPage)
async def list_favorites(
    principal: Annotated[Principal, Depends(get_current_principal)],
    service: Annotated[CatalogService, Depends(get_catalog_service)],
    locale: LocaleCode = "en",
    kind: ContentKind | None = None,
    q: Annotated[str | None, Query(min_length=1, max_length=200)] = None,
    cursor: Annotated[str | None, Query(max_length=100)] = None,
    limit: Annotated[int, Query(ge=1, le=100)] = 25,
) -> ContentPage:
    return await service.list_favorites(
        user_id=principal.user.id,
        locale=locale,
        cursor=cursor,
        limit=limit,
        kind=kind,
        query=q,
    )


@router.get("/me/recent-content", response_model=ContentPage)
async def list_recent_content(
    principal: Annotated[Principal, Depends(get_current_principal)],
    service: Annotated[CatalogService, Depends(get_catalog_service)],
    locale: LocaleCode = "en",
    q: Annotated[str | None, Query(min_length=1, max_length=200)] = None,
    cursor: Annotated[str | None, Query(max_length=100)] = None,
    limit: Annotated[int, Query(ge=1, le=100)] = 25,
) -> ContentPage:
    return await service.list_recent(
        user_id=principal.user.id, locale=locale, limit=limit, cursor=cursor, query=q
    )
