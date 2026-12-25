import 'dart:typed_data';

import 'package:api_client/api_client.dart';

abstract interface class AdminContentRepository {
  Future<AdminGradeLevelPageDto> gradeLevels({
    String? stage,
    String? query,
    String? status,
    String? cursor,
    int limit = 100,
  });
  Future<AdminGradeLevelDto> createGradeLevel({
    required String code,
    required String stage,
    required int gradeNumber,
    required String nameEn,
    required String nameAr,
    required String status,
    required int sortOrder,
  });
  Future<AdminGradeLevelDto> updateGradeLevel(
    String id, {
    String? code,
    String? stage,
    int? gradeNumber,
    String? nameEn,
    String? nameAr,
    String? status,
    int? sortOrder,
  });
  Future<void> deleteGradeLevel(String id);

  Future<AdminNamedItemPage> subjects({
    String? stage,
    String? gradeLevelId,
    String? educationTrack,
    String? stream,
    String? term,
    String? academicYear,
  });
  Future<AdminNamedItemPage> categories();
  Future<AdminNamedItemPage> chapters();
  Future<AdminContentPage> content({
    String? query,
    String? kind,
    String? resourceType,
  });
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
    int limit,
  });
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
    int limit,
  });

  Future<AdminNamedItem> createNamed({
    required String resource,
    String? subjectId,
    required List<NamedTranslationInput> translations,
    required String status,
    required int sortOrder,
    List<SubjectAcademicMappingInput>? academicMappings,
    String? term,
  });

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
  });

  Future<void> archiveNamed({required String resource, required String id});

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
  });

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
  });

  Future<void> archiveContent(String id);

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
  });

  Future<ContentDocument> replacePdf({
    required String contentId,
    required String associationId,
    required String filename,
    required Uint8List bytes,
    int? startPage,
    int? endPage,
    String? label,
  });

  Future<ContentDocument> linkExistingPdf({
    required String contentId,
    required String fileId,
    required String locale,
    String purpose = 'primary_pdf',
    int sortOrder = 0,
    int? startPage,
    int? endPage,
    String? label,
  });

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
