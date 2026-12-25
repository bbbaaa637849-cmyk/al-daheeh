import 'dart:typed_data';

import 'package:api_client/api_client.dart';
import 'package:student_admin/features/content/domain/admin_content_repository.dart';

final class ApiAdminContentRepository implements AdminContentRepository {
  const ApiAdminContentRepository(this._client);

  final ApiClient _client;

  @override
  Future<AdminGradeLevelPageDto> gradeLevels({
    String? stage,
    String? query,
    String? status,
    String? cursor,
    int limit = 100,
  }) => _client.listAdminGradeLevels(
    stage: stage,
    query: query,
    status: status,
    cursor: cursor,
    limit: limit,
  );

  @override
  Future<AdminGradeLevelDto> createGradeLevel({
    required String code,
    required String stage,
    required int gradeNumber,
    required String nameEn,
    required String nameAr,
    required String status,
    required int sortOrder,
  }) => _client.createAdminGradeLevel(
    code: code,
    stage: stage,
    gradeNumber: gradeNumber,
    nameEn: nameEn,
    nameAr: nameAr,
    status: status,
    sortOrder: sortOrder,
  );

  @override
  Future<AdminGradeLevelDto> updateGradeLevel(
    String id, {
    String? code,
    String? stage,
    int? gradeNumber,
    String? nameEn,
    String? nameAr,
    String? status,
    int? sortOrder,
  }) => _client.updateAdminGradeLevel(
    id,
    code: code,
    stage: stage,
    gradeNumber: gradeNumber,
    nameEn: nameEn,
    nameAr: nameAr,
    status: status,
    sortOrder: sortOrder,
  );

  @override
  Future<void> deleteGradeLevel(String id) => _client.deleteAdminGradeLevel(id);

  @override
  Future<AdminNamedItemPage> subjects({
    String? stage,
    String? gradeLevelId,
    String? educationTrack,
    String? stream,
    String? term,
    String? academicYear,
  }) => _allNamed(
    (cursor) => _client.listAdminSubjects(
      stage: stage,
      gradeLevelId: gradeLevelId,
      educationTrack: educationTrack,
      stream: stream,
      term: term,
      academicYear: academicYear,
      cursor: cursor,
    ),
  );

  @override
  Future<AdminNamedItemPage> categories() =>
      _allNamed((cursor) => _client.listAdminCategories(cursor: cursor));

  @override
  Future<AdminNamedItemPage> chapters() =>
      _allNamed((cursor) => _client.listAdminChapters(cursor: cursor));

  @override
  Future<AdminContentPage> content({
    String? query,
    String? kind,
    String? resourceType,
  }) {
    return _allContent(
      (cursor) => _client.listAdminContent(
        query: query,
        kind: kind,
        resourceType: resourceType,
        cursor: cursor,
      ),
    );
  }

  @override
  Future<AdminNamedItemPage> namedPage({
    required String resource,
    String? query,
    String? status,
    String? subjectId,
    String? stage,
    String? gradeLevelId,
    String? educationTrack,
    String? stream,
    String? term,
    String? academicYear,
    String? cursor,
    int limit = 25,
  }) => switch (resource) {
    'subjects' => _client.listAdminSubjects(
      query: query,
      status: status,
      stage: stage,
      gradeLevelId: gradeLevelId,
      educationTrack: educationTrack,
      stream: stream,
      term: term,
      academicYear: academicYear,
      cursor: cursor,
      limit: limit,
    ),
    'categories' => _client.listAdminCategories(
      query: query,
      status: status,
      cursor: cursor,
      limit: limit,
    ),
    _ => _client.listAdminChapters(
      query: query,
      status: status,
      subjectId: subjectId,
      term: term,
      cursor: cursor,
      limit: limit,
    ),
  };

  @override
  Future<AdminContentPage> contentPage({
    String? query,
    String? kind,
    String? resourceType,
    String? status,
    String? subjectId,
    String? chapterId,
    String? categoryId,
    String? stage,
    String? gradeLevelId,
    String? educationTrack,
    String? stream,
    String? term,
    String? academicYear,
    bool? ragIndexed,
    String? cursor,
    int limit = 25,
  }) => _client.listAdminContent(
    query: query,
    kind: kind,
    resourceType: resourceType,
    status: status,
    subjectId: subjectId,
    chapterId: chapterId,
    categoryId: categoryId,
    stage: stage,
    gradeLevelId: gradeLevelId,
    educationTrack: educationTrack,
    stream: stream,
    term: term,
    academicYear: academicYear,
    ragIndexed: ragIndexed,
    cursor: cursor,
    limit: limit,
  );

  Future<AdminNamedItemPage> _allNamed(
    Future<AdminNamedItemPage> Function(String? cursor) fetch,
  ) async {
    final items = <AdminNamedItem>[];
    String? cursor;
    for (var pageNumber = 0; pageNumber < 100; pageNumber += 1) {
      final page = await fetch(cursor);
      items.addAll(page.items);
      cursor = page.nextCursor;
      if (cursor == null) {
        return AdminNamedItemPage(items: items, nextCursor: null);
      }
    }
    throw StateError('Admin catalog pagination exceeded the safety limit.');
  }

  Future<AdminContentPage> _allContent(
    Future<AdminContentPage> Function(String? cursor) fetch,
  ) async {
    final items = <AdminEducationalContent>[];
    String? cursor;
    for (var pageNumber = 0; pageNumber < 100; pageNumber += 1) {
      final page = await fetch(cursor);
      items.addAll(page.items);
      cursor = page.nextCursor;
      if (cursor == null) {
        return AdminContentPage(items: items, nextCursor: null);
      }
    }
    throw StateError('Admin content pagination exceeded the safety limit.');
  }

  @override
  Future<AdminNamedItem> createNamed({
    required String resource,
    String? subjectId,
    required List<NamedTranslationInput> translations,
    required String status,
    required int sortOrder,
    List<SubjectAcademicMappingInput>? academicMappings,
    String? term,
  }) {
    return switch (resource) {
      'subjects' => _client.createAdminSubject(
        translations: translations,
        status: status,
        sortOrder: sortOrder,
        academicMappings: academicMappings,
      ),
      'categories' => _client.createAdminCategory(
        translations: translations,
        status: status,
        sortOrder: sortOrder,
      ),
      _ => _client.createAdminChapter(
        subjectId: subjectId!,
        translations: translations,
        status: status,
        sortOrder: sortOrder,
        term: term,
      ),
    };
  }

  @override
  Future<AdminNamedItem> updateNamed({
    required String resource,
    required String id,
    String? subjectId,
    required List<NamedTranslationInput> translations,
    required String status,
    required int sortOrder,
    List<SubjectAcademicMappingInput>? academicMappings,
    String? term,
    bool clearTerm = false,
  }) {
    return _client.updateAdminNamedItem(
      resource: resource,
      id: id,
      subjectId: subjectId,
      translations: translations,
      status: status,
      sortOrder: sortOrder,
      academicMappings: academicMappings,
      term: term,
      clearTerm: clearTerm,
    );
  }

  @override
  Future<void> archiveNamed({required String resource, required String id}) {
    return _client.deleteAdminNamedItem(resource: resource, id: id);
  }

  @override
  Future<AdminEducationalContent> createContent({
    required String kind,
    required String subjectId,
    String? chapterId,
    String? categoryId,
    String? resourceType,
    String? term,
    String? academicYear,
    String? authorOrSource,
    required List<ContentTranslationInput> translations,
    required String status,
    required int sortOrder,
  }) {
    return _client.createAdminContent(
      kind: kind,
      subjectId: subjectId,
      chapterId: chapterId,
      categoryId: categoryId,
      resourceType: resourceType,
      term: term,
      academicYear: academicYear,
      authorOrSource: authorOrSource,
      translations: translations,
      status: status,
      sortOrder: sortOrder,
    );
  }

  @override
  Future<AdminEducationalContent> updateContent({
    required AdminEducationalContent existing,
    required String subjectId,
    String? chapterId,
    String? categoryId,
    String? resourceType,
    String? term,
    String? academicYear,
    String? authorOrSource,
    required List<ContentTranslationInput> translations,
    required String status,
    required int sortOrder,
  }) {
    final normalizedYear = academicYear?.trim();
    final normalizedAuthor = authorOrSource?.trim();
    return _client.updateAdminContent(
      id: existing.id,
      subjectId: subjectId,
      chapterId: chapterId,
      clearChapter: chapterId == null && existing.chapterId != null,
      categoryId: categoryId,
      clearCategory: categoryId == null && existing.categoryId != null,
      resourceType: resourceType,
      clearResourceType: resourceType == null && existing.resourceType != null,
      term: term,
      clearTerm: term == null && existing.term != null,
      academicYear: normalizedYear == null || normalizedYear.isEmpty
          ? null
          : normalizedYear,
      clearAcademicYear:
          (normalizedYear == null || normalizedYear.isEmpty) &&
          existing.academicYear != null,
      authorOrSource: normalizedAuthor == null || normalizedAuthor.isEmpty
          ? null
          : normalizedAuthor,
      clearAuthorOrSource:
          (normalizedAuthor == null || normalizedAuthor.isEmpty) &&
          existing.authorOrSource != null,
      translations: translations,
      status: status,
      sortOrder: sortOrder,
    );
  }

  @override
  Future<void> archiveContent(String id) => _client.deleteAdminContent(id);

  @override
  Future<ContentDocument> uploadPdf({
    required String contentId,
    required String filename,
    required Uint8List bytes,
    required String locale,
    String purpose = 'primary_pdf',
    int sortOrder = 0,
    int? startPage,
    int? endPage,
    String? label,
  }) {
    return _client.uploadContentPdf(
      contentId: contentId,
      filename: filename,
      bytes: bytes,
      locale: locale,
      purpose: purpose,
      sortOrder: sortOrder,
      startPage: startPage,
      endPage: endPage,
      label: label,
    );
  }

  @override
  Future<ContentDocument> replacePdf({
    required String contentId,
    required String associationId,
    required String filename,
    required Uint8List bytes,
    int? startPage,
    int? endPage,
    String? label,
  }) {
    return _client.replaceContentPdf(
      contentId: contentId,
      associationId: associationId,
      filename: filename,
      bytes: bytes,
      startPage: startPage,
      endPage: endPage,
      label: label,
    );
  }

  @override
  Future<ContentDocument> linkExistingPdf({
    required String contentId,
    required String fileId,
    required String locale,
    String purpose = 'primary_pdf',
    int sortOrder = 0,
    int? startPage,
    int? endPage,
    String? label,
  }) {
    return _client.linkExistingContentPdf(
      contentId: contentId,
      fileId: fileId,
      locale: locale,
      purpose: purpose,
      sortOrder: sortOrder,
      startPage: startPage,
      endPage: endPage,
      label: label,
    );
  }

  @override
  Future<ContentDocument> updatePdfAssociation({
    required String contentId,
    required String associationId,
    String? locale,
    String? purpose,
    int? sortOrder,
    int? startPage,
    int? endPage,
    bool clearPageRange = false,
    String? label,
    bool clearLabel = false,
  }) {
    return _client.updateContentPdfAssociation(
      contentId: contentId,
      associationId: associationId,
      locale: locale,
      purpose: purpose,
      sortOrder: sortOrder,
      startPage: startPage,
      endPage: endPage,
      clearPageRange: clearPageRange,
      label: label,
      clearLabel: clearLabel,
    );
  }

  @override
  Future<void> deletePdf({
    required String contentId,
    required String associationId,
  }) {
    return _client.deleteContentPdf(
      contentId: contentId,
      associationId: associationId,
    );
  }

  @override
  Future<RAGContentStatusDto> ragStatus(String contentId) {
    return _client.getAdminRagStatus(contentId);
  }

  @override
  Future<RAGContentStatusDto> processRag(
    String contentId, {
    required bool force,
  }) {
    return _client.processAdminRag(contentId, force: force);
  }

  @override
  Future<void> removeRag(String contentId) {
    return _client.removeAdminRag(contentId);
  }

  @override
  Future<FileOcrStatusDto> triggerFileOcr(String fileId, {bool force = false}) {
    return _client.triggerFileOcr(fileId, force: force);
  }
}
