import 'package:student_mobile/features/quizzes/domain/quiz_entities.dart';

abstract interface class QuizRepository {
  Future<QuizPage> listQuizzes({
    required String locale,
    String? subjectId,
    String? chapterId,
    String? status,
    String? query,
    String? cursor,
    int limit = 20,
  });

  Future<QuizAttempt> startAttempt({
    required String quizId,
    required String locale,
  });

  Future<QuizAttempt> getAttempt({
    required String attemptId,
    required String locale,
  });

  Future<void> saveAnswer({
    required String attemptId,
    required String attemptQuestionId,
    required Object answer,
  });

  Future<void> clearAnswer({
    required String attemptId,
    required String attemptQuestionId,
  });

  Future<SubmittedQuizAttempt> submitAttempt({
    required String attemptId,
    required String locale,
  });
}
