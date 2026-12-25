final class AssessmentMediaDto {
  const AssessmentMediaDto({
    required this.id,
    required this.originalFilename,
    required this.mimeType,
    required this.sizeBytes,
    required this.width,
    required this.height,
    required this.url,
    required this.createdAt,
  });

  factory AssessmentMediaDto.fromJson(Map<String, Object?> json) {
    return AssessmentMediaDto(
      id: _requiredString(json, 'id'),
      originalFilename: _requiredString(json, 'original_filename'),
      mimeType: _requiredString(json, 'mime_type'),
      sizeBytes: _requiredInt(json, 'size_bytes'),
      width: _requiredInt(json, 'width'),
      height: _requiredInt(json, 'height'),
      url: _requiredString(json, 'url'),
      createdAt: DateTime.parse(_requiredString(json, 'created_at')),
    );
  }

  final String id;
  final String originalFilename;
  final String mimeType;
  final int sizeBytes;
  final int width;
  final int height;
  final String url;
  final DateTime createdAt;
}

final class QuestionGroupTranslationDto {
  const QuestionGroupTranslationDto({
    required this.locale,
    required this.title,
    required this.passageText,
  });

  factory QuestionGroupTranslationDto.fromJson(Map<String, Object?> json) {
    return QuestionGroupTranslationDto(
      locale: _requiredString(json, 'locale'),
      title: _requiredString(json, 'title'),
      passageText: _requiredString(json, 'passage_text'),
    );
  }

  final String locale;
  final String title;
  final String passageText;
}

final class QuestionGroupTranslationInputDto {
  const QuestionGroupTranslationInputDto({
    required this.locale,
    required this.title,
    required this.passageText,
  });

  final String locale;
  final String title;
  final String passageText;

  Map<String, Object?> toJson() => {
        'locale': locale,
        'title': title,
        'passage_text': passageText,
      };
}

final class QuestionGroupDto {
  const QuestionGroupDto({
    required this.id,
    required this.locale,
    required this.title,
    required this.passageText,
    this.imageMediaId,
    this.imageUrl,
  });

  factory QuestionGroupDto.fromJson(Map<String, Object?> json) {
    return QuestionGroupDto(
      id: _requiredString(json, 'id'),
      locale: _requiredString(json, 'locale'),
      title: _requiredString(json, 'title'),
      passageText: _requiredString(json, 'passage_text'),
      imageMediaId: _optionalString(json, 'image_media_id'),
      imageUrl: _optionalString(json, 'image_url'),
    );
  }

  final String id;
  final String locale;
  final String title;
  final String passageText;
  final String? imageMediaId;
  final String? imageUrl;
}

final class AdminQuestionGroupDto {
  const AdminQuestionGroupDto({
    required this.id,
    required this.subjectId,
    required this.chapterId,
    required this.lessonId,
    required this.status,
    this.imageMediaId,
    this.imageUrl,
    required this.translations,
    required this.createdBy,
    this.createdAt,
    this.updatedAt,
  });

  factory AdminQuestionGroupDto.fromJson(Map<String, Object?> json) {
    return AdminQuestionGroupDto(
      id: _requiredString(json, 'id'),
      subjectId: _requiredString(json, 'subject_id'),
      chapterId: _optionalString(json, 'chapter_id'),
      lessonId: _optionalString(json, 'lesson_id'),
      status: _requiredString(json, 'status'),
      imageMediaId: _optionalString(json, 'image_media_id'),
      imageUrl: _optionalString(json, 'image_url'),
      translations: _objectList(json, 'translations')
          .map(QuestionGroupTranslationDto.fromJson)
          .toList(growable: false),
      createdBy: _requiredString(json, 'created_by'),
      createdAt: _optionalDateTime(json, 'created_at'),
      updatedAt: _optionalDateTime(json, 'updated_at'),
    );
  }

  final String id;
  final String subjectId;
  final String? chapterId;
  final String? lessonId;
  final String status;
  final String? imageMediaId;
  final String? imageUrl;
  final List<QuestionGroupTranslationDto> translations;
  final String createdBy;
  final DateTime? createdAt;
  final DateTime? updatedAt;
}

final class AdminQuestionGroupPageDto {
  const AdminQuestionGroupPageDto({
    required this.items,
    required this.nextCursor,
  });

  factory AdminQuestionGroupPageDto.fromJson(Map<String, Object?> json) {
    return AdminQuestionGroupPageDto(
      items: _objectList(json, 'items')
          .map(AdminQuestionGroupDto.fromJson)
          .toList(growable: false),
      nextCursor: _optionalString(json, 'next_cursor'),
    );
  }

  final List<AdminQuestionGroupDto> items;
  final String? nextCursor;
}

final class QuestionGroupMutationInputDto {
  const QuestionGroupMutationInputDto({
    required this.subjectId,
    this.chapterId,
    this.lessonId,
    required this.status,
    this.imageMediaId,
    required this.translations,
  });

  final String subjectId;
  final String? chapterId;
  final String? lessonId;
  final String status;
  final String? imageMediaId;
  final List<QuestionGroupTranslationInputDto> translations;

  Map<String, Object?> toJson() => {
        'subject_id': subjectId,
        'chapter_id': chapterId,
        'lesson_id': lessonId,
        'status': status,
        'image_media_id': imageMediaId,
        'translations': translations.map((item) => item.toJson()).toList(),
      };
}

final class QuestionOptionDto {
  const QuestionOptionDto({
    required this.id,
    required this.key,
    required this.text,
  });

  factory QuestionOptionDto.fromJson(Map<String, Object?> json) {
    return QuestionOptionDto(
      id: _requiredString(json, 'id'),
      key: _requiredString(json, 'key'),
      text: _requiredString(json, 'text'),
    );
  }

  final String id;
  final String key;
  final String text;
}

final class QuestionDto {
  const QuestionDto({
    required this.id,
    required this.revisionId,
    required this.subjectId,
    required this.chapterId,
    required this.lessonId,
    this.groupId,
    this.group,
    required this.locale,
    required this.availableLocales,
    required this.difficulty,
    required this.questionType,
    required this.questionText,
    required this.options,
    required this.marks,
    double? marksExact,
    this.unit,
    this.numericTolerance,
    this.cognitiveLevel,
    this.sourceTag,
    this.examYear,
    this.term,
    this.imageMediaId,
    this.imageUrl,
  }) : marksExact = marksExact ?? marks * 1.0;

  factory QuestionDto.fromJson(Map<String, Object?> json) {
    final exactMarks = _requiredDouble(json, 'marks');
    final rawGroup = _optionalObject(json, 'group');
    return QuestionDto(
      id: _requiredString(json, 'id'),
      revisionId: _requiredString(json, 'revision_id'),
      subjectId: _requiredString(json, 'subject_id'),
      chapterId: _optionalString(json, 'chapter_id'),
      lessonId: _optionalString(json, 'lesson_id'),
      groupId: _optionalString(json, 'group_id'),
      group: rawGroup == null ? null : QuestionGroupDto.fromJson(rawGroup),
      locale: _requiredString(json, 'locale'),
      availableLocales: _requiredStringList(json, 'available_locales'),
      difficulty: _requiredString(json, 'difficulty'),
      questionType: _requiredString(json, 'question_type'),
      questionText: _requiredString(json, 'question_text'),
      options: _objectList(json, 'options')
          .map(QuestionOptionDto.fromJson)
          .toList(growable: false),
      marks: exactMarks.round(),
      marksExact: exactMarks,
      unit: _optionalString(json, 'unit'),
      numericTolerance: _optionalDouble(json, 'numeric_tolerance'),
      cognitiveLevel: _optionalString(json, 'cognitive_level'),
      sourceTag: _optionalString(json, 'source_tag'),
      examYear: _optionalInt(json, 'exam_year'),
      term: _optionalString(json, 'term'),
      imageMediaId: _optionalString(json, 'image_media_id'),
      imageUrl: _optionalString(json, 'image_url'),
    );
  }

  final String id;
  final String revisionId;
  final String subjectId;
  final String? chapterId;
  final String? lessonId;
  final String? groupId;
  final QuestionGroupDto? group;
  final String locale;
  final List<String> availableLocales;
  final String difficulty;
  final String questionType;
  final String questionText;
  final List<QuestionOptionDto> options;
  final int marks;
  final double marksExact;
  final String? unit;
  final double? numericTolerance;
  final String? cognitiveLevel;
  final String? sourceTag;
  final int? examYear;
  final String? term;
  final String? imageMediaId;
  final String? imageUrl;
}

final class QuestionPageDto {
  const QuestionPageDto({required this.items, required this.nextCursor});

  factory QuestionPageDto.fromJson(Map<String, Object?> json) {
    return QuestionPageDto(
      items: _objectList(json, 'items')
          .map(QuestionDto.fromJson)
          .toList(growable: false),
      nextCursor: _optionalString(json, 'next_cursor'),
    );
  }

  final List<QuestionDto> items;
  final String? nextCursor;
}

final class QuestionSubmissionResultDto {
  const QuestionSubmissionResultDto({
    required this.attemptId,
    required this.questionId,
    required this.revisionId,
    required this.isCorrect,
    required this.awardedMarks,
    required this.marks,
    double? awardedMarksExact,
    double? marksExact,
    required this.correctAnswer,
    required this.explanation,
  })  : awardedMarksExact = awardedMarksExact ?? awardedMarks * 1.0,
        marksExact = marksExact ?? marks * 1.0;

  factory QuestionSubmissionResultDto.fromJson(Map<String, Object?> json) {
    final exactAwarded = _requiredDouble(json, 'awarded_marks');
    final exactMarks = _requiredDouble(json, 'marks');
    return QuestionSubmissionResultDto(
      attemptId: _requiredString(json, 'attempt_id'),
      questionId: _requiredString(json, 'question_id'),
      revisionId: _requiredString(json, 'revision_id'),
      isCorrect: _requiredBool(json, 'is_correct'),
      awardedMarks: exactAwarded.round(),
      marks: exactMarks.round(),
      awardedMarksExact: exactAwarded,
      marksExact: exactMarks,
      correctAnswer: _requiredAnswer(json, 'correct_answer'),
      explanation: _requiredString(json, 'explanation'),
    );
  }

  final String attemptId;
  final String questionId;
  final String revisionId;
  final bool isCorrect;
  final int awardedMarks;
  final int marks;
  final double awardedMarksExact;
  final double marksExact;
  final Object correctAnswer;
  final String explanation;
}

final class QuestionTranslationDto {
  const QuestionTranslationDto({
    required this.locale,
    required this.questionText,
    required this.explanation,
  });

  factory QuestionTranslationDto.fromJson(Map<String, Object?> json) {
    return QuestionTranslationDto(
      locale: _requiredString(json, 'locale'),
      questionText: _requiredString(json, 'question_text'),
      explanation: _requiredString(json, 'explanation'),
    );
  }

  final String locale;
  final String questionText;
  final String explanation;
}

final class AdminQuestionOptionDto {
  const AdminQuestionOptionDto({
    required this.id,
    required this.key,
    required this.position,
    required this.translations,
  });

  factory AdminQuestionOptionDto.fromJson(Map<String, Object?> json) {
    return AdminQuestionOptionDto(
      id: _requiredString(json, 'id'),
      key: _requiredString(json, 'key'),
      position: _requiredInt(json, 'position'),
      translations: _objectList(json, 'translations')
          .map(QuestionOptionTranslationDto.fromJson)
          .toList(growable: false),
    );
  }

  final String id;
  final String key;
  final int position;
  final List<QuestionOptionTranslationDto> translations;
}

final class QuestionOptionTranslationDto {
  const QuestionOptionTranslationDto({
    required this.locale,
    required this.text,
  });

  factory QuestionOptionTranslationDto.fromJson(Map<String, Object?> json) {
    return QuestionOptionTranslationDto(
      locale: _requiredString(json, 'locale'),
      text: _requiredString(json, 'text'),
    );
  }

  final String locale;
  final String text;
}

final class AdminQuestionDto {
  const AdminQuestionDto({
    required this.id,
    required this.subjectId,
    required this.chapterId,
    required this.lessonId,
    this.groupId,
    required this.difficulty,
    required this.questionType,
    required this.status,
    required this.currentRevisionId,
    required this.version,
    required this.translations,
    required this.options,
    required this.correctAnswer,
    required this.marks,
    this.unit,
    this.numericTolerance,
    this.partialCreditKeywords = const [],
    this.cognitiveLevel,
    this.sourceTag,
    this.examYear,
    this.term,
    this.imageMediaId,
    this.imageUrl,
    required this.createdBy,
  });

  factory AdminQuestionDto.fromJson(Map<String, Object?> json) {
    return AdminQuestionDto(
      id: _requiredString(json, 'id'),
      subjectId: _requiredString(json, 'subject_id'),
      chapterId: _optionalString(json, 'chapter_id'),
      lessonId: _optionalString(json, 'lesson_id'),
      groupId: _optionalString(json, 'group_id'),
      difficulty: _requiredString(json, 'difficulty'),
      questionType: _requiredString(json, 'question_type'),
      status: _requiredString(json, 'status'),
      currentRevisionId: _requiredString(json, 'current_revision_id'),
      version: _requiredInt(json, 'version'),
      translations: _objectList(json, 'translations')
          .map(QuestionTranslationDto.fromJson)
          .toList(growable: false),
      options: _objectList(json, 'options')
          .map(AdminQuestionOptionDto.fromJson)
          .toList(growable: false),
      correctAnswer: _requiredAnswer(json, 'correct_answer'),
      marks: _requiredDouble(json, 'marks'),
      unit: _optionalString(json, 'unit'),
      numericTolerance: _optionalDouble(json, 'numeric_tolerance'),
      partialCreditKeywords:
          (json['partial_credit_keywords'] as List<Object?>? ?? const [])
              .cast<String>(),
      cognitiveLevel: _optionalString(json, 'cognitive_level'),
      sourceTag: _optionalString(json, 'source_tag'),
      examYear: _optionalInt(json, 'exam_year'),
      term: _optionalString(json, 'term'),
      imageMediaId: _optionalString(json, 'image_media_id'),
      imageUrl: _optionalString(json, 'image_url'),
      createdBy: _requiredString(json, 'created_by'),
    );
  }

  final String id;
  final String subjectId;
  final String? chapterId;
  final String? lessonId;
  final String? groupId;
  final String difficulty;
  final String questionType;
  final String status;
  final String currentRevisionId;
  final int version;
  final List<QuestionTranslationDto> translations;
  final List<AdminQuestionOptionDto> options;
  final Object correctAnswer;
  final double marks;
  final String? unit;
  final double? numericTolerance;
  final List<String> partialCreditKeywords;
  final String? cognitiveLevel;
  final String? sourceTag;
  final int? examYear;
  final String? term;
  final String? imageMediaId;
  final String? imageUrl;
  final String createdBy;
}

final class AdminQuestionPageDto {
  const AdminQuestionPageDto({required this.items, required this.nextCursor});

  factory AdminQuestionPageDto.fromJson(Map<String, Object?> json) {
    return AdminQuestionPageDto(
      items: _objectList(json, 'items')
          .map(AdminQuestionDto.fromJson)
          .toList(growable: false),
      nextCursor: _optionalString(json, 'next_cursor'),
    );
  }

  final List<AdminQuestionDto> items;
  final String? nextCursor;
}

final class QuestionTranslationInputDto {
  const QuestionTranslationInputDto({
    required this.locale,
    required this.questionText,
    required this.explanation,
  });

  final String locale;
  final String questionText;
  final String explanation;

  Map<String, Object?> toJson() => {
        'locale': locale,
        'question_text': questionText,
        'explanation': explanation,
      };
}

final class QuestionOptionTranslationInputDto {
  const QuestionOptionTranslationInputDto({
    required this.locale,
    required this.text,
  });

  final String locale;
  final String text;

  Map<String, Object?> toJson() => {'locale': locale, 'text': text};
}

final class QuestionOptionInputDto {
  const QuestionOptionInputDto({
    required this.key,
    required this.translations,
  });

  final String key;
  final List<QuestionOptionTranslationInputDto> translations;

  Map<String, Object?> toJson() => {
        'key': key,
        'translations': translations.map((item) => item.toJson()).toList(),
      };
}

final class QuestionMutationInputDto {
  const QuestionMutationInputDto({
    required this.subjectId,
    required this.chapterId,
    required this.lessonId,
    this.groupId,
    required this.difficulty,
    required this.questionType,
    required this.translations,
    required this.options,
    required this.correctAnswer,
    required this.marks,
    this.unit,
    this.numericTolerance,
    this.partialCreditKeywords = const [],
    this.cognitiveLevel,
    this.sourceTag,
    this.examYear,
    this.term,
    this.imageMediaId,
    required this.status,
  });

  final String subjectId;
  final String? chapterId;
  final String? lessonId;
  final String? groupId;
  final String difficulty;
  final String questionType;
  final List<QuestionTranslationInputDto> translations;
  final List<QuestionOptionInputDto> options;
  final Object correctAnswer;
  final double marks;
  final String? unit;
  final double? numericTolerance;
  final List<String> partialCreditKeywords;
  final String? cognitiveLevel;
  final String? sourceTag;
  final int? examYear;
  final String? term;
  final String? imageMediaId;
  final String status;

  Map<String, Object?> toJson() => {
        'subject_id': subjectId,
        'chapter_id': chapterId,
        'lesson_id': lessonId,
        'group_id': groupId,
        'difficulty': difficulty,
        'question_type': questionType,
        'translations': translations.map((item) => item.toJson()).toList(),
        'options': options.map((item) => item.toJson()).toList(),
        'correct_answer': correctAnswer,
        'marks': marks,
        'unit': unit,
        'numeric_tolerance': numericTolerance,
        'partial_credit_keywords': partialCreditKeywords,
        'cognitive_level': cognitiveLevel,
        'source_tag': sourceTag,
        'exam_year': examYear,
        'term': term,
        'image_media_id': imageMediaId,
        'status': status,
      };
}

final class QuestionImportResultDto {
  const QuestionImportResultDto({
    required this.createdCount,
    required this.questions,
  });

  factory QuestionImportResultDto.fromJson(Map<String, Object?> json) {
    return QuestionImportResultDto(
      createdCount: _requiredInt(json, 'created_count'),
      questions: _objectList(json, 'questions')
          .map(AdminQuestionDto.fromJson)
          .toList(growable: false),
    );
  }

  final int createdCount;
  final List<AdminQuestionDto> questions;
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
  if (value == null) return null;
  if (value is! String) {
    throw FormatException('Expected "$key" to be a string or null.');
  }
  return value;
}

DateTime? _optionalDateTime(Map<String, Object?> json, String key) {
  final value = _optionalString(json, key);
  return value == null ? null : DateTime.parse(value);
}

int _requiredInt(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is! int) throw FormatException('Expected "$key" to be an integer.');
  return value;
}

int? _optionalInt(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value == null) return null;
  if (value is! int) {
    throw FormatException('Expected "$key" to be an integer or null.');
  }
  return value;
}

double _requiredDouble(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is! num) throw FormatException('Expected "$key" to be a number.');
  return value.toDouble();
}

double? _optionalDouble(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value == null) return null;
  if (value is! num) {
    throw FormatException('Expected "$key" to be a number or null.');
  }
  return value.toDouble();
}

bool _requiredBool(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is! bool) throw FormatException('Expected "$key" to be a boolean.');
  return value;
}

Object _requiredAnswer(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is bool || value is num || value is String) return value as Object;
  if (value is List<Object?> && value.every((item) => item is String)) {
    return value.cast<String>();
  }
  throw FormatException('Expected "$key" to be an answer value.');
}

List<String> _requiredStringList(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is! List<Object?> || value.any((item) => item is! String)) {
    throw FormatException('Expected "$key" to be a string array.');
  }
  return value.cast<String>();
}

Map<String, Object?>? _optionalObject(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value == null) return null;
  if (value is! Map<String, Object?>) {
    throw FormatException('Expected "$key" to be an object or null.');
  }
  return value;
}

List<Map<String, Object?>> _objectList(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is! List<Object?>) {
    throw FormatException('Expected "$key" to be an object array.');
  }
  return value.map((item) {
    if (item is! Map<String, Object?>) {
      throw FormatException('Expected each "$key" item to be an object.');
    }
    return item;
  }).toList(growable: false);
}
