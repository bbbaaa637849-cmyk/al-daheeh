import 'package:api_client/api_client.dart';
import 'package:student_admin/features/management/domain/admin_operations_repository.dart';

final class ApiAdminOperationsRepository implements AdminOperationsRepository {
  const ApiAdminOperationsRepository(this._client);

  final ApiClient _client;

  @override
  Future<AdminDashboardDto> dashboard() => _client.getAdminDashboard();

  @override
  Future<AdminUserPageDto> users({
    String? role,
    String? status,
    String? query,
    String? cursor,
    int limit = 25,
  }) => _client.listAdminUsers(
    role: role,
    accountStatus: status,
    query: query,
    cursor: cursor,
    limit: limit,
  );

  @override
  Future<AuthenticatedUser> createUser({
    required String email,
    required String displayName,
    required String password,
    required String role,
  }) => _client.createAdminUser(
    email: email,
    displayName: displayName,
    password: password,
    passwordConfirmation: password,
    role: role,
  );

  @override
  Future<AuthenticatedUser> updateUser(
    String id, {
    String? email,
    String? displayName,
    String? status,
    String? role,
  }) => _client.updateAdminUser(
    id,
    email: email,
    displayName: displayName,
    status: status,
    role: role,
  );

  @override
  Future<void> deleteUser(String id) => _client.deleteAdminUser(id);

  @override
  Future<ActiveSessionPage> studentSessions(String studentId) =>
      _client.listAdminStudentSessions(studentId);

  @override
  Future<void> revokeStudentSessions(String studentId) =>
      _client.revokeAdminStudentSessions(studentId);

  @override
  Future<AdminQuestionPageDto> questions({
    String? query,
    String? subjectId,
    String? difficulty,
    String? status,
    String? cursor,
    int limit = 25,
  }) => _client.listAdminQuestions(
    query: query,
    subjectId: subjectId,
    difficulty: difficulty,
    publicationStatus: status,
    cursor: cursor,
    limit: limit,
  );

  @override
  Future<AdminQuestionDto> createQuestion(QuestionMutationInputDto input) =>
      _client.createAdminQuestion(input);

  @override
  Future<AdminQuestionDto> updateQuestion(
    String id,
    QuestionMutationInputDto input,
  ) => _client.updateAdminQuestion(id, input);

  @override
  Future<void> deleteQuestion(String id) => _client.deleteAdminQuestion(id);

  @override
  Future<QuestionImportResultDto> importQuestions({
    required String format,
    required String locale,
    required String content,
  }) => _client.importAdminQuestions(
    format: format,
    locale: locale,
    content: content,
  );

  @override
  Future<AdminQuizPageDto> quizzes({
    String? query,
    String? subjectId,
    String? chapterId,
    String? status,
    String? cursor,
    int limit = 25,
  }) => _client.listAdminQuizzes(
    query: query,
    subjectId: subjectId,
    chapterId: chapterId,
    publicationStatus: status,
    cursor: cursor,
    limit: limit,
  );

  @override
  Future<AdminQuizDto> createQuiz(QuizMutationInputDto input) =>
      _client.createAdminQuiz(input);

  @override
  Future<AdminQuizDto> updateQuiz(String id, QuizMutationInputDto input) =>
      _client.updateAdminQuiz(id, input);

  @override
  Future<AdminQuizDto> publishQuiz(String id, {required bool published}) =>
      _client.setAdminQuizPublished(id, published: published);

  @override
  Future<void> deleteQuiz(String id) => _client.deleteAdminQuiz(id);
}
