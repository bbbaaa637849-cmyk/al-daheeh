import 'dart:typed_data';

import 'package:api_client/api_client.dart';
import 'package:student_admin/features/content/domain/admin_content_repository.dart';

final class ApiAdminContentRepository implements AdminContentRepository {
  const ApiAdminContentRepository(this._client);

  final ApiClient _client;

  @override
  Future<AdminNamedItemPage> subjects() =>
      _allNamed((cursor) => _client.listAdminSubjects(cursor: cursor));

  @override
  Future<AdminNamedItemPage> categories() =>
      _allNamed((cursor) => _client.listAdminCategories(cursor: cursor));

  @override
  Future<AdminNamedItemPage> chapters() =>
      _allNamed((cursor) => _client.listAdminChapters(cursor: cursor));

  @override
  Future<AdminContentPage> content({String? query, String? kind}) {
    return _allContent(
      (cursor) =>
          _client.listAdminContent(query: query, kind: kind, cursor: cursor),
    );
  }

  @override
  Future<AdminNamedItemPage> namedPage({
    required String resource,
    String? query,
    String? status,
    String? subjectId,
    String? cursor,
    int limit = 25,
  }) => switch (resource) {
    'subjects' => _client.listAdminSubjects(
      query: query,
      status: status,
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
      cursor: cursor,
      limit: limit,
    ),
  };

  @override
  Future<AdminContentPage> contentPage({
    String? query,
    String? kind,
    String? status,
    String? subjectId,
    String? cursor,
    int limit = 25,
  }) => _client.listAdminContent(
    query: query,
    kind: kind,
    status: status,
    subjectId: subjectId,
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
  }) {
    return switch (resource) {
      'subjects' => _client.createAdminSubject(
        translations: translations,
        status: status,
        sortOrder: sortOrder,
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
  }) {
    return _client.updateAdminNamedItem(
      resource: resource,
      id: id,
      subjectId: subjectId,
      translations: translations,
      status: status,
      sortOrder: sortOrder,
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
    required List<ContentTranslationInput> translations,
    required String status,
    required int sortOrder,
  }) {
    return _client.createAdminContent(
      kind: kind,
      subjectId: subjectId,
      chapterId: chapterId,
      categoryId: categoryId,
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
    required List<ContentTranslationInput> translations,
    required String status,
    required int sortOrder,
  }) {
    return _client.updateAdminContent(
      id: existing.id,
      subjectId: subjectId,
      chapterId: chapterId,
      clearChapter: chapterId == null && existing.chapterId != null,
      categoryId: categoryId,
      clearCategory: categoryId == null && existing.categoryId != null,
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
  }) {
    return _client.uploadContentPdf(
      contentId: contentId,
      filename: filename,
      bytes: bytes,
      locale: locale,
    );
  }

  @override
  Future<ContentDocument> replacePdf({
    required String contentId,
    required String associationId,
    required String filename,
    required Uint8List bytes,
  }) {
    return _client.replaceContentPdf(
      contentId: contentId,
      associationId: associationId,
      filename: filename,
      bytes: bytes,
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
