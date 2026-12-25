import 'dart:typed_data';

import 'package:api_client/api_client.dart';
import 'package:student_admin/features/management/domain/admin_operations_repository.dart';

final class ApiAdminOperationsRepository implements AdminOperationsRepository {
  const ApiAdminOperationsRepository(this._client);

  final ApiClient _client;

  @override
  Future<AdminDashboardDto> dashboard({
    String? stage,
    String? gradeLevelId,
    String? educationTrack,
    String? stream,
    String? term,
  }) => _client.getAdminDashboard(
    stage: stage,
    gradeLevelId: gradeLevelId,
    educationTrack: educationTrack,
    stream: stream,
    term: term,
  );

  @override
  Future<AdminUserPageDto> users({
    String? role,
    String? status,
    String? query,
    String? stage,
    String? gradeLevelId,
    String? educationTrack,
    String? stream,
    String? academicYear,
    String? cursor,
    int limit = 25,
  }) => _client.listAdminUsers(
    role: role,
    accountStatus: status,
    query: query,
    stage: stage,
    gradeLevelId: gradeLevelId,
    educationTrack: educationTrack,
    stream: stream,
    academicYear: academicYear,
    cursor: cursor,
    limit: limit,
  );

  @override
  Future<AuthenticatedUser> createUser({
    required String email,
    required String displayName,
    required String password,
    required String role,
    String? educationTrack,
    String? stage,
    String? gradeLevelId,
    String? stream,
    String? academicYear,
  }) => _client.createAdminUser(
    email: email,
    displayName: displayName,
    password: password,
    passwordConfirmation: password,
    role: role,
    educationTrack: educationTrack,
    stage: stage,
    gradeLevelId: gradeLevelId,
    stream: stream,
    academicYear: academicYear,
  );

  @override
  Future<AuthenticatedUser> updateUser(
    String id, {
    String? email,
    String? displayName,
    String? status,
    String? role,
    String? educationTrack,
    String? stage,
    String? gradeLevelId,
    String? stream,
    String? academicYear,
    bool clearAcademicProfile = false,
  }) => _client.updateAdminUser(
    id,
    email: email,
    displayName: displayName,
    status: status,
    role: role,
    educationTrack: educationTrack,
    stage: stage,
    gradeLevelId: gradeLevelId,
    stream: stream,
    academicYear: academicYear,
    clearAcademicProfile: clearAcademicProfile,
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
    String? gradeLevelId,
    String? chapterId,
    String? lessonId,
    String? groupId,
    String? difficulty,
    String? questionType,
    String? cognitiveLevel,
    String? term,
    int? examYear,
    String? sourceTag,
    String? status,
    String? cursor,
    int limit = 25,
  }) => _client.listAdminQuestions(
    query: query,
    subjectId: subjectId,
    gradeLevelId: gradeLevelId,
    chapterId: chapterId,
    lessonId: lessonId,
    groupId: groupId,
    difficulty: difficulty,
    questionType: questionType,
    cognitiveLevel: cognitiveLevel,
    term: term,
    examYear: examYear,
    sourceTag: sourceTag,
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
    String? defaultSubjectId,
    String? defaultChapterId,
    String? defaultLessonId,
    String? defaultGroupId,
    String? defaultTerm,
    String? defaultStatus,
  }) => _client.importAdminQuestions(
    format: format,
    locale: locale,
    content: content,
    defaultSubjectId: defaultSubjectId,
    defaultChapterId: defaultChapterId,
    defaultLessonId: defaultLessonId,
    defaultGroupId: defaultGroupId,
    defaultTerm: defaultTerm,
    defaultStatus: defaultStatus,
  );

  @override
  Future<AssessmentMediaDto> uploadQuestionMedia({
    required String fileName,
    required List<int> bytes,
    required String contentType,
  }) => _client.uploadAdminQuestionMedia(
    filename: fileName,
    bytes: bytes is Uint8List ? bytes : Uint8List.fromList(bytes),
    contentType: contentType,
  );

  @override
  Future<List<int>> downloadQuestionMedia(String mediaId) =>
      _client.downloadQuestionMedia(mediaId);

  @override
  Future<AdminQuestionGroupPageDto> questionGroups({
    String? subjectId,
    String? chapterId,
    String? lessonId,
    String? status,
    String? query,
    String? cursor,
    int limit = 100,
  }) => _client.listAdminQuestionGroups(
    subjectId: subjectId,
    chapterId: chapterId,
    lessonId: lessonId,
    publicationStatus: status,
    query: query,
    cursor: cursor,
    limit: limit,
  );

  @override
  Future<AdminQuestionGroupDto> createQuestionGroup(
    QuestionGroupMutationInputDto input,
  ) => _client.createAdminQuestionGroup(input);

  @override
  Future<AdminQuestionGroupDto> updateQuestionGroup(
    String id,
    QuestionGroupMutationInputDto input,
  ) => _client.updateAdminQuestionGroup(id, input);

  @override
  Future<void> deleteQuestionGroup(String id) =>
      _client.deleteAdminQuestionGroup(id);

  @override
  Future<AdminQuizPageDto> quizzes({
    String? query,
    String? subjectId,
    String? chapterId,
    String? assessmentKind,
    String? term,
    String? academicYear,
    String? gradeLevelId,
    String? educationTrack,
    String? stream,
    String? status,
    String? cursor,
    int limit = 25,
  }) => _client.listAdminQuizzes(
    query: query,
    subjectId: subjectId,
    chapterId: chapterId,
    assessmentKind: assessmentKind,
    term: term,
    academicYear: academicYear,
    gradeLevelId: gradeLevelId,
    educationTrack: educationTrack,
    stream: stream,
    publicationStatus: status,
    cursor: cursor,
    limit: limit,
  );

  @override
  Future<QuizBlueprintResponseDto> generateQuizBlueprint(
    QuizBlueprintRequestDto request,
  ) => _client.generateAdminQuizBlueprint(request);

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
