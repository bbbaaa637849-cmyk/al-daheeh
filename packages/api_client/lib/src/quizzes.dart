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
    this.endsAt,
    this.maxAttempts,
    this.reviewPolicy = 'immediate',
    this.assessmentKind = 'lesson_quiz',
    this.term,
    this.academicYear,
    this.gradeLevelId,
    this.educationTrack,
    this.stream,
    this.attemptsUsed = 0,
    this.remainingAttempts,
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
        endsAt: _nullableString(json, 'ends_at') == null
            ? null
            : DateTime.parse(_string(json, 'ends_at')),
        maxAttempts: _nullableInteger(json, 'max_attempts'),
        reviewPolicy: _nullableString(json, 'review_policy') ?? 'immediate',
        assessmentKind:
            _nullableString(json, 'assessment_kind') ?? 'lesson_quiz',
        term: _nullableString(json, 'term'),
        academicYear: _nullableString(json, 'academic_year'),
        gradeLevelId: _nullableString(json, 'grade_level_id'),
        educationTrack: _nullableString(json, 'education_track'),
        stream: _nullableString(json, 'stream'),
        attemptsUsed: _nullableInteger(json, 'attempts_used') ?? 0,
        remainingAttempts: _nullableInteger(json, 'remaining_attempts'),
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
  final DateTime? endsAt;
  final int? maxAttempts;
  final String reviewPolicy;
  final String assessmentKind;
  final String? term;
  final String? academicYear;
  final String? gradeLevelId;
  final String? educationTrack;
  final String? stream;
  final int attemptsUsed;
  final int? remainingAttempts;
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
    this.groupId,
    this.group,
    required this.difficulty,
    required this.questionType,
    required this.questionText,
    required this.options,
    required this.marks,
    double? marksExact,
    this.unit,
    this.imageMediaId,
    this.imageUrl,
    required this.savedAnswer,
  }) : marksExact = marksExact ?? marks * 1.0;

  factory QuizAttemptQuestionDto.fromJson(Map<String, Object?> json) {
    final exactMarks = _number(json, 'marks').toDouble();
    final rawGroup = _nullableObject(json, 'group');
    return QuizAttemptQuestionDto(
      attemptQuestionId: _string(json, 'attempt_question_id'),
      questionId: _string(json, 'question_id'),
      revisionId: _string(json, 'revision_id'),
      position: _integer(json, 'position'),
      subjectId: _string(json, 'subject_id'),
      chapterId: _nullableString(json, 'chapter_id'),
      lessonId: _nullableString(json, 'lesson_id'),
      groupId: _nullableString(json, 'group_id'),
      group: rawGroup == null ? null : QuestionGroupDto.fromJson(rawGroup),
      difficulty: _string(json, 'difficulty'),
      questionType: _string(json, 'question_type'),
      questionText: _string(json, 'question_text'),
      options: _objects(json, 'options')
          .map(QuestionOptionDto.fromJson)
          .toList(growable: false),
      marks: exactMarks.round(),
      marksExact: exactMarks,
      unit: _nullableString(json, 'unit'),
      imageMediaId: _nullableString(json, 'image_media_id'),
      imageUrl: _nullableString(json, 'image_url'),
      savedAnswer: _nullableAnswer(json, 'saved_answer'),
    );
  }

  final String attemptQuestionId;
  final String questionId;
  final String revisionId;
  final int position;
  final String subjectId;
  final String? chapterId;
  final String? lessonId;
  final String? groupId;
  final QuestionGroupDto? group;
  final String difficulty;
  final String questionType;
  final String questionText;
  final List<QuestionOptionDto> options;
  final int marks;
  final double marksExact;
  final String? unit;
  final String? imageMediaId;
  final String? imageUrl;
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
    double? lostMarksExact,
  }) : lostMarksExact = lostMarksExact ?? lostMarks * 1.0;

  factory WeakTopicDto.fromJson(Map<String, Object?> json) {
    final exactLost = _number(json, 'lost_marks').toDouble();
    return WeakTopicDto(
      topicType: _string(json, 'topic_type'),
      subjectId: _string(json, 'subject_id'),
      chapterId: _nullableString(json, 'chapter_id'),
      lessonId: _nullableString(json, 'lesson_id'),
      label: _string(json, 'label'),
      wrongAnswers: _integer(json, 'wrong_answers'),
      unansweredQuestions: _integer(json, 'unanswered_questions'),
      lostMarks: exactLost.round(),
      lostMarksExact: exactLost,
    );
  }

  final String topicType;
  final String subjectId;
  final String? chapterId;
  final String? lessonId;
  final String label;
  final int wrongAnswers;
  final int unansweredQuestions;
  final int lostMarks;
  final double lostMarksExact;
}

final class QuizResultDto {
  const QuizResultDto({
    required this.score,
    required this.maxScore,
    double? scoreExact,
    double? maxScoreExact,
    required this.percentage,
    required this.passingScorePercentage,
    required this.passed,
    required this.timeSpentSeconds,
    required this.correctAnswers,
    required this.wrongAnswers,
    required this.unansweredQuestions,
    required this.weakTopics,
  })  : scoreExact = scoreExact ?? score * 1.0,
        maxScoreExact = maxScoreExact ?? maxScore * 1.0;

  factory QuizResultDto.fromJson(Map<String, Object?> json) {
    final exactScore = _number(json, 'score').toDouble();
    final exactMax = _number(json, 'max_score').toDouble();
    return QuizResultDto(
      score: exactScore.round(),
      maxScore: exactMax.round(),
      scoreExact: exactScore,
      maxScoreExact: exactMax,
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
  }

  final int score;
  final int maxScore;
  final double scoreExact;
  final double maxScoreExact;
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
    this.groupId,
    this.group,
    required this.questionType,
    required this.questionText,
    required this.options,
    required this.submittedAnswer,
    required this.correctAnswer,
    required this.isCorrect,
    required this.awardedMarks,
    required this.marks,
    double? awardedMarksExact,
    double? marksExact,
    required this.explanation,
    this.imageMediaId,
    this.imageUrl,
  })  : awardedMarksExact = awardedMarksExact ?? awardedMarks * 1.0,
        marksExact = marksExact ?? marks * 1.0;

  factory QuizReviewItemDto.fromJson(Map<String, Object?> json) {
    final exactAwarded = _number(json, 'awarded_marks').toDouble();
    final exactMarks = _number(json, 'marks').toDouble();
    final rawGroup = _nullableObject(json, 'group');
    return QuizReviewItemDto(
      attemptQuestionId: _string(json, 'attempt_question_id'),
      questionId: _string(json, 'question_id'),
      position: _integer(json, 'position'),
      groupId: _nullableString(json, 'group_id'),
      group: rawGroup == null ? null : QuestionGroupDto.fromJson(rawGroup),
      questionType: _string(json, 'question_type'),
      questionText: _string(json, 'question_text'),
      options: _objects(json, 'options')
          .map(QuestionOptionDto.fromJson)
          .toList(growable: false),
      submittedAnswer: _nullableAnswer(json, 'submitted_answer'),
      correctAnswer: _answer(json, 'correct_answer'),
      isCorrect: _boolean(json, 'is_correct'),
      awardedMarks: exactAwarded.round(),
      marks: exactMarks.round(),
      awardedMarksExact: exactAwarded,
      marksExact: exactMarks,
      explanation: _string(json, 'explanation'),
      imageMediaId: _nullableString(json, 'image_media_id'),
      imageUrl: _nullableString(json, 'image_url'),
    );
  }

  final String attemptQuestionId;
  final String questionId;
  final int position;
  final String? groupId;
  final QuestionGroupDto? group;
  final String questionType;
  final String questionText;
  final List<QuestionOptionDto> options;
  final Object? submittedAnswer;
  final Object correctAnswer;
  final bool isCorrect;
  final int awardedMarks;
  final int marks;
  final double awardedMarksExact;
  final double marksExact;
  final String explanation;
  final String? imageMediaId;
  final String? imageUrl;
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
    this.reviewPolicy = 'immediate',
    this.reviewAvailable = true,
    this.reviewAvailableAt,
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
        reviewPolicy: _nullableString(json, 'review_policy') ?? 'immediate',
        reviewAvailable: _nullableBoolean(json, 'review_available') ?? true,
        reviewAvailableAt: _nullableString(json, 'review_available_at') == null
            ? null
            : DateTime.parse(_string(json, 'review_available_at')),
      );

  final DateTime submittedAt;
  final QuizResultDto result;
  final List<QuizReviewItemDto> review;
  final String reviewPolicy;
  final bool reviewAvailable;
  final DateTime? reviewAvailableAt;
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
    this.endsAt,
    this.maxAttempts,
    this.reviewPolicy = 'immediate',
    this.assessmentKind = 'lesson_quiz',
    this.term,
    this.academicYear,
    this.gradeLevelId,
    this.educationTrack,
    this.stream,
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
  final DateTime? endsAt;
  final int? maxAttempts;
  final String reviewPolicy;
  final String assessmentKind;
  final String? term;
  final String? academicYear;
  final String? gradeLevelId;
  final String? educationTrack;
  final String? stream;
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
        'ends_at': endsAt?.toUtc().toIso8601String(),
        'max_attempts': maxAttempts,
        'review_policy': reviewPolicy,
        'assessment_kind': assessmentKind,
        'term': term,
        'academic_year': academicYear,
        'grade_level_id': gradeLevelId,
        'education_track': educationTrack,
        'stream': stream,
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
        marks: _number(json, 'marks').toDouble(),
      );

  final String questionId;
  final String questionRevisionId;
  final int position;
  final double marks;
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
    this.endsAt,
    this.maxAttempts,
    this.reviewPolicy = 'immediate',
    this.assessmentKind = 'lesson_quiz',
    this.term,
    this.academicYear,
    this.gradeLevelId,
    this.educationTrack,
    this.stream,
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
        endsAt: _nullableString(json, 'ends_at') == null
            ? null
            : DateTime.parse(_string(json, 'ends_at')),
        maxAttempts: _nullableInteger(json, 'max_attempts'),
        reviewPolicy: _nullableString(json, 'review_policy') ?? 'immediate',
        assessmentKind:
            _nullableString(json, 'assessment_kind') ?? 'lesson_quiz',
        term: _nullableString(json, 'term'),
        academicYear: _nullableString(json, 'academic_year'),
        gradeLevelId: _nullableString(json, 'grade_level_id'),
        educationTrack: _nullableString(json, 'education_track'),
        stream: _nullableString(json, 'stream'),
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
  final DateTime? endsAt;
  final int? maxAttempts;
  final String reviewPolicy;
  final String assessmentKind;
  final String? term;
  final String? academicYear;
  final String? gradeLevelId;
  final String? educationTrack;
  final String? stream;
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

final class QuizBlueprintRequestDto {
  const QuizBlueprintRequestDto({
    required this.subjectId,
    this.chapterId,
    this.lessonId,
    this.gradeLevelId,
    this.term,
    this.easyCount = 0,
    this.mediumCount = 0,
    this.hardCount = 0,
    this.cognitiveLevelCounts = const {},
    this.questionTypeCounts = const {},
    this.keepPassagesTogether = true,
    this.publishedOnly = true,
  });

  final String subjectId;
  final String? chapterId;
  final String? lessonId;
  final String? gradeLevelId;
  final String? term;
  final int easyCount;
  final int mediumCount;
  final int hardCount;
  final Map<String, int> cognitiveLevelCounts;
  final Map<String, int> questionTypeCounts;
  final bool keepPassagesTogether;
  final bool publishedOnly;

  Map<String, Object?> toJson() => {
        'subject_id': subjectId,
        if (chapterId != null) 'chapter_id': chapterId,
        if (lessonId != null) 'lesson_id': lessonId,
        if (gradeLevelId != null) 'grade_level_id': gradeLevelId,
        if (term != null) 'term': term,
        'easy_count': easyCount,
        'medium_count': mediumCount,
        'hard_count': hardCount,
        if (cognitiveLevelCounts.isNotEmpty)
          'cognitive_level_counts': cognitiveLevelCounts,
        if (questionTypeCounts.isNotEmpty)
          'question_type_counts': questionTypeCounts,
        'keep_passages_together': keepPassagesTogether,
        'published_only': publishedOnly,
      };
}

final class QuizBlueprintShortfallDto {
  const QuizBlueprintShortfallDto({
    required this.dimension,
    required this.key,
    required this.requested,
    required this.selected,
  });

  factory QuizBlueprintShortfallDto.fromJson(Map<String, Object?> json) =>
      QuizBlueprintShortfallDto(
        dimension: _string(json, 'dimension'),
        key: _string(json, 'key'),
        requested: _integer(json, 'requested'),
        selected: _integer(json, 'selected'),
      );

  final String dimension;
  final String key;
  final int requested;
  final int selected;
}

final class QuizBlueprintResponseDto {
  const QuizBlueprintResponseDto({
    required this.questionIds,
    required this.totalQuestions,
    required this.totalMarks,
    required this.difficultyCounts,
    required this.cognitiveLevelCounts,
    required this.questionTypeCounts,
    required this.passageGroupCount,
    required this.shortfalls,
  });

  factory QuizBlueprintResponseDto.fromJson(Map<String, Object?> json) =>
      QuizBlueprintResponseDto(
        questionIds: _stringList(json, 'question_ids'),
        totalQuestions: _integer(json, 'total_questions'),
        totalMarks: _number(json, 'total_marks').toDouble(),
        difficultyCounts: _intMap(json, 'difficulty_counts'),
        cognitiveLevelCounts: _intMap(json, 'cognitive_level_counts'),
        questionTypeCounts: _intMap(json, 'question_type_counts'),
        passageGroupCount: _integer(json, 'passage_group_count'),
        shortfalls: _objects(json, 'shortfalls')
            .map(QuizBlueprintShortfallDto.fromJson)
            .toList(growable: false),
      );

  final List<String> questionIds;
  final int totalQuestions;
  final double totalMarks;
  final Map<String, int> difficultyCounts;
  final Map<String, int> cognitiveLevelCounts;
  final Map<String, int> questionTypeCounts;
  final int passageGroupCount;
  final List<QuizBlueprintShortfallDto> shortfalls;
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

int? _nullableInteger(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value == null) return null;
  if (value is! int) {
    throw FormatException('Expected "$key" to be an integer or null.');
  }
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

bool? _nullableBoolean(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value == null) return null;
  if (value is! bool) {
    throw FormatException('Expected "$key" to be a boolean or null.');
  }
  return value;
}

Map<String, int> _intMap(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value == null) return const {};
  if (value is! Map<String, Object?>) {
    throw FormatException('Expected "$key" to be a string-to-int map.');
  }
  return value.map((k, v) {
    if (v is! int) {
      throw FormatException('Expected "$key.$k" to be an integer.');
    }
    return MapEntry(k, v);
  });
}

DateTime _dateTime(Map<String, Object?> json, String key) {
  final value = _string(json, key);
  return DateTime.parse(value);
}

Object _answer(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is bool || value is num || value is String) return value as Object;
  if (value is List<Object?> && value.every((item) => item is String)) {
    return value.cast<String>();
  }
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

Map<String, Object?>? _nullableObject(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value == null) return null;
  if (value is! Map<String, Object?>) {
    throw FormatException('Expected "$key" to be an object or null.');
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
