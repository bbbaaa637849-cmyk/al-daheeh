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
    required this.locale,
    required this.availableLocales,
    required this.difficulty,
    required this.questionType,
    required this.questionText,
    required this.options,
    required this.marks,
    this.unit,
  });

  factory QuestionDto.fromJson(Map<String, Object?> json) {
    return QuestionDto(
      id: _requiredString(json, 'id'),
      revisionId: _requiredString(json, 'revision_id'),
      subjectId: _requiredString(json, 'subject_id'),
      chapterId: _optionalString(json, 'chapter_id'),
      lessonId: _optionalString(json, 'lesson_id'),
      locale: _requiredString(json, 'locale'),
      availableLocales: _requiredStringList(json, 'available_locales'),
      difficulty: _requiredString(json, 'difficulty'),
      questionType: _requiredString(json, 'question_type'),
      questionText: _requiredString(json, 'question_text'),
      options: _objectList(json, 'options')
          .map(QuestionOptionDto.fromJson)
          .toList(growable: false),
      marks: _requiredInt(json, 'marks'),
      unit: _optionalString(json, 'unit'),
    );
  }

  final String id;
  final String revisionId;
  final String subjectId;
  final String? chapterId;
  final String? lessonId;
  final String locale;
  final List<String> availableLocales;
  final String difficulty;
  final String questionType;
  final String questionText;
  final List<QuestionOptionDto> options;
  final int marks;
  final String? unit;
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
    required this.correctAnswer,
    required this.explanation,
  });

  factory QuestionSubmissionResultDto.fromJson(Map<String, Object?> json) {
    return QuestionSubmissionResultDto(
      attemptId: _requiredString(json, 'attempt_id'),
      questionId: _requiredString(json, 'question_id'),
      revisionId: _requiredString(json, 'revision_id'),
      isCorrect: _requiredBool(json, 'is_correct'),
      awardedMarks: _requiredInt(json, 'awarded_marks'),
      marks: _requiredInt(json, 'marks'),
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
    this.partialCreditKeywords = const [],
    required this.createdBy,
  });

  factory AdminQuestionDto.fromJson(Map<String, Object?> json) {
    return AdminQuestionDto(
      id: _requiredString(json, 'id'),
      subjectId: _requiredString(json, 'subject_id'),
      chapterId: _optionalString(json, 'chapter_id'),
      lessonId: _optionalString(json, 'lesson_id'),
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
      marks: _requiredInt(json, 'marks'),
      unit: _optionalString(json, 'unit'),
      partialCreditKeywords:
          (json['partial_credit_keywords'] as List<Object?>? ?? const [])
              .cast<String>(),
      createdBy: _requiredString(json, 'created_by'),
    );
  }

  final String id;
  final String subjectId;
  final String? chapterId;
  final String? lessonId;
  final String difficulty;
  final String questionType;
  final String status;
  final String currentRevisionId;
  final int version;
  final List<QuestionTranslationDto> translations;
  final List<AdminQuestionOptionDto> options;
  final Object correctAnswer;
  final int marks;
  final String? unit;
  final List<String> partialCreditKeywords;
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
    required this.difficulty,
    required this.questionType,
    required this.translations,
    required this.options,
    required this.correctAnswer,
    required this.marks,
    this.unit,
    this.partialCreditKeywords = const [],
    required this.status,
  });

  final String subjectId;
  final String? chapterId;
  final String? lessonId;
  final String difficulty;
  final String questionType;
  final List<QuestionTranslationInputDto> translations;
  final List<QuestionOptionInputDto> options;
  final Object correctAnswer;
  final int marks;
  final String? unit;
  final List<String> partialCreditKeywords;
  final String status;

  Map<String, Object?> toJson() => {
        'subject_id': subjectId,
        'chapter_id': chapterId,
        'lesson_id': lessonId,
        'difficulty': difficulty,
        'question_type': questionType,
        'translations': translations.map((item) => item.toJson()).toList(),
        'options': options.map((item) => item.toJson()).toList(),
        'correct_answer': correctAnswer,
        'marks': marks,
        'unit': unit,
        'partial_credit_keywords': partialCreditKeywords,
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

int _requiredInt(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is! int) throw FormatException('Expected "$key" to be an integer.');
  return value;
}

bool _requiredBool(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is! bool) throw FormatException('Expected "$key" to be a boolean.');
  return value;
}

Object _requiredAnswer(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is bool || value is num || value is String) return value as Object;
  throw FormatException('Expected "$key" to be an answer value.');
}

List<String> _requiredStringList(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is! List<Object?> || value.any((item) => item is! String)) {
    throw FormatException('Expected "$key" to be a string array.');
  }
  return value.cast<String>();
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
