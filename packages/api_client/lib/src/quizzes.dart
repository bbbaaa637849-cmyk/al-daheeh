import 'questions.dart';

final class QuizDto {
  const QuizDto({
    required this.id,
    required this.revisionId,
    required this.subjectId,
    required this.chapterId,
    required this.locale,
    required this.availableLocales,
    required this.title,
    required this.description,
    required this.timeLimitMinutes,
    required this.numberOfQuestions,
    required this.randomizeQuestions,
    required this.randomizeOptions,
    required this.passingScorePercentage,
    this.startsAt,
    this.latestSubmittedAttemptId,
    this.latestSubmittedPercentage,
  });

  factory QuizDto.fromJson(Map<String, Object?> json) => QuizDto(
        id: _string(json, 'id'),
        revisionId: _string(json, 'revision_id'),
        subjectId: _string(json, 'subject_id'),
        chapterId: _nullableString(json, 'chapter_id'),
        locale: _string(json, 'locale'),
        availableLocales: _stringList(json, 'available_locales'),
        title: _string(json, 'title'),
        description: _string(json, 'description'),
        timeLimitMinutes: _integer(json, 'time_limit_minutes'),
        numberOfQuestions: _integer(json, 'number_of_questions'),
        randomizeQuestions: _boolean(json, 'randomize_questions'),
        randomizeOptions: _boolean(json, 'randomize_options'),
        passingScorePercentage: _integer(json, 'passing_score_percentage'),
        startsAt: _nullableString(json, 'starts_at') == null
            ? null
            : DateTime.parse(_string(json, 'starts_at')),
        latestSubmittedAttemptId:
            _nullableString(json, 'latest_submitted_attempt_id'),
        latestSubmittedPercentage:
            (json['latest_submitted_percentage'] as num?)?.toDouble(),
      );

  final String id;
  final String revisionId;
  final String subjectId;
  final String? chapterId;
  final String locale;
  final List<String> availableLocales;
  final String title;
  final String description;
  final int timeLimitMinutes;
  final int numberOfQuestions;
  final bool randomizeQuestions;
  final bool randomizeOptions;
  final int passingScorePercentage;
  final DateTime? startsAt;
  final String? latestSubmittedAttemptId;
  final double? latestSubmittedPercentage;
}

final class QuizPageDto {
  const QuizPageDto({required this.items, required this.nextCursor});

  factory QuizPageDto.fromJson(Map<String, Object?> json) => QuizPageDto(
        items: _objects(json, 'items')
            .map(QuizDto.fromJson)
            .toList(growable: false),
        nextCursor: _nullableString(json, 'next_cursor'),
      );

  final List<QuizDto> items;
  final String? nextCursor;
}

final class QuizAttemptQuestionDto {
  const QuizAttemptQuestionDto({
    required this.attemptQuestionId,
    required this.questionId,
    required this.revisionId,
    required this.position,
    required this.subjectId,
    required this.chapterId,
    required this.lessonId,
    required this.difficulty,
    required this.questionType,
    required this.questionText,
    required this.options,
    required this.marks,
    required this.savedAnswer,
  });

  factory QuizAttemptQuestionDto.fromJson(Map<String, Object?> json) =>
      QuizAttemptQuestionDto(
        attemptQuestionId: _string(json, 'attempt_question_id'),
        questionId: _string(json, 'question_id'),
        revisionId: _string(json, 'revision_id'),
        position: _integer(json, 'position'),
        subjectId: _string(json, 'subject_id'),
        chapterId: _nullableString(json, 'chapter_id'),
        lessonId: _nullableString(json, 'lesson_id'),
        difficulty: _string(json, 'difficulty'),
        questionType: _string(json, 'question_type'),
        questionText: _string(json, 'question_text'),
        options: _objects(json, 'options')
            .map(QuestionOptionDto.fromJson)
            .toList(growable: false),
        marks: _integer(json, 'marks'),
        savedAnswer: _nullableAnswer(json, 'saved_answer'),
      );

  final String attemptQuestionId;
  final String questionId;
  final String revisionId;
  final int position;
  final String subjectId;
  final String? chapterId;
  final String? lessonId;
  final String difficulty;
  final String questionType;
  final String questionText;
  final List<QuestionOptionDto> options;
  final int marks;
  final Object? savedAnswer;
}

sealed class QuizAttemptDto {
  const QuizAttemptDto({
    required this.id,
    required this.quizId,
    required this.quizRevisionId,
    required this.title,
    required this.startedAt,
    required this.deadlineAt,
  });

  factory QuizAttemptDto.fromJson(Map<String, Object?> json) {
    return switch (_string(json, 'status')) {
      'active' => ActiveQuizAttemptDto.fromJson(json),
      'submitted' => SubmittedQuizAttemptDto.fromJson(json),
      final status =>
        throw FormatException('Unknown quiz attempt status "$status".'),
    };
  }

  final String id;
  final String quizId;
  final String quizRevisionId;
  final String title;
  final DateTime startedAt;
  final DateTime deadlineAt;
}

final class ActiveQuizAttemptDto extends QuizAttemptDto {
  const ActiveQuizAttemptDto({
    required super.id,
    required super.quizId,
    required super.quizRevisionId,
    required super.title,
    required super.startedAt,
    required super.deadlineAt,
    required this.remainingSeconds,
    required this.answeredQuestions,
    required this.questions,
  });

  factory ActiveQuizAttemptDto.fromJson(Map<String, Object?> json) =>
      ActiveQuizAttemptDto(
        id: _string(json, 'id'),
        quizId: _string(json, 'quiz_id'),
        quizRevisionId: _string(json, 'quiz_revision_id'),
        title: _string(json, 'title'),
        startedAt: _dateTime(json, 'started_at'),
        deadlineAt: _dateTime(json, 'deadline_at'),
        remainingSeconds: _integer(json, 'remaining_seconds'),
        answeredQuestions: _integer(json, 'answered_questions'),
        questions: _objects(json, 'questions')
            .map(QuizAttemptQuestionDto.fromJson)
            .toList(growable: false),
      );

  final int remainingSeconds;
  final int answeredQuestions;
  final List<QuizAttemptQuestionDto> questions;
}

final class WeakTopicDto {
  const WeakTopicDto({
    required this.topicType,
    required this.subjectId,
    required this.chapterId,
    required this.lessonId,
    required this.label,
    required this.wrongAnswers,
    required this.unansweredQuestions,
    required this.lostMarks,
  });

  factory WeakTopicDto.fromJson(Map<String, Object?> json) => WeakTopicDto(
        topicType: _string(json, 'topic_type'),
        subjectId: _string(json, 'subject_id'),
        chapterId: _nullableString(json, 'chapter_id'),
        lessonId: _nullableString(json, 'lesson_id'),
        label: _string(json, 'label'),
        wrongAnswers: _integer(json, 'wrong_answers'),
        unansweredQuestions: _integer(json, 'unanswered_questions'),
        lostMarks: _integer(json, 'lost_marks'),
      );

  final String topicType;
  final String subjectId;
  final String? chapterId;
  final String? lessonId;
  final String label;
  final int wrongAnswers;
  final int unansweredQuestions;
  final int lostMarks;
}

final class QuizResultDto {
  const QuizResultDto({
    required this.score,
    required this.maxScore,
    required this.percentage,
    required this.passingScorePercentage,
    required this.passed,
    required this.timeSpentSeconds,
    required this.correctAnswers,
    required this.wrongAnswers,
    required this.unansweredQuestions,
    required this.weakTopics,
  });

  factory QuizResultDto.fromJson(Map<String, Object?> json) => QuizResultDto(
        score: _integer(json, 'score'),
        maxScore: _integer(json, 'max_score'),
        percentage: _number(json, 'percentage').toDouble(),
        passingScorePercentage: _integer(json, 'passing_score_percentage'),
        passed: _boolean(json, 'passed'),
        timeSpentSeconds: _integer(json, 'time_spent_seconds'),
        correctAnswers: _integer(json, 'correct_answers'),
        wrongAnswers: _integer(json, 'wrong_answers'),
        unansweredQuestions: _integer(json, 'unanswered_questions'),
        weakTopics: _objects(json, 'weak_topics')
            .map(WeakTopicDto.fromJson)
            .toList(growable: false),
      );

  final int score;
  final int maxScore;
  final double percentage;
  final int passingScorePercentage;
  final bool passed;
  final int timeSpentSeconds;
  final int correctAnswers;
  final int wrongAnswers;
  final int unansweredQuestions;
  final List<WeakTopicDto> weakTopics;
}

final class QuizReviewItemDto {
  const QuizReviewItemDto({
    required this.attemptQuestionId,
    required this.questionId,
    required this.position,
    required this.questionType,
    required this.questionText,
    required this.options,
    required this.submittedAnswer,
    required this.correctAnswer,
    required this.isCorrect,
    required this.awardedMarks,
    required this.marks,
    required this.explanation,
  });

  factory QuizReviewItemDto.fromJson(Map<String, Object?> json) =>
      QuizReviewItemDto(
        attemptQuestionId: _string(json, 'attempt_question_id'),
        questionId: _string(json, 'question_id'),
        position: _integer(json, 'position'),
        questionType: _string(json, 'question_type'),
        questionText: _string(json, 'question_text'),
        options: _objects(json, 'options')
            .map(QuestionOptionDto.fromJson)
            .toList(growable: false),
        submittedAnswer: _nullableAnswer(json, 'submitted_answer'),
        correctAnswer: _answer(json, 'correct_answer'),
        isCorrect: _boolean(json, 'is_correct'),
        awardedMarks: _integer(json, 'awarded_marks'),
        marks: _integer(json, 'marks'),
        explanation: _string(json, 'explanation'),
      );

  final String attemptQuestionId;
  final String questionId;
  final int position;
  final String questionType;
  final String questionText;
  final List<QuestionOptionDto> options;
  final Object? submittedAnswer;
  final Object correctAnswer;
  final bool isCorrect;
  final int awardedMarks;
  final int marks;
  final String explanation;
}

final class SubmittedQuizAttemptDto extends QuizAttemptDto {
  const SubmittedQuizAttemptDto({
    required super.id,
    required super.quizId,
    required super.quizRevisionId,
    required super.title,
    required super.startedAt,
    required super.deadlineAt,
    required this.submittedAt,
    required this.result,
    required this.review,
  });

  factory SubmittedQuizAttemptDto.fromJson(Map<String, Object?> json) =>
      SubmittedQuizAttemptDto(
        id: _string(json, 'id'),
        quizId: _string(json, 'quiz_id'),
        quizRevisionId: _string(json, 'quiz_revision_id'),
        title: _string(json, 'title'),
        startedAt: _dateTime(json, 'started_at'),
        deadlineAt: _dateTime(json, 'deadline_at'),
        submittedAt: _dateTime(json, 'submitted_at'),
        result: QuizResultDto.fromJson(_object(json, 'result')),
        review: _objects(json, 'review')
            .map(QuizReviewItemDto.fromJson)
            .toList(growable: false),
      );

  final DateTime submittedAt;
  final QuizResultDto result;
  final List<QuizReviewItemDto> review;
}

final class QuizAnswerReceiptDto {
  const QuizAnswerReceiptDto({
    required this.attemptQuestionId,
    required this.savedAt,
  });

  factory QuizAnswerReceiptDto.fromJson(Map<String, Object?> json) =>
      QuizAnswerReceiptDto(
        attemptQuestionId: _string(json, 'attempt_question_id'),
        savedAt: _dateTime(json, 'saved_at'),
      );

  final String attemptQuestionId;
  final DateTime savedAt;
}

final class QuizTranslationDto {
  const QuizTranslationDto({
    required this.locale,
    required this.title,
    required this.description,
  });

  factory QuizTranslationDto.fromJson(Map<String, Object?> json) =>
      QuizTranslationDto(
        locale: _string(json, 'locale'),
        title: _string(json, 'title'),
        description: _string(json, 'description'),
      );

  final String locale;
  final String title;
  final String description;
}

final class QuizTranslationInputDto {
  const QuizTranslationInputDto({
    required this.locale,
    required this.title,
    this.description = '',
  });

  final String locale;
  final String title;
  final String description;

  Map<String, Object?> toJson() => {
        'locale': locale,
        'title': title,
        'description': description,
      };
}

final class QuizMutationInputDto {
  const QuizMutationInputDto({
    required this.subjectId,
    required this.chapterId,
    required this.translations,
    required this.timeLimitMinutes,
    required this.numberOfQuestions,
    required this.randomizeQuestions,
    required this.randomizeOptions,
    required this.passingScorePercentage,
    this.startsAt,
    required this.questionIds,
    required this.status,
  });

  final String subjectId;
  final String? chapterId;
  final List<QuizTranslationInputDto> translations;
  final int timeLimitMinutes;
  final int numberOfQuestions;
  final bool randomizeQuestions;
  final bool randomizeOptions;
  final int passingScorePercentage;
  final DateTime? startsAt;
  final List<String> questionIds;
  final String status;

  Map<String, Object?> toJson() => {
        'subject_id': subjectId,
        'chapter_id': chapterId,
        'translations': translations.map((item) => item.toJson()).toList(),
        'time_limit_minutes': timeLimitMinutes,
        'number_of_questions': numberOfQuestions,
        'randomize_questions': randomizeQuestions,
        'randomize_options': randomizeOptions,
        'passing_score_percentage': passingScorePercentage,
        'starts_at': startsAt?.toUtc().toIso8601String(),
        'question_ids': questionIds,
        'status': status,
      };
}

final class AdminQuizQuestionDto {
  const AdminQuizQuestionDto({
    required this.questionId,
    required this.questionRevisionId,
    required this.position,
    required this.marks,
  });

  factory AdminQuizQuestionDto.fromJson(Map<String, Object?> json) =>
      AdminQuizQuestionDto(
        questionId: _string(json, 'question_id'),
        questionRevisionId: _string(json, 'question_revision_id'),
        position: _integer(json, 'position'),
        marks: _integer(json, 'marks'),
      );

  final String questionId;
  final String questionRevisionId;
  final int position;
  final int marks;
}

final class AdminQuizDto {
  const AdminQuizDto({
    required this.id,
    required this.currentRevisionId,
    required this.version,
    required this.subjectId,
    required this.chapterId,
    required this.status,
    required this.translations,
    required this.timeLimitMinutes,
    required this.numberOfQuestions,
    required this.randomizeQuestions,
    required this.randomizeOptions,
    required this.passingScorePercentage,
    this.startsAt,
    required this.questions,
  });

  factory AdminQuizDto.fromJson(Map<String, Object?> json) => AdminQuizDto(
        id: _string(json, 'id'),
        currentRevisionId: _string(json, 'current_revision_id'),
        version: _integer(json, 'version'),
        subjectId: _string(json, 'subject_id'),
        chapterId: _nullableString(json, 'chapter_id'),
        status: _string(json, 'status'),
        translations: _objects(json, 'translations')
            .map(QuizTranslationDto.fromJson)
            .toList(growable: false),
        timeLimitMinutes: _integer(json, 'time_limit_minutes'),
        numberOfQuestions: _integer(json, 'number_of_questions'),
        randomizeQuestions: _boolean(json, 'randomize_questions'),
        randomizeOptions: _boolean(json, 'randomize_options'),
        passingScorePercentage: _integer(json, 'passing_score_percentage'),
        startsAt: _nullableString(json, 'starts_at') == null
            ? null
            : DateTime.parse(_string(json, 'starts_at')),
        questions: _objects(json, 'questions')
            .map(AdminQuizQuestionDto.fromJson)
            .toList(growable: false),
      );

  final String id;
  final String currentRevisionId;
  final int version;
  final String subjectId;
  final String? chapterId;
  final String status;
  final List<QuizTranslationDto> translations;
  final int timeLimitMinutes;
  final int numberOfQuestions;
  final bool randomizeQuestions;
  final bool randomizeOptions;
  final int passingScorePercentage;
  final DateTime? startsAt;
  final List<AdminQuizQuestionDto> questions;
}

final class AdminQuizPageDto {
  const AdminQuizPageDto({required this.items, required this.nextCursor});

  factory AdminQuizPageDto.fromJson(Map<String, Object?> json) =>
      AdminQuizPageDto(
        items: _objects(json, 'items')
            .map(AdminQuizDto.fromJson)
            .toList(growable: false),
        nextCursor: _nullableString(json, 'next_cursor'),
      );

  final List<AdminQuizDto> items;
  final String? nextCursor;
}

String _string(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is! String) {
    throw FormatException('Expected "$key" to be a string.');
  }
  return value;
}

String? _nullableString(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value == null) return null;
  if (value is! String) {
    throw FormatException('Expected "$key" to be a string or null.');
  }
  return value;
}

int _integer(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is! int) throw FormatException('Expected "$key" to be an integer.');
  return value;
}

num _number(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is! num) throw FormatException('Expected "$key" to be a number.');
  return value;
}

bool _boolean(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is! bool) throw FormatException('Expected "$key" to be a boolean.');
  return value;
}

DateTime _dateTime(Map<String, Object?> json, String key) {
  final value = _string(json, key);
  return DateTime.parse(value);
}

Object _answer(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is bool || value is num || value is String) return value as Object;
  throw FormatException('Expected "$key" to be an answer value.');
}

Object? _nullableAnswer(Map<String, Object?> json, String key) {
  if (json[key] == null) return null;
  return _answer(json, key);
}

List<String> _stringList(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is! List<Object?> || value.any((item) => item is! String)) {
    throw FormatException('Expected "$key" to be a string array.');
  }
  return value.cast<String>();
}

Map<String, Object?> _object(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is! Map<String, Object?>) {
    throw FormatException('Expected "$key" to be an object.');
  }
  return value;
}

List<Map<String, Object?>> _objects(Map<String, Object?> json, String key) {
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
