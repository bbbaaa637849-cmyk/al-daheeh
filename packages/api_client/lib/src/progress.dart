final class ProgressOverviewDto {
  const ProgressOverviewDto({
    required this.booksOpened,
    required this.readingDocuments,
    required this.readingAveragePercent,
    required this.completedLessons,
    required this.quizAttempts,
    required this.quizAveragePercent,
    required this.questionsSolved,
    required this.correctAnswers,
    required this.wrongAnswers,
    required this.studySessions,
    required this.studyDurationSeconds,
    required this.aiUsageCount,
  });

  factory ProgressOverviewDto.fromJson(Map<String, Object?> json) =>
      ProgressOverviewDto(
        booksOpened: json['books_opened'] as int,
        readingDocuments: json['reading_documents'] as int,
        readingAveragePercent:
            (json['reading_average_percent'] as num?)?.toDouble(),
        completedLessons: json['completed_lessons'] as int,
        quizAttempts: json['quiz_attempts'] as int,
        quizAveragePercent: (json['quiz_average_percent'] as num?)?.toDouble(),
        questionsSolved: json['questions_solved'] as int,
        correctAnswers: json['correct_answers'] as int,
        wrongAnswers: json['wrong_answers'] as int,
        studySessions: json['study_sessions'] as int,
        studyDurationSeconds: json['study_duration_seconds'] as int,
        aiUsageCount: json['ai_usage_count'] as int,
      );

  final int booksOpened;
  final int readingDocuments;
  final double? readingAveragePercent;
  final int completedLessons;
  final int quizAttempts;
  final double? quizAveragePercent;
  final int questionsSolved;
  final int correctAnswers;
  final int wrongAnswers;
  final int studySessions;
  final int studyDurationSeconds;
  final int aiUsageCount;
}

final class SubjectProgressDto {
  const SubjectProgressDto({
    required this.subjectId,
    required this.subjectName,
    required this.completedLessons,
    required this.availableLessons,
    required this.booksOpened,
    required this.readingDocuments,
    required this.readingAveragePercent,
    required this.quizAttempts,
    required this.quizAveragePercent,
    required this.questionsSolved,
    required this.correctAnswers,
    required this.wrongAnswers,
    required this.studyDurationSeconds,
  });

  factory SubjectProgressDto.fromJson(Map<String, Object?> json) =>
      SubjectProgressDto(
        subjectId: json['subject_id'] as String,
        subjectName: json['subject_name'] as String,
        completedLessons: json['completed_lessons'] as int,
        availableLessons: json['available_lessons'] as int,
        booksOpened: json['books_opened'] as int,
        readingDocuments: json['reading_documents'] as int,
        readingAveragePercent:
            (json['reading_average_percent'] as num?)?.toDouble(),
        quizAttempts: json['quiz_attempts'] as int,
        quizAveragePercent: (json['quiz_average_percent'] as num?)?.toDouble(),
        questionsSolved: json['questions_solved'] as int,
        correctAnswers: json['correct_answers'] as int,
        wrongAnswers: json['wrong_answers'] as int,
        studyDurationSeconds: json['study_duration_seconds'] as int,
      );

  final String subjectId;
  final String subjectName;
  final int completedLessons;
  final int availableLessons;
  final int booksOpened;
  final int readingDocuments;
  final double? readingAveragePercent;
  final int quizAttempts;
  final double? quizAveragePercent;
  final int questionsSolved;
  final int correctAnswers;
  final int wrongAnswers;
  final int studyDurationSeconds;
}

final class StudyDayDto {
  const StudyDayDto(
      {required this.day,
      required this.studyDurationSeconds,
      required this.sessions});

  factory StudyDayDto.fromJson(Map<String, Object?> json) => StudyDayDto(
        day: json['day'] as String,
        studyDurationSeconds: json['study_duration_seconds'] as int,
        sessions: json['sessions'] as int,
      );

  final String day;
  final int studyDurationSeconds;
  final int sessions;
}

final class QuizPerformanceDto {
  const QuizPerformanceDto({
    required this.attemptId,
    required this.quizId,
    required this.title,
    required this.percentage,
    required this.passed,
    required this.submittedAt,
    required this.timeSpentSeconds,
  });

  factory QuizPerformanceDto.fromJson(Map<String, Object?> json) =>
      QuizPerformanceDto(
        attemptId: json['attempt_id'] as String,
        quizId: json['quiz_id'] as String,
        title: json['title'] as String,
        percentage: (json['percentage'] as num).toDouble(),
        passed: json['passed'] as bool,
        submittedAt: DateTime.parse(json['submitted_at'] as String),
        timeSpentSeconds: json['time_spent_seconds'] as int,
      );

  final String attemptId;
  final String quizId;
  final String title;
  final double percentage;
  final bool passed;
  final DateTime submittedAt;
  final int timeSpentSeconds;
}

final class ProgressWeakTopicDto {
  const ProgressWeakTopicDto({
    required this.subjectId,
    required this.chapterId,
    required this.subjectName,
    required this.chapterName,
    required this.questionsSolved,
    required this.correctAnswers,
    required this.wrongAnswers,
    required this.accuracyPercent,
  });

  factory ProgressWeakTopicDto.fromJson(Map<String, Object?> json) =>
      ProgressWeakTopicDto(
        subjectId: json['subject_id'] as String,
        chapterId: json['chapter_id'] as String?,
        subjectName: json['subject_name'] as String,
        chapterName: json['chapter_name'] as String?,
        questionsSolved: json['questions_solved'] as int,
        correctAnswers: json['correct_answers'] as int,
        wrongAnswers: json['wrong_answers'] as int,
        accuracyPercent: (json['accuracy_percent'] as num).toDouble(),
      );

  final String subjectId;
  final String? chapterId;
  final String subjectName;
  final String? chapterName;
  final int questionsSolved;
  final int correctAnswers;
  final int wrongAnswers;
  final double accuracyPercent;
}

final class ProgressDashboardDto {
  const ProgressDashboardDto({
    required this.overview,
    required this.subjects,
    required this.subjectsTotal,
    required this.subjectsNextOffset,
    required this.weekStart,
    required this.weeklyStudy,
    required this.recentQuizzes,
    required this.weakTopics,
  });

  factory ProgressDashboardDto.fromJson(Map<String, Object?> json) =>
      ProgressDashboardDto(
        overview: ProgressOverviewDto.fromJson(
            json['overview'] as Map<String, Object?>),
        subjects: (json['subjects'] as List<Object?>)
            .map((item) =>
                SubjectProgressDto.fromJson(item as Map<String, Object?>))
            .toList(growable: false),
        subjectsTotal: json['subjects_total'] as int,
        subjectsNextOffset: json['subjects_next_offset'] as int?,
        weekStart: json['week_start'] as String,
        weeklyStudy: (json['weekly_study'] as List<Object?>)
            .map((item) => StudyDayDto.fromJson(item as Map<String, Object?>))
            .toList(growable: false),
        recentQuizzes: (json['recent_quizzes'] as List<Object?>)
            .map((item) =>
                QuizPerformanceDto.fromJson(item as Map<String, Object?>))
            .toList(growable: false),
        weakTopics: (json['weak_topics'] as List<Object?>)
            .map((item) =>
                ProgressWeakTopicDto.fromJson(item as Map<String, Object?>))
            .toList(growable: false),
      );

  final ProgressOverviewDto overview;
  final List<SubjectProgressDto> subjects;
  final int subjectsTotal;
  final int? subjectsNextOffset;
  final String weekStart;
  final List<StudyDayDto> weeklyStudy;
  final List<QuizPerformanceDto> recentQuizzes;
  final List<ProgressWeakTopicDto> weakTopics;
}

final class LessonCompletionDto {
  const LessonCompletionDto(
      {required this.contentId,
      required this.completed,
      required this.completedAt});

  factory LessonCompletionDto.fromJson(Map<String, Object?> json) =>
      LessonCompletionDto(
        contentId: json['content_id'] as String,
        completed: json['completed'] as bool,
        completedAt: json['completed_at'] == null
            ? null
            : DateTime.parse(json['completed_at'] as String),
      );

  final String contentId;
  final bool completed;
  final DateTime? completedAt;
}
