import 'package:api_client/api_client.dart';

abstract interface class AdminOperationsRepository {
  Future<AdminDashboardDto> dashboard({
    String? stage,
    String? gradeLevelId,
    String? educationTrack,
    String? stream,
    String? term,
  });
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
    int limit,
  });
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
  });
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
  });
  Future<void> deleteUser(String id);
  Future<ActiveSessionPage> studentSessions(String studentId);
  Future<void> revokeStudentSessions(String studentId);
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
    String? defaultSubjectId,
    String? defaultChapterId,
    String? defaultLessonId,
    String? defaultGroupId,
    String? defaultTerm,
    String? defaultStatus,
  });
  Future<AssessmentMediaDto> uploadQuestionMedia({
    required String fileName,
    required List<int> bytes,
    required String contentType,
  });
  Future<List<int>> downloadQuestionMedia(String mediaId);
  Future<AdminQuestionGroupPageDto> questionGroups({
    String? subjectId,
    String? chapterId,
    String? lessonId,
    String? status,
    String? query,
    String? cursor,
    int limit,
  });
  Future<AdminQuestionGroupDto> createQuestionGroup(
    QuestionGroupMutationInputDto input,
  );
  Future<AdminQuestionGroupDto> updateQuestionGroup(
    String id,
    QuestionGroupMutationInputDto input,
  );
  Future<void> deleteQuestionGroup(String id);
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
    int limit,
  });
  Future<QuizBlueprintResponseDto> generateQuizBlueprint(
    QuizBlueprintRequestDto request,
  );
  Future<AdminQuizDto> createQuiz(QuizMutationInputDto input);
  Future<AdminQuizDto> updateQuiz(String id, QuizMutationInputDto input);
  Future<AdminQuizDto> publishQuiz(String id, {required bool published});
  Future<void> deleteQuiz(String id);
}
