import 'dart:typed_data';

import 'package:api_client/api_client.dart';

abstract interface class AdminContentRepository {
  Future<AdminNamedItemPage> subjects();
  Future<AdminNamedItemPage> categories();
  Future<AdminNamedItemPage> chapters();
  Future<AdminContentPage> content({String? query, String? kind});
  Future<AdminNamedItemPage> namedPage({
    required String resource,
    String? query,
    String? status,
    String? subjectId,
    String? cursor,
    int limit,
  });
  Future<AdminContentPage> contentPage({
    String? query,
    String? kind,
    String? status,
    String? subjectId,
    String? cursor,
    int limit,
  });

  Future<AdminNamedItem> createNamed({
    required String resource,
    String? subjectId,
    required List<NamedTranslationInput> translations,
    required String status,
    required int sortOrder,
  });

  Future<AdminNamedItem> updateNamed({
    required String resource,
    required String id,
    String? subjectId,
    required List<NamedTranslationInput> translations,
    required String status,
    required int sortOrder,
  });

  Future<void> archiveNamed({required String resource, required String id});

  Future<AdminEducationalContent> createContent({
    required String kind,
    required String subjectId,
    String? chapterId,
    String? categoryId,
    required List<ContentTranslationInput> translations,
    required String status,
    required int sortOrder,
  });

  Future<AdminEducationalContent> updateContent({
    required AdminEducationalContent existing,
    required String subjectId,
    String? chapterId,
    String? categoryId,
    required List<ContentTranslationInput> translations,
    required String status,
    required int sortOrder,
  });

  Future<void> archiveContent(String id);

  Future<ContentDocument> uploadPdf({
    required String contentId,
    required String filename,
    required Uint8List bytes,
    required String locale,
  });

  Future<ContentDocument> replacePdf({
    required String contentId,
    required String associationId,
    required String filename,
    required Uint8List bytes,
  });

  Future<void> deletePdf({
    required String contentId,
    required String associationId,
  });

  Future<RAGContentStatusDto> ragStatus(String contentId);

  Future<RAGContentStatusDto> processRag(
    String contentId, {
    required bool force,
  });

  Future<void> removeRag(String contentId);

  Future<FileOcrStatusDto> triggerFileOcr(String fileId, {bool force = false});
}
