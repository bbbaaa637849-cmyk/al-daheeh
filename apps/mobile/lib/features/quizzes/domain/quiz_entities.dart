import 'package:student_mobile/features/questions/domain/question_entities.dart';

final class QuizSummary {
  const QuizSummary({
    required this.id,
    required this.revisionId,
    required this.subjectId,
    required this.chapterId,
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

  final String id;
  final String revisionId;
  final String subjectId;
  final String? chapterId;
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

final class QuizPage {
  const QuizPage({required this.items, required this.nextCursor});

  final List<QuizSummary> items;
  final String? nextCursor;
}

final class QuizQuestion {
  const QuizQuestion({
    required this.attemptQuestionId,
    required this.questionId,
    required this.revisionId,
    required this.position,
    required this.subjectId,
    required this.chapterId,
    required this.lessonId,
    required this.difficulty,
    required this.type,
    required this.text,
    required this.options,
    required this.marks,
    required this.savedAnswer,
  });

  final String attemptQuestionId;
  final String questionId;
  final String revisionId;
  final int position;
  final String subjectId;
  final String? chapterId;
  final String? lessonId;
  final QuestionDifficulty difficulty;
  final QuestionType type;
  final String text;
  final List<QuestionOption> options;
  final int marks;
  final Object? savedAnswer;
}

sealed class QuizAttempt {
  const QuizAttempt({
    required this.id,
    required this.quizId,
    required this.quizRevisionId,
    required this.title,
    required this.startedAt,
    required this.deadlineAt,
  });

  final String id;
  final String quizId;
  final String quizRevisionId;
  final String title;
  final DateTime startedAt;
  final DateTime deadlineAt;
}

final class ActiveQuizAttempt extends QuizAttempt {
  const ActiveQuizAttempt({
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

  final int remainingSeconds;
  final int answeredQuestions;
  final List<QuizQuestion> questions;
}

final class WeakTopic {
  const WeakTopic({
    required this.type,
    required this.label,
    required this.wrongAnswers,
    required this.unansweredQuestions,
    required this.lostMarks,
  });

  final String type;
  final String label;
  final int wrongAnswers;
  final int unansweredQuestions;
  final int lostMarks;
}

final class QuizResult {
  const QuizResult({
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

  final int score;
  final int maxScore;
  final double percentage;
  final int passingScorePercentage;
  final bool passed;
  final int timeSpentSeconds;
  final int correctAnswers;
  final int wrongAnswers;
  final int unansweredQuestions;
  final List<WeakTopic> weakTopics;
}

final class QuizReviewItem {
  const QuizReviewItem({
    required this.attemptQuestionId,
    required this.questionId,
    required this.position,
    required this.type,
    required this.text,
    required this.options,
    required this.submittedAnswer,
    required this.correctAnswer,
    required this.isCorrect,
    required this.awardedMarks,
    required this.marks,
    required this.explanation,
  });

  final String attemptQuestionId;
  final String questionId;
  final int position;
  final QuestionType type;
  final String text;
  final List<QuestionOption> options;
  final Object? submittedAnswer;
  final Object correctAnswer;
  final bool isCorrect;
  final int awardedMarks;
  final int marks;
  final String explanation;
}

final class SubmittedQuizAttempt extends QuizAttempt {
  const SubmittedQuizAttempt({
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

  final DateTime submittedAt;
  final QuizResult result;
  final List<QuizReviewItem> review;
}
