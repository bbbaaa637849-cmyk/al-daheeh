import 'package:api_client/api_client.dart';

abstract interface class AdminOperationsRepository {
  Future<AdminDashboardDto> dashboard();
  Future<AdminUserPageDto> users({
    String? role,
    String? status,
    String? query,
    String? cursor,
    int limit,
  });
  Future<AuthenticatedUser> createUser({
    required String email,
    required String displayName,
    required String password,
    required String role,
  });
  Future<AuthenticatedUser> updateUser(
    String id, {
    String? email,
    String? displayName,
    String? status,
    String? role,
  });
  Future<void> deleteUser(String id);
  Future<ActiveSessionPage> studentSessions(String studentId);
  Future<void> revokeStudentSessions(String studentId);
  Future<AdminQuestionPageDto> questions({
    String? query,
    String? subjectId,
    String? difficulty,
    String? status,
    String? cursor,
    int limit,
  });
  Future<AdminQuestionDto> createQuestion(QuestionMutationInputDto input);
  Future<AdminQuestionDto> updateQuestion(
    String id,
    QuestionMutationInputDto input,
  );
  Future<void> deleteQuestion(String id);
  Future<QuestionImportResultDto> importQuestions({
    required String format,
    required String locale,
    required String content,
  });
  Future<AdminQuizPageDto> quizzes({
    String? query,
    String? subjectId,
    String? chapterId,
    String? status,
    String? cursor,
    int limit,
  });
  Future<AdminQuizDto> createQuiz(QuizMutationInputDto input);
  Future<AdminQuizDto> updateQuiz(String id, QuizMutationInputDto input);
  Future<AdminQuizDto> publishQuiz(String id, {required bool published});
  Future<void> deleteQuiz(String id);
}
