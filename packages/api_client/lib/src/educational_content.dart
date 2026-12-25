final class NamedTranslationInput {
  const NamedTranslationInput({
    required this.locale,
    required this.name,
    this.description,
  });

  final String locale;
  final String name;
  final String? description;

  Map<String, Object?> toJson() => {
        'locale': locale,
        'name': name,
        'description': description,
      };
}

final class ContentTranslationInput {
  const ContentTranslationInput({
    required this.locale,
    required this.title,
    this.description,
    this.body,
  });

  final String locale;
  final String title;
  final String? description;
  final String? body;

  Map<String, Object?> toJson() => {
        'locale': locale,
        'title': title,
        'description': description,
        'body': body,
      };
}

final class SubjectAcademicMappingInput {
  const SubjectAcademicMappingInput({
    required this.gradeLevelId,
    this.educationTrack = 'general',
    this.stream = 'none',
    this.term = 'full_year',
    this.academicYear,
    this.sortOrder = 0,
  });

  final String gradeLevelId;
  final String educationTrack;
  final String stream;
  final String term;
  final String? academicYear;
  final int sortOrder;

  Map<String, Object?> toJson() => {
        'grade_level_id': gradeLevelId,
        'education_track': educationTrack,
        'stream': stream,
        'term': term,
        'academic_year': academicYear,
        'sort_order': sortOrder,
      };
}

final class SubjectAcademicMappingDto {
  const SubjectAcademicMappingDto({
    required this.id,
    required this.gradeLevelId,
    required this.gradeCode,
    required this.stage,
    required this.gradeNumber,
    required this.gradeNameEn,
    required this.gradeNameAr,
    required this.educationTrack,
    required this.stream,
    required this.term,
    required this.academicYear,
    required this.sortOrder,
  });

  factory SubjectAcademicMappingDto.fromJson(Map<String, Object?> json) {
    return SubjectAcademicMappingDto(
      id: _requiredString(json, 'id'),
      gradeLevelId: _requiredString(json, 'grade_level_id'),
      gradeCode: _requiredString(json, 'grade_code'),
      stage: _requiredString(json, 'stage'),
      gradeNumber: _requiredInt(json, 'grade_number'),
      gradeNameEn: _requiredString(json, 'grade_name_en'),
      gradeNameAr: _requiredString(json, 'grade_name_ar'),
      educationTrack: _requiredString(json, 'education_track'),
      stream: _requiredString(json, 'stream'),
      term: _requiredString(json, 'term'),
      academicYear: _optionalString(json, 'academic_year'),
      sortOrder: _requiredInt(json, 'sort_order'),
    );
  }

  final String id;
  final String gradeLevelId;
  final String gradeCode;
  final String stage;
  final int gradeNumber;
  final String gradeNameEn;
  final String gradeNameAr;
  final String educationTrack;
  final String stream;
  final String term;
  final String? academicYear;
  final int sortOrder;

  SubjectAcademicMappingInput toInput() => SubjectAcademicMappingInput(
        gradeLevelId: gradeLevelId,
        educationTrack: educationTrack,
        stream: stream,
        term: term,
        academicYear: academicYear,
        sortOrder: sortOrder,
      );
}

final class GradeLevelDto {
  const GradeLevelDto({
    required this.id,
    required this.code,
    required this.stage,
    required this.gradeNumber,
    required this.locale,
    required this.name,
    required this.nameEn,
    required this.nameAr,
  });

  factory GradeLevelDto.fromJson(Map<String, Object?> json) {
    return GradeLevelDto(
      id: _requiredString(json, 'id'),
      code: _requiredString(json, 'code'),
      stage: _requiredString(json, 'stage'),
      gradeNumber: _requiredInt(json, 'grade_number'),
      locale: _requiredString(json, 'locale'),
      name: _requiredString(json, 'name'),
      nameEn: _requiredString(json, 'name_en'),
      nameAr: _requiredString(json, 'name_ar'),
    );
  }

  final String id;
  final String code;
  final String stage;
  final int gradeNumber;
  final String locale;
  final String name;
  final String nameEn;
  final String nameAr;
}

final class GradeLevelPageDto {
  const GradeLevelPageDto({required this.items, required this.nextCursor});

  factory GradeLevelPageDto.fromJson(Map<String, Object?> json) {
    return GradeLevelPageDto(
      items: _objectList(json, 'items')
          .map(GradeLevelDto.fromJson)
          .toList(growable: false),
      nextCursor: _optionalString(json, 'next_cursor'),
    );
  }

  final List<GradeLevelDto> items;
  final String? nextCursor;
}

final class AdminGradeLevelDto {
  const AdminGradeLevelDto({
    required this.id,
    required this.code,
    required this.stage,
    required this.gradeNumber,
    required this.nameEn,
    required this.nameAr,
    required this.status,
    required this.sortOrder,
    this.createdAt,
    this.updatedAt,
  });

  factory AdminGradeLevelDto.fromJson(Map<String, Object?> json) {
    final createdRaw = _optionalString(json, 'created_at');
    final updatedRaw = _optionalString(json, 'updated_at');
    return AdminGradeLevelDto(
      id: _requiredString(json, 'id'),
      code: _requiredString(json, 'code'),
      stage: _requiredString(json, 'stage'),
      gradeNumber: _requiredInt(json, 'grade_number'),
      nameEn: _requiredString(json, 'name_en'),
      nameAr: _requiredString(json, 'name_ar'),
      status: _requiredString(json, 'status'),
      sortOrder: _requiredInt(json, 'sort_order'),
      createdAt: createdRaw == null ? null : DateTime.parse(createdRaw),
      updatedAt: updatedRaw == null ? null : DateTime.parse(updatedRaw),
    );
  }

  final String id;
  final String code;
  final String stage;
  final int gradeNumber;
  final String nameEn;
  final String nameAr;
  final String status;
  final int sortOrder;
  final DateTime? createdAt;
  final DateTime? updatedAt;
}

final class AdminGradeLevelPageDto {
  const AdminGradeLevelPageDto({required this.items, required this.nextCursor});

  factory AdminGradeLevelPageDto.fromJson(Map<String, Object?> json) {
    return AdminGradeLevelPageDto(
      items: _objectList(json, 'items')
          .map(AdminGradeLevelDto.fromJson)
          .toList(growable: false),
      nextCursor: _optionalString(json, 'next_cursor'),
    );
  }

  final List<AdminGradeLevelDto> items;
  final String? nextCursor;
}

final class LocalizedNamedItem {
  const LocalizedNamedItem({
    required this.id,
    required this.locale,
    required this.availableLocales,
    required this.name,
    required this.description,
    this.subjectId,
    this.term,
    this.academicMappings = const [],
  });

  factory LocalizedNamedItem.fromJson(Map<String, Object?> json) {
    return LocalizedNamedItem(
      id: _requiredString(json, 'id'),
      locale: _requiredString(json, 'locale'),
      availableLocales: _requiredStringList(json, 'available_locales'),
      name: _requiredString(json, 'name'),
      description: _optionalString(json, 'description'),
      subjectId: _optionalString(json, 'subject_id'),
      term: _optionalString(json, 'term'),
      academicMappings: _optionalObjectList(json, 'academic_mappings')
          .map(SubjectAcademicMappingDto.fromJson)
          .toList(growable: false),
    );
  }

  final String id;
  final String locale;
  final List<String> availableLocales;
  final String name;
  final String? description;
  final String? subjectId;
  final String? term;
  final List<SubjectAcademicMappingDto> academicMappings;
}

final class ContentDocument {
  const ContentDocument({
    required this.associationId,
    required this.fileId,
    required this.locale,
    required this.purpose,
    required this.sortOrder,
    required this.originalFilename,
    required this.mimeType,
    required this.sizeBytes,
    required this.sha256,
    required this.pageCount,
    required this.textAvailable,
    this.ocrStatus = 'not_needed',
    this.startPage,
    this.endPage,
    this.label,
  });

  factory ContentDocument.fromJson(Map<String, Object?> json) {
    return ContentDocument(
      associationId: _requiredString(json, 'association_id'),
      fileId: _requiredString(json, 'file_id'),
      locale: _requiredString(json, 'locale'),
      purpose: _requiredString(json, 'purpose'),
      sortOrder: _requiredInt(json, 'sort_order'),
      originalFilename: _requiredString(json, 'original_filename'),
      mimeType: _requiredString(json, 'mime_type'),
      sizeBytes: _requiredInt(json, 'size_bytes'),
      sha256: _requiredString(json, 'sha256'),
      pageCount: _requiredInt(json, 'page_count'),
      textAvailable: _requiredBool(json, 'text_available'),
      ocrStatus: _optionalString(json, 'ocr_status') ?? 'not_needed',
      startPage: _optionalInt(json, 'start_page'),
      endPage: _optionalInt(json, 'end_page'),
      label: _optionalString(json, 'label'),
    );
  }

  final String associationId;
  final String fileId;
  final String locale;
  final String purpose;
  final int sortOrder;
  final String originalFilename;
  final String mimeType;
  final int sizeBytes;
  final String sha256;
  final int pageCount;
  final bool textAvailable;
  final String ocrStatus;
  final int? startPage;
  final int? endPage;
  final String? label;
}

final class OcrCapabilityDto {
  const OcrCapabilityDto({
    required this.available,
    required this.providerName,
    required this.version,
    required this.languages,
    this.reason,
  });

  factory OcrCapabilityDto.fromJson(Map<String, Object?> json) {
    return OcrCapabilityDto(
      available: _requiredBool(json, 'available'),
      providerName: _requiredString(json, 'provider_name'),
      version: _requiredString(json, 'version'),
      languages: _requiredString(json, 'languages'),
      reason: _optionalString(json, 'reason'),
    );
  }

  final bool available;
  final String providerName;
  final String version;
  final String languages;
  final String? reason;
}

final class FileOcrStatusDto {
  const FileOcrStatusDto({
    required this.fileId,
    required this.textAvailable,
    required this.ocrStatus,
    required this.ocrPageCount,
    this.errorDetail,
  });

  factory FileOcrStatusDto.fromJson(Map<String, Object?> json) {
    return FileOcrStatusDto(
      fileId: _requiredString(json, 'file_id'),
      textAvailable: _requiredBool(json, 'text_available'),
      ocrStatus: _requiredString(json, 'ocr_status'),
      ocrPageCount: _requiredInt(json, 'ocr_page_count'),
      errorDetail: _optionalString(json, 'error_detail'),
    );
  }

  final String fileId;
  final bool textAvailable;
  final String ocrStatus;
  final int ocrPageCount;
  final String? errorDetail;
}

final class FileOcrSearchMatchDto {
  const FileOcrSearchMatchDto({
    required this.pageNumber,
    required this.snippet,
  });

  factory FileOcrSearchMatchDto.fromJson(Map<String, Object?> json) {
    return FileOcrSearchMatchDto(
      pageNumber: _requiredInt(json, 'page_number'),
      snippet: _requiredString(json, 'snippet'),
    );
  }

  final int pageNumber;
  final String snippet;
}

final class FileOcrSearchResultDto {
  const FileOcrSearchResultDto({
    required this.fileId,
    required this.query,
    required this.matches,
  });

  factory FileOcrSearchResultDto.fromJson(Map<String, Object?> json) {
    final rawMatches = json['matches'];
    if (rawMatches is! List) {
      throw const FormatException('Expected "matches" to be a JSON array.');
    }
    return FileOcrSearchResultDto(
      fileId: _requiredString(json, 'file_id'),
      query: _requiredString(json, 'query'),
      matches: [
        for (final item in rawMatches)
          if (item is Map)
            FileOcrSearchMatchDto.fromJson(Map<String, Object?>.from(item))
          else
            throw const FormatException('Expected OCR match object.'),
      ],
    );
  }

  final String fileId;
  final String query;
  final List<FileOcrSearchMatchDto> matches;
}

final class EducationalContent {
  const EducationalContent({
    required this.id,
    required this.kind,
    required this.subjectId,
    required this.chapterId,
    required this.categoryId,
    required this.locale,
    required this.availableLocales,
    required this.title,
    required this.description,
    required this.body,
    required this.files,
    required this.isFavorite,
    this.resourceType,
    this.term,
    this.academicYear,
    this.authorOrSource,
  });

  factory EducationalContent.fromJson(Map<String, Object?> json) {
    return EducationalContent(
      id: _requiredString(json, 'id'),
      kind: _requiredString(json, 'kind'),
      subjectId: _requiredString(json, 'subject_id'),
      chapterId: _optionalString(json, 'chapter_id'),
      categoryId: _optionalString(json, 'category_id'),
      locale: _requiredString(json, 'locale'),
      availableLocales: _requiredStringList(json, 'available_locales'),
      title: _requiredString(json, 'title'),
      description: _optionalString(json, 'description'),
      body: _optionalString(json, 'body'),
      files: _objectList(json, 'files')
          .map(ContentDocument.fromJson)
          .toList(growable: false),
      isFavorite: _requiredBool(json, 'is_favorite'),
      resourceType: _optionalString(json, 'resource_type'),
      term: _optionalString(json, 'term'),
      academicYear: _optionalString(json, 'academic_year'),
      authorOrSource: _optionalString(json, 'author_or_source'),
    );
  }

  final String id;
  final String kind;
  final String subjectId;
  final String? chapterId;
  final String? categoryId;
  final String locale;
  final List<String> availableLocales;
  final String title;
  final String? description;
  final String? body;
  final List<ContentDocument> files;
  final bool isFavorite;
  final String? resourceType;
  final String? term;
  final String? academicYear;
  final String? authorOrSource;
}

final class NamedItemPage {
  const NamedItemPage({required this.items, required this.nextCursor});

  factory NamedItemPage.fromJson(Map<String, Object?> json) {
    return NamedItemPage(
      items: _objectList(json, 'items')
          .map(LocalizedNamedItem.fromJson)
          .toList(growable: false),
      nextCursor: _optionalString(json, 'next_cursor'),
    );
  }

  final List<LocalizedNamedItem> items;
  final String? nextCursor;
}

final class ContentPage {
  const ContentPage({required this.items, required this.nextCursor});

  factory ContentPage.fromJson(Map<String, Object?> json) {
    return ContentPage(
      items: _objectList(json, 'items')
          .map(EducationalContent.fromJson)
          .toList(growable: false),
      nextCursor: _optionalString(json, 'next_cursor'),
    );
  }

  final List<EducationalContent> items;
  final String? nextCursor;
}

final class AdminNamedTranslation {
  const AdminNamedTranslation({
    required this.locale,
    required this.name,
    required this.description,
  });

  factory AdminNamedTranslation.fromJson(Map<String, Object?> json) {
    return AdminNamedTranslation(
      locale: _requiredString(json, 'locale'),
      name: _requiredString(json, 'name'),
      description: _optionalString(json, 'description'),
    );
  }

  final String locale;
  final String name;
  final String? description;
}

final class AdminNamedItem {
  const AdminNamedItem({
    required this.id,
    required this.status,
    required this.sortOrder,
    required this.translations,
    this.subjectId,
    this.term,
    this.academicMappings = const [],
  });

  factory AdminNamedItem.fromJson(Map<String, Object?> json) {
    return AdminNamedItem(
      id: _requiredString(json, 'id'),
      status: _requiredString(json, 'status'),
      sortOrder: _requiredInt(json, 'sort_order'),
      translations: _objectList(json, 'translations')
          .map(AdminNamedTranslation.fromJson)
          .toList(growable: false),
      subjectId: _optionalString(json, 'subject_id'),
      term: _optionalString(json, 'term'),
      academicMappings: _optionalObjectList(json, 'academic_mappings')
          .map(SubjectAcademicMappingDto.fromJson)
          .toList(growable: false),
    );
  }

  final String id;
  final String status;
  final int sortOrder;
  final List<AdminNamedTranslation> translations;
  final String? subjectId;
  final String? term;
  final List<SubjectAcademicMappingDto> academicMappings;
}

final class AdminNamedItemPage {
  const AdminNamedItemPage({required this.items, required this.nextCursor});

  factory AdminNamedItemPage.fromJson(Map<String, Object?> json) {
    return AdminNamedItemPage(
      items: _objectList(json, 'items')
          .map(AdminNamedItem.fromJson)
          .toList(growable: false),
      nextCursor: _optionalString(json, 'next_cursor'),
    );
  }

  final List<AdminNamedItem> items;
  final String? nextCursor;
}

final class AdminContentTranslation {
  const AdminContentTranslation({
    required this.locale,
    required this.title,
    required this.description,
    required this.body,
  });

  factory AdminContentTranslation.fromJson(Map<String, Object?> json) {
    return AdminContentTranslation(
      locale: _requiredString(json, 'locale'),
      title: _requiredString(json, 'title'),
      description: _optionalString(json, 'description'),
      body: _optionalString(json, 'body'),
    );
  }

  final String locale;
  final String title;
  final String? description;
  final String? body;
}

final class AdminEducationalContent {
  const AdminEducationalContent({
    required this.id,
    required this.kind,
    required this.subjectId,
    required this.chapterId,
    required this.categoryId,
    required this.status,
    required this.sortOrder,
    required this.translations,
    required this.files,
    this.resourceType,
    this.term,
    this.academicYear,
    this.authorOrSource,
    this.ragIndexed = false,
    this.ragStatus = 'not_indexed',
    this.ragChunkCount = 0,
  });

  factory AdminEducationalContent.fromJson(Map<String, Object?> json) {
    final ragIndexed = json['rag_indexed'] == true;
    return AdminEducationalContent(
      id: _requiredString(json, 'id'),
      kind: _requiredString(json, 'kind'),
      subjectId: _requiredString(json, 'subject_id'),
      chapterId: _optionalString(json, 'chapter_id'),
      categoryId: _optionalString(json, 'category_id'),
      status: _requiredString(json, 'status'),
      sortOrder: _requiredInt(json, 'sort_order'),
      translations: _objectList(json, 'translations')
          .map(AdminContentTranslation.fromJson)
          .toList(growable: false),
      files: _objectList(json, 'files')
          .map(ContentDocument.fromJson)
          .toList(growable: false),
      resourceType: _optionalString(json, 'resource_type'),
      term: _optionalString(json, 'term'),
      academicYear: _optionalString(json, 'academic_year'),
      authorOrSource: _optionalString(json, 'author_or_source'),
      ragIndexed: ragIndexed,
      ragStatus:
          _optionalString(json, 'rag_status') ??
          (ragIndexed ? 'indexed' : 'not_indexed'),
      ragChunkCount: _optionalInt(json, 'rag_chunk_count') ?? 0,
    );
  }

  final String id;
  final String kind;
  final String subjectId;
  final String? chapterId;
  final String? categoryId;
  final String status;
  final int sortOrder;
  final List<AdminContentTranslation> translations;
  final List<ContentDocument> files;
  final String? resourceType;
  final String? term;
  final String? academicYear;
  final String? authorOrSource;
  final bool ragIndexed;
  final String ragStatus;
  final int ragChunkCount;
}

final class AdminContentPage {
  const AdminContentPage({required this.items, required this.nextCursor});

  factory AdminContentPage.fromJson(Map<String, Object?> json) {
    return AdminContentPage(
      items: _objectList(json, 'items')
          .map(AdminEducationalContent.fromJson)
          .toList(growable: false),
      nextCursor: _optionalString(json, 'next_cursor'),
    );
  }

  final List<AdminEducationalContent> items;
  final String? nextCursor;
}

List<Map<String, Object?>> _objectList(
  Map<String, Object?> json,
  String key,
) {
  final value = json[key];
  if (value is! List<Object?>) {
    throw FormatException('Expected "$key" to be a JSON array.');
  }
  return value.map((item) {
    if (item is! Map<String, Object?>) {
      throw FormatException('Expected each "$key" item to be an object.');
    }
    return item;
  }).toList(growable: false);
}

List<Map<String, Object?>> _optionalObjectList(
  Map<String, Object?> json,
  String key,
) {
  final value = json[key];
  if (value == null) {
    return const [];
  }
  if (value is! List<Object?>) {
    throw FormatException('Expected "$key" to be a JSON array.');
  }
  return value.map((item) {
    if (item is! Map<String, Object?>) {
      throw FormatException('Expected each "$key" item to be an object.');
    }
    return item;
  }).toList(growable: false);
}

String _requiredString(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is! String) {
    throw FormatException('Expected "$key" to be a string.');
  }
  return value;
}

String? _optionalString(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value != null && value is! String) {
    throw FormatException('Expected "$key" to be a nullable string.');
  }
  return value as String?;
}

int _requiredInt(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is! int) {
    throw FormatException('Expected "$key" to be an integer.');
  }
  return value;
}

int? _optionalInt(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value != null && value is! int) {
    throw FormatException('Expected "$key" to be a nullable integer.');
  }
  return value as int?;
}

bool _requiredBool(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is! bool) {
    throw FormatException('Expected "$key" to be a boolean.');
  }
  return value;
}

List<String> _requiredStringList(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is! List<Object?> || value.any((item) => item is! String)) {
    throw FormatException('Expected "$key" to be a string array.');
  }
  return value.cast<String>().toList(growable: false);
}
