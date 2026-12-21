import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';

import 'api_exception.dart';
import 'api_problem.dart';
import 'admin_authentication.dart';
import 'admin.dart';
import 'ai.dart';
import 'authentication.dart';
import 'calculator.dart';
import 'educational_content.dart';
import 'health_check.dart';
import 'reading.dart';
import 'questions.dart';
import 'quizzes.dart';
import 'planner.dart';
import 'progress.dart';
import 'workspace.dart';
import 'notifications.dart';

typedef TokenRefreshHandler = Future<String?> Function();
typedef SessionRevokedHandler = void Function();

final class ApiClient {
  ApiClient({
    required Uri baseUri,
    http.Client? httpClient,
    this.requestTimeout = const Duration(seconds: 10),
    this.documentTimeout = const Duration(seconds: 60),
    this.maxDocumentBytes = 50 * 1024 * 1024,
  })  : baseUri = _validateBaseUri(baseUri),
        assert(maxDocumentBytes > 0),
        _httpClient = httpClient ?? http.Client();

  final Uri baseUri;
  final Duration requestTimeout;
  final Duration documentTimeout;
  final int maxDocumentBytes;
  final http.Client _httpClient;
  String? _accessToken;
  TokenRefreshHandler? _tokenRefreshHandler;
  SessionRevokedHandler? _sessionRevokedHandler;
  Future<String?>? _refreshInFlight;

  Future<HealthCheck> checkLiveness() async {
    final response = await _request('GET', 'health/live');
    return HealthCheck.fromJson(_decodeObject(response.body));
  }

  Future<AuthenticationResult> register({
    required String email,
    required String displayName,
    required String password,
    required String passwordConfirmation,
    required String preferredUiLocale,
    required String preferredContentLocale,
    DeviceMetadata? device,
  }) async {
    final response = await _request(
      'POST',
      'auth/register',
      body: {
        'email': email,
        'display_name': displayName,
        'password': password,
        'password_confirmation': passwordConfirmation,
        'preferred_ui_locale': preferredUiLocale,
        'preferred_content_locale': preferredContentLocale,
        ...?device?.toJson(),
      },
    );
    return AuthenticationResult.fromJson(_decodeObject(response.body));
  }

  Future<AuthenticationResult> login({
    required String email,
    required String password,
    DeviceMetadata? device,
  }) async {
    final response = await _request(
      'POST',
      'auth/login',
      body: {
        'email': email,
        'password': password,
        ...?device?.toJson(),
      },
    );
    return AuthenticationResult.fromJson(_decodeObject(response.body));
  }

  Future<void> requestPasswordReset({required String email}) async {
    await _request(
      'POST',
      'auth/password-reset/request',
      body: {'email': email},
    );
  }

  Future<void> confirmPasswordReset({
    required String email,
    required String code,
    required String password,
    required String passwordConfirmation,
  }) async {
    await _request(
      'POST',
      'auth/password-reset/confirm',
      body: {
        'email': email,
        'code': code,
        'password': password,
        'password_confirmation': passwordConfirmation,
      },
    );
  }

  Future<AuthenticationResult> refreshSession(
    String refreshToken, {
    DeviceMetadata? device,
  }) async {
    final response = await _request(
      'POST',
      'auth/refresh',
      body: {
        'refresh_token': refreshToken,
        ...?device?.toJson(),
      },
    );
    return AuthenticationResult.fromJson(_decodeObject(response.body));
  }

  Future<void> logout() async {
    await _request('POST', 'auth/logout', authenticated: true);
  }

  Future<ActiveSessionPage> listActiveSessions() async {
    final response = await _request(
      'GET',
      'me/sessions',
      authenticated: true,
    );
    return ActiveSessionPage.fromJson(_decodeObject(response.body));
  }

  Future<void> revokeActiveSession(String sessionId) async {
    await _request(
      'DELETE',
      'me/sessions/$sessionId',
      authenticated: true,
    );
  }

  Future<void> revokeOtherActiveSessions() async {
    await _request(
      'DELETE',
      'me/sessions/others',
      authenticated: true,
    );
  }

  Future<AuthenticatedUser> getCurrentUser() async {
    final response = await _request('GET', 'users/me', authenticated: true);
    return AuthenticatedUser.fromJson(_decodeObject(response.body));
  }

  Future<StudyTaskPageDto> listStudyTasks({
    required String today,
    required String fromDate,
    required String toDate,
    String bucket = 'range',
    int limit = 50,
    int offset = 0,
  }) async {
    final response = await _getWithQuery('me/study-tasks', {
      'today': today,
      'from_date': fromDate,
      'to_date': toDate,
      'bucket': bucket,
      'limit': '$limit',
      'offset': '$offset',
    });
    return StudyTaskPageDto.fromJson(_decodeObject(response.body));
  }

  Future<PlannerDashboardDto> getPlannerDashboard({
    required String today,
    required int utcOffsetMinutes,
  }) async {
    final response = await _getWithQuery('me/study-planner/dashboard', {
      'today': today,
      'utc_offset_minutes': '$utcOffsetMinutes',
    });
    return PlannerDashboardDto.fromJson(_decodeObject(response.body));
  }

  Future<ProgressDashboardDto> getProgressDashboard({
    String locale = 'en',
    int subjectLimit = 25,
    int subjectOffset = 0,
  }) async {
    final response = await _getWithQuery(
      'me/progress/dashboard',
      {
        'locale': locale,
        'subject_limit': '$subjectLimit',
        'subject_offset': '$subjectOffset',
      },
    );
    return ProgressDashboardDto.fromJson(_decodeObject(response.body));
  }

  Future<LessonCompletionDto> getLessonCompletion(String contentId) async {
    final response = await _request(
      'GET',
      'me/lessons/$contentId/completion',
      authenticated: true,
    );
    return LessonCompletionDto.fromJson(_decodeObject(response.body));
  }

  Future<LessonCompletionDto> setLessonCompletion(
      String contentId, bool completed) async {
    final response = await _request(
      completed ? 'PUT' : 'DELETE',
      'me/lessons/$contentId/completion',
      authenticated: true,
    );
    return LessonCompletionDto.fromJson(_decodeObject(response.body));
  }

  Future<StudyTaskDto> createStudyTask(StudyTaskInputDto input) async {
    final response = await _request(
      'POST',
      'me/study-tasks',
      authenticated: true,
      body: input.toJson(),
    );
    return StudyTaskDto.fromJson(_decodeObject(response.body));
  }

  Future<StudyTaskDto> updateStudyTask(
      String id, StudyTaskInputDto input) async {
    final response = await _request(
      'PUT',
      'me/study-tasks/$id',
      authenticated: true,
      body: input.toJson(),
    );
    return StudyTaskDto.fromJson(_decodeObject(response.body));
  }

  Future<StudyTaskDto> setStudyTaskCompletion(String id, bool completed) async {
    final response = await _request(
      'PATCH',
      'me/study-tasks/$id/completion',
      authenticated: true,
      body: {'completed': completed},
    );
    return StudyTaskDto.fromJson(_decodeObject(response.body));
  }

  Future<void> deleteStudyTask(String id) async {
    await _request('DELETE', 'me/study-tasks/$id', authenticated: true);
  }

  Future<StudySessionDto> startStudySession(String taskId) async {
    final response = await _request(
      'POST',
      'me/study-sessions',
      authenticated: true,
      body: {'task_id': taskId},
    );
    return StudySessionDto.fromJson(_decodeObject(response.body));
  }

  Future<StudySessionDto> stopStudySession(String sessionId) async {
    final response = await _request(
      'POST',
      'me/study-sessions/$sessionId/stop',
      authenticated: true,
    );
    return StudySessionDto.fromJson(_decodeObject(response.body));
  }

  Future<AICapabilityDto> getAiCapabilities() async {
    final response = await _request(
      'GET',
      'ai/capabilities',
      authenticated: true,
    );
    return AICapabilityDto.fromJson(_decodeObject(response.body));
  }

  Future<AIConversationPageDto> listAiConversations({
    int limit = 20,
    String? cursor,
  }) async {
    final response = await _getWithQuery('ai/conversations', {
      'limit': '$limit',
      if (cursor != null) 'cursor': cursor,
    });
    return AIConversationPageDto.fromJson(_decodeObject(response.body));
  }

  Future<AIConversationDetailDto> createAiConversation({
    String? title,
    String purpose = 'general',
  }) async {
    final response = await _request(
      'POST',
      'ai/conversations',
      authenticated: true,
      body: {
        if (title != null && title.trim().isNotEmpty) 'title': title.trim(),
        'purpose': purpose,
      },
    );
    return AIConversationDetailDto.fromJson(_decodeObject(response.body));
  }

  Future<AIConversationDetailDto> getAiConversation(
    String conversationId,
  ) async {
    final response = await _request(
      'GET',
      'ai/conversations/$conversationId',
      authenticated: true,
    );
    return AIConversationDetailDto.fromJson(_decodeObject(response.body));
  }

  Future<AIMessageExchangeDto> sendAiMessage(
    String conversationId, {
    required String content,
    List<AIContextInputDto> context = const [],
    RAGScopeInputDto? ragScope,
  }) async {
    final response = await _request(
      'POST',
      'ai/conversations/$conversationId/messages',
      authenticated: true,
      body: {
        'content': content,
        'context': context.map((item) => item.toJson()).toList(),
        if (ragScope != null) 'rag_scope': ragScope.toJson(),
      },
    );
    return AIMessageExchangeDto.fromJson(_decodeObject(response.body));
  }

  Future<void> clearAiConversation(String conversationId) async {
    await _request(
      'DELETE',
      'ai/conversations/$conversationId/messages',
      authenticated: true,
    );
  }

  Future<RAGContentStatusDto> getAdminRagStatus(String contentId) async {
    final response = await _request(
      'GET',
      'admin/rag/content/$contentId',
      authenticated: true,
    );
    return RAGContentStatusDto.fromJson(_decodeObject(response.body));
  }

  Future<RAGContentStatusDto> processAdminRag(
    String contentId, {
    bool force = false,
  }) async {
    final response = await _request(
      'POST',
      'admin/rag/content/$contentId/ingestions',
      authenticated: true,
      body: {'force': force},
    );
    return RAGContentStatusDto.fromJson(_decodeObject(response.body));
  }

  Future<void> removeAdminRag(String contentId) async {
    await _request(
      'DELETE',
      'admin/rag/content/$contentId',
      authenticated: true,
    );
  }

  Future<PolynomialSolveResultDto> solvePolynomial({
    required List<String> coefficients,
    String variable = 'x',
  }) async {
    final response = await _request(
      'POST',
      'calculator/polynomials/solve',
      authenticated: true,
      body: {'coefficients': coefficients, 'variable': variable},
    );
    return PolynomialSolveResultDto.fromJson(_decodeObject(response.body));
  }

  Future<LinearSystemSolveResultDto> solveLinearSystem({
    required List<List<String>> coefficients,
    required List<String> constants,
    required List<String> variables,
  }) async {
    final response = await _request(
      'POST',
      'calculator/linear-systems/solve',
      authenticated: true,
      body: {
        'coefficients': coefficients,
        'constants': constants,
        'variables': variables,
      },
    );
    return LinearSystemSolveResultDto.fromJson(_decodeObject(response.body));
  }

  Future<AuthenticatedUser> updateCurrentUser({
    String? displayName,
    String? preferredUiLocale,
    String? preferredContentLocale,
  }) async {
    final body = <String, Object?>{
      if (displayName != null) 'display_name': displayName,
      if (preferredUiLocale != null) 'preferred_ui_locale': preferredUiLocale,
      if (preferredContentLocale != null)
        'preferred_content_locale': preferredContentLocale,
    };
    final response = await _request(
      'PATCH',
      'users/me',
      body: body,
      authenticated: true,
    );
    return AuthenticatedUser.fromJson(_decodeObject(response.body));
  }

  Future<AuthenticatedUser> uploadCurrentUserAvatar({
    required String filename,
    required String contentType,
    required Uint8List bytes,
  }) async {
    final response = await _multipartRequest(
      'PUT',
      'users/me/avatar',
      filename: filename,
      bytes: bytes,
      contentType: MediaType.parse(contentType),
    );
    return AuthenticatedUser.fromJson(_decodeObject(response.body));
  }

  Future<Uint8List> downloadCurrentUserAvatar() async {
    final response = await _request(
      'GET',
      'users/me/avatar',
      authenticated: true,
    );
    return response.bodyBytes;
  }

  Future<UserPage> listUsers({int limit = 25, String? cursor}) async {
    final query = <String, String>{'limit': '$limit'};
    if (cursor != null) query['cursor'] = cursor;
    final uri = _resolve('users').replace(queryParameters: query);
    final response = await _request(
      'GET',
      uri.toString(),
      authenticated: true,
      pathIsAbsolute: true,
    );
    return UserPage.fromJson(_decodeObject(response.body));
  }

  Future<AdminAuthenticationResult> adminLogin({
    required String email,
    required String password,
  }) async {
    final response = await _request(
      'POST',
      'admin/auth/login',
      body: {'email': email, 'password': password},
    );
    final result =
        AdminAuthenticationResult.fromJson(_decodeObject(response.body));
    _accessToken = result.accessToken;
    return result;
  }

  Future<AdminAuthenticationResult> refreshAdminSession() async {
    // A cold Flutter Web debug page can delay this first browser fetch while
    // its modules initialize. Keep normal API calls on the shorter timeout.
    final response = await _request(
      'POST',
      'admin/auth/refresh',
      timeout: const Duration(seconds: 30),
    );
    final result =
        AdminAuthenticationResult.fromJson(_decodeObject(response.body));
    _accessToken = result.accessToken;
    return result;
  }

  Future<void> adminLogout() async {
    try {
      await _request('POST', 'admin/auth/logout', authenticated: true);
    } finally {
      _accessToken = null;
    }
  }

  Future<NamedItemPage> listSubjects({
    required String locale,
    int limit = 25,
    String? cursor,
  }) {
    return _listNamedItems(
      'subjects',
      locale: locale,
      limit: limit,
      cursor: cursor,
    );
  }

  Future<NamedItemPage> listCategories({
    required String locale,
    int limit = 25,
    String? cursor,
  }) {
    return _listNamedItems(
      'categories',
      locale: locale,
      limit: limit,
      cursor: cursor,
    );
  }

  Future<NamedItemPage> listChapters({
    required String subjectId,
    required String locale,
    int limit = 25,
    String? cursor,
  }) {
    return _listNamedItems(
      'subjects/$subjectId/chapters',
      locale: locale,
      limit: limit,
      cursor: cursor,
    );
  }

  Future<ContentPage> listContent({
    required String locale,
    String? kind,
    String? subjectId,
    String? chapterId,
    String? categoryId,
    String? query,
    int limit = 25,
    String? cursor,
  }) async {
    final parameters = <String, String>{
      'locale': locale,
      'limit': '$limit',
      if (kind != null) 'kind': kind,
      if (subjectId != null) 'subject_id': subjectId,
      if (chapterId != null) 'chapter_id': chapterId,
      if (categoryId != null) 'category_id': categoryId,
      if (query != null && query.trim().isNotEmpty) 'q': query.trim(),
      if (cursor != null) 'cursor': cursor,
    };
    final response = await _getWithQuery('content', parameters);
    return ContentPage.fromJson(_decodeObject(response.body));
  }

  Future<EducationalContent> getContent(
    String contentId, {
    required String locale,
  }) async {
    final response = await _getWithQuery(
      'content/$contentId',
      {'locale': locale},
    );
    return EducationalContent.fromJson(_decodeObject(response.body));
  }

  Future<QuestionPageDto> listQuestions({
    required String locale,
    String? subjectId,
    String? chapterId,
    String? lessonId,
    String? difficulty,
    String? questionType,
    int limit = 25,
    String? cursor,
  }) async {
    final response = await _getWithQuery('questions', {
      'locale': locale,
      'limit': '$limit',
      if (subjectId != null) 'subject_id': subjectId,
      if (chapterId != null) 'chapter_id': chapterId,
      if (lessonId != null) 'lesson_id': lessonId,
      if (difficulty != null) 'difficulty': difficulty,
      if (questionType != null) 'question_type': questionType,
      if (cursor != null) 'cursor': cursor,
    });
    return QuestionPageDto.fromJson(_decodeObject(response.body));
  }

  Future<QuestionDto> getQuestion(
    String questionId, {
    required String locale,
  }) async {
    final response = await _getWithQuery(
      'questions/$questionId',
      {'locale': locale},
    );
    return QuestionDto.fromJson(_decodeObject(response.body));
  }

  Future<QuestionSubmissionResultDto> submitQuestionAnswer({
    required String questionId,
    required String revisionId,
    required Object answer,
    required String locale,
  }) async {
    final uri = _resolve('questions/$questionId/submissions').replace(
      queryParameters: {'locale': locale},
    );
    final response = await _request(
      'POST',
      uri.toString(),
      authenticated: true,
      pathIsAbsolute: true,
      body: {'revision_id': revisionId, 'answer': answer},
    );
    return QuestionSubmissionResultDto.fromJson(
      _decodeObject(response.body),
    );
  }

  Future<QuizPageDto> listQuizzes({
    required String locale,
    String? subjectId,
    String? chapterId,
    String? status,
    String? query,
    int limit = 25,
    String? cursor,
  }) async {
    final response = await _getWithQuery('quizzes', {
      'locale': locale,
      'limit': '$limit',
      if (subjectId != null) 'subject_id': subjectId,
      if (chapterId != null) 'chapter_id': chapterId,
      if (status != null) 'status': status,
      if (query != null && query.isNotEmpty) 'q': query,
      if (cursor != null) 'cursor': cursor,
    });
    return QuizPageDto.fromJson(_decodeObject(response.body));
  }

  Future<QuizDto> getQuiz(String quizId, {required String locale}) async {
    final response = await _getWithQuery(
      'quizzes/$quizId',
      {'locale': locale},
    );
    return QuizDto.fromJson(_decodeObject(response.body));
  }

  Future<QuizAttemptDto> startQuizAttempt(
    String quizId, {
    required String locale,
  }) async {
    final uri = _resolve('quizzes/$quizId/attempts').replace(
      queryParameters: {'locale': locale},
    );
    final response = await _request(
      'POST',
      uri.toString(),
      authenticated: true,
      pathIsAbsolute: true,
    );
    return QuizAttemptDto.fromJson(_decodeObject(response.body));
  }

  Future<QuizAttemptDto> getQuizAttempt(
    String attemptId, {
    required String locale,
  }) async {
    final response = await _getWithQuery(
      'quiz-attempts/$attemptId',
      {'locale': locale},
    );
    return QuizAttemptDto.fromJson(_decodeObject(response.body));
  }

  Future<QuizAnswerReceiptDto> saveQuizAnswer({
    required String attemptId,
    required String attemptQuestionId,
    required Object answer,
  }) async {
    final response = await _request(
      'PUT',
      'quiz-attempts/$attemptId/answers/$attemptQuestionId',
      authenticated: true,
      body: {'answer': answer},
    );
    return QuizAnswerReceiptDto.fromJson(_decodeObject(response.body));
  }

  Future<void> clearQuizAnswer({
    required String attemptId,
    required String attemptQuestionId,
  }) async {
    await _request(
      'DELETE',
      'quiz-attempts/$attemptId/answers/$attemptQuestionId',
      authenticated: true,
    );
  }

  Future<SubmittedQuizAttemptDto> submitQuizAttempt(
    String attemptId, {
    required String locale,
  }) async {
    final uri = _resolve('quiz-attempts/$attemptId/submit').replace(
      queryParameters: {'locale': locale},
    );
    final response = await _request(
      'POST',
      uri.toString(),
      authenticated: true,
      pathIsAbsolute: true,
    );
    final result = QuizAttemptDto.fromJson(_decodeObject(response.body));
    if (result is! SubmittedQuizAttemptDto) {
      throw const FormatException('Expected a submitted quiz attempt.');
    }
    return result;
  }

  Future<void> addFavorite(String contentId) async {
    await _request('PUT', 'me/favorites/$contentId', authenticated: true);
  }

  Future<void> removeFavorite(String contentId) async {
    await _request('DELETE', 'me/favorites/$contentId', authenticated: true);
  }

  Future<PersonalNotePageDto> listPersonalNotes({
    String? query,
    String? contentId,
    String? cursor,
    int limit = 25,
  }) async {
    final response = await _getWithQuery('me/notes', {
      'limit': '$limit',
      if (query != null && query.isNotEmpty) 'q': query,
      if (contentId != null) 'content_id': contentId,
      if (cursor != null) 'cursor': cursor,
    });
    return PersonalNotePageDto.fromJson(_decodeObject(response.body));
  }

  Future<PersonalNoteDto> createPersonalNote({
    required String title,
    required String body,
    String? contentId,
    String? contentFileId,
    int? pageNumber,
  }) async {
    final response =
        await _request('POST', 'me/notes', authenticated: true, body: {
      'title': title,
      'body': body,
      'content_id': contentId,
      'content_file_id': contentFileId,
      'page_number': pageNumber,
    });
    return PersonalNoteDto.fromJson(_decodeObject(response.body));
  }

  Future<PersonalNoteDto> updatePersonalNote(
    String noteId, {
    required String title,
    required String body,
    String? contentId,
    String? contentFileId,
    int? pageNumber,
  }) async {
    final response =
        await _request('PUT', 'me/notes/$noteId', authenticated: true, body: {
      'title': title,
      'body': body,
      'content_id': contentId,
      'content_file_id': contentFileId,
      'page_number': pageNumber,
    });
    return PersonalNoteDto.fromJson(_decodeObject(response.body));
  }

  Future<void> deletePersonalNote(String noteId) async {
    await _request('DELETE', 'me/notes/$noteId', authenticated: true);
  }

  Future<WorkspaceBookmarkPageDto> listWorkspaceBookmarks({
    required String locale,
    String? cursor,
    int limit = 25,
  }) async {
    final response = await _getWithQuery('me/bookmarks', {
      'locale': locale,
      'limit': '$limit',
      if (cursor != null) 'cursor': cursor,
    });
    return WorkspaceBookmarkPageDto.fromJson(_decodeObject(response.body));
  }

  Future<void> saveQuestion(String questionId) async {
    await _request('PUT', 'me/saved-questions/$questionId',
        authenticated: true);
  }

  Future<void> removeSavedQuestion(String questionId) async {
    await _request('DELETE', 'me/saved-questions/$questionId',
        authenticated: true);
  }

  Future<QuestionPageDto> listSavedQuestions({
    required String locale,
    String? query,
    String? cursor,
    int limit = 25,
  }) async {
    final response = await _getWithQuery('me/saved-questions', {
      'locale': locale,
      'limit': '$limit',
      if (query != null && query.isNotEmpty) 'q': query,
      if (cursor != null) 'cursor': cursor,
    });
    return QuestionPageDto.fromJson(_decodeObject(response.body));
  }

  Future<ContentPage> listFavorites({
    required String locale,
    int limit = 25,
    String? cursor,
    String? kind,
    String? query,
  }) async {
    final response = await _getWithQuery('me/favorites', {
      'locale': locale,
      'limit': '$limit',
      if (cursor != null) 'cursor': cursor,
      if (kind != null) 'kind': kind,
      if (query != null && query.isNotEmpty) 'q': query,
    });
    return ContentPage.fromJson(_decodeObject(response.body));
  }

  Future<ContentPage> listRecentContent({
    required String locale,
    int limit = 25,
    String? cursor,
    String? query,
  }) async {
    final response = await _getWithQuery(
      'me/recent-content',
      {
        'locale': locale,
        'limit': '$limit',
        if (cursor != null) 'cursor': cursor,
        if (query != null && query.isNotEmpty) 'q': query,
      },
    );
    return ContentPage.fromJson(_decodeObject(response.body));
  }

  Future<ReadingProgressDto> getReadingProgress(
    String contentFileId,
  ) async {
    final response = await _request(
      'GET',
      'me/reading/$contentFileId/progress',
      authenticated: true,
    );
    return ReadingProgressDto.fromJson(_decodeObject(response.body));
  }

  Future<ReadingProgressDto> saveReadingProgress(
    String contentFileId, {
    required int currentPage,
  }) async {
    final response = await _request(
      'PUT',
      'me/reading/$contentFileId/progress',
      authenticated: true,
      body: {'current_page': currentPage},
    );
    return ReadingProgressDto.fromJson(_decodeObject(response.body));
  }

  Future<List<PageBookmarkDto>> getPageBookmarks(String contentFileId) async {
    final response = await _request(
      'GET',
      'me/reading/$contentFileId/bookmarks',
      authenticated: true,
    );
    final body = _decodeObject(response.body);
    final items = body['items'];
    if (items is! List<Object?>) {
      throw const FormatException('Expected "items" to be a JSON array.');
    }
    return items.map((item) {
      if (item is! Map<String, Object?>) {
        throw const FormatException('Expected each bookmark to be an object.');
      }
      return PageBookmarkDto.fromJson(item);
    }).toList(growable: false);
  }

  Future<PageBookmarkDto> addPageBookmark(
    String contentFileId, {
    required int pageNumber,
  }) async {
    final response = await _request(
      'PUT',
      'me/reading/$contentFileId/bookmarks/$pageNumber',
      authenticated: true,
    );
    return PageBookmarkDto.fromJson(_decodeObject(response.body));
  }

  Future<void> removePageBookmark(
    String contentFileId, {
    required int pageNumber,
  }) async {
    await _request(
      'DELETE',
      'me/reading/$contentFileId/bookmarks/$pageNumber',
      authenticated: true,
    );
  }

  Future<void> deleteMyAccount({
    required String currentPassword,
    String? reason,
  }) async {
    await _request(
      'POST',
      'users/me/delete',
      authenticated: true,
      body: {
        'current_password': currentPassword,
        'confirmation': 'DELETE',
        if (reason != null && reason.trim().isNotEmpty) 'reason': reason.trim(),
      },
    );
  }

  Future<ReadingStateSyncResultDto> syncReadingState(
    String contentFileId,
    ReadingStateSyncRequestDto request,
  ) async {
    final response = await _request(
      'POST',
      'me/reading/$contentFileId/sync',
      authenticated: true,
      body: request.toJson(),
    );
    return ReadingStateSyncResultDto.fromJson(_decodeObject(response.body));
  }

  Future<OcrCapabilityDto> getOcrCapability() async {
    final response = await _request(
      'GET',
      'admin/files/ocr/capability',
      authenticated: true,
    );
    return OcrCapabilityDto.fromJson(_decodeObject(response.body));
  }

  Future<FileOcrStatusDto> getFileOcrStatus(String fileId) async {
    final response = await _request(
      'GET',
      'admin/files/$fileId/ocr',
      authenticated: true,
    );
    return FileOcrStatusDto.fromJson(_decodeObject(response.body));
  }

  Future<FileOcrStatusDto> triggerFileOcr(
    String fileId, {
    bool force = false,
  }) async {
    final response = await _request(
      'POST',
      'admin/files/$fileId/ocr',
      authenticated: true,
      body: {'force': force},
    );
    return FileOcrStatusDto.fromJson(_decodeObject(response.body));
  }

  Future<FileOcrSearchResultDto> searchFileOcr(
    String fileId, {
    required String query,
    int limit = 25,
  }) async {
    final encoded = Uri.encodeQueryComponent(query);
    final response = await _request(
      'GET',
      'files/$fileId/ocr-search?q=$encoded&limit=$limit',
      authenticated: true,
    );
    return FileOcrSearchResultDto.fromJson(_decodeObject(response.body));
  }

  Future<Uint8List> downloadPdf(String fileId) {
    return _downloadPdf(fileId);
  }

  Future<AdminDashboardDto> getAdminDashboard() async {
    final response = await _request(
      'GET',
      'admin/dashboard',
      authenticated: true,
    );
    return AdminDashboardDto.fromJson(_decodeObject(response.body));
  }

  Future<AdminUserPageDto> listAdminUsers({
    String? role,
    String? accountStatus,
    String? query,
    String? cursor,
    int limit = 25,
  }) async {
    final response = await _getWithQuery('admin/users', {
      'limit': '$limit',
      if (role != null) 'role': role,
      if (accountStatus != null) 'account_status': accountStatus,
      if (query != null && query.trim().isNotEmpty) 'q': query.trim(),
      if (cursor != null) 'cursor': cursor,
    });
    return AdminUserPageDto.fromJson(_decodeObject(response.body));
  }

  Future<AuthenticatedUser> getAdminUser(String userId) async {
    final response = await _request(
      'GET',
      'admin/users/$userId',
      authenticated: true,
    );
    return AuthenticatedUser.fromJson(_decodeObject(response.body));
  }

  Future<AuthenticatedUser> createAdminUser({
    required String email,
    required String displayName,
    required String password,
    required String passwordConfirmation,
    required String role,
    String preferredUiLocale = 'en',
    String preferredContentLocale = 'en',
  }) async {
    final response = await _request(
      'POST',
      'admin/users',
      authenticated: true,
      body: {
        'email': email,
        'display_name': displayName,
        'password': password,
        'password_confirmation': passwordConfirmation,
        'role': role,
        'preferred_ui_locale': preferredUiLocale,
        'preferred_content_locale': preferredContentLocale,
      },
    );
    return AuthenticatedUser.fromJson(_decodeObject(response.body));
  }

  Future<AuthenticatedUser> updateAdminUser(
    String userId, {
    String? email,
    String? displayName,
    String? status,
    String? role,
  }) async {
    final response = await _request(
      'PATCH',
      'admin/users/$userId',
      authenticated: true,
      body: {
        if (email != null) 'email': email,
        if (displayName != null) 'display_name': displayName,
        if (status != null) 'status': status,
        if (role != null) 'role': role,
      },
    );
    return AuthenticatedUser.fromJson(_decodeObject(response.body));
  }

  Future<void> deleteAdminUser(String userId) async {
    await _request('DELETE', 'admin/users/$userId', authenticated: true);
  }

  Future<ActiveSessionPage> listAdminStudentSessions(String studentId) async {
    final response = await _request(
      'GET',
      'admin/students/$studentId/sessions',
      authenticated: true,
    );
    return ActiveSessionPage.fromJson(_decodeObject(response.body));
  }

  Future<void> revokeAdminStudentSessions(String studentId) async {
    await _request(
      'DELETE',
      'admin/students/$studentId/sessions',
      authenticated: true,
    );
  }

  Future<AdminNamedItemPage> listAdminSubjects({
    int limit = 100,
    String? cursor,
    String? query,
    String? status,
  }) {
    return _listAdminNamedItems(
      'admin/subjects',
      limit: limit,
      cursor: cursor,
      query: query,
      status: status,
    );
  }

  Future<AdminNamedItemPage> listAdminCategories({
    int limit = 100,
    String? cursor,
    String? query,
    String? status,
  }) {
    return _listAdminNamedItems(
      'admin/categories',
      limit: limit,
      cursor: cursor,
      query: query,
      status: status,
    );
  }

  Future<AdminNamedItemPage> listAdminChapters({
    String? subjectId,
    int limit = 100,
    String? cursor,
    String? query,
    String? status,
  }) {
    return _listAdminNamedItems(
      'admin/chapters',
      limit: limit,
      subjectId: subjectId,
      cursor: cursor,
      query: query,
      status: status,
    );
  }

  Future<AdminNamedItem> createAdminSubject({
    required List<NamedTranslationInput> translations,
    String status = 'draft',
    int sortOrder = 0,
  }) {
    return _createAdminNamedItem(
      'admin/subjects',
      translations: translations,
      status: status,
      sortOrder: sortOrder,
    );
  }

  Future<AdminNamedItem> createAdminCategory({
    required List<NamedTranslationInput> translations,
    String status = 'draft',
    int sortOrder = 0,
  }) {
    return _createAdminNamedItem(
      'admin/categories',
      translations: translations,
      status: status,
      sortOrder: sortOrder,
    );
  }

  Future<AdminNamedItem> createAdminChapter({
    required String subjectId,
    required List<NamedTranslationInput> translations,
    String status = 'draft',
    int sortOrder = 0,
  }) {
    return _createAdminNamedItem(
      'admin/chapters',
      translations: translations,
      status: status,
      sortOrder: sortOrder,
      subjectId: subjectId,
    );
  }

  Future<AdminNamedItem> updateAdminNamedItem({
    required String resource,
    required String id,
    List<NamedTranslationInput>? translations,
    String? subjectId,
    String? status,
    int? sortOrder,
  }) async {
    final response = await _request(
      'PATCH',
      'admin/$resource/$id',
      authenticated: true,
      body: {
        if (translations != null)
          'translations': translations.map((item) => item.toJson()).toList(),
        if (subjectId != null) 'subject_id': subjectId,
        if (status != null) 'status': status,
        if (sortOrder != null) 'sort_order': sortOrder,
      },
    );
    return AdminNamedItem.fromJson(_decodeObject(response.body));
  }

  Future<void> deleteAdminNamedItem({
    required String resource,
    required String id,
  }) async {
    await _request('DELETE', 'admin/$resource/$id', authenticated: true);
  }

  Future<AdminContentPage> listAdminContent({
    String? kind,
    String? subjectId,
    String? categoryId,
    String? query,
    String? status,
    int limit = 100,
    String? cursor,
  }) async {
    final response = await _getWithQuery('admin/content', {
      'limit': '$limit',
      if (kind != null) 'kind': kind,
      if (subjectId != null) 'subject_id': subjectId,
      if (categoryId != null) 'category_id': categoryId,
      if (query != null && query.trim().isNotEmpty) 'q': query.trim(),
      if (status != null) 'publication_status': status,
      if (cursor != null) 'cursor': cursor,
    });
    return AdminContentPage.fromJson(_decodeObject(response.body));
  }

  Future<AdminQuestionPageDto> listAdminQuestions({
    String? query,
    String? subjectId,
    String? chapterId,
    String? lessonId,
    String? difficulty,
    String? questionType,
    String? publicationStatus,
    int limit = 50,
    String? cursor,
  }) async {
    final response = await _getWithQuery('admin/questions', {
      'limit': '$limit',
      if (subjectId != null) 'subject_id': subjectId,
      if (chapterId != null) 'chapter_id': chapterId,
      if (lessonId != null) 'lesson_id': lessonId,
      if (difficulty != null) 'difficulty': difficulty,
      if (questionType != null) 'question_type': questionType,
      if (publicationStatus != null) 'publication_status': publicationStatus,
      if (query != null && query.trim().isNotEmpty) 'q': query.trim(),
      if (cursor != null) 'cursor': cursor,
    });
    return AdminQuestionPageDto.fromJson(_decodeObject(response.body));
  }

  Future<AdminQuestionDto> getAdminQuestion(String questionId) async {
    final response = await _request(
      'GET',
      'admin/questions/$questionId',
      authenticated: true,
    );
    return AdminQuestionDto.fromJson(_decodeObject(response.body));
  }

  Future<AdminQuestionDto> createAdminQuestion(
    QuestionMutationInputDto input,
  ) async {
    final response = await _request(
      'POST',
      'admin/questions',
      authenticated: true,
      body: input.toJson(),
    );
    return AdminQuestionDto.fromJson(_decodeObject(response.body));
  }

  Future<AdminQuestionDto> updateAdminQuestion(
    String questionId,
    QuestionMutationInputDto input,
  ) async {
    final response = await _request(
      'PUT',
      'admin/questions/$questionId',
      authenticated: true,
      body: input.toJson(),
    );
    return AdminQuestionDto.fromJson(_decodeObject(response.body));
  }

  Future<void> deleteAdminQuestion(String questionId) async {
    await _request(
      'DELETE',
      'admin/questions/$questionId',
      authenticated: true,
    );
  }

  Future<QuestionImportResultDto> importAdminQuestions({
    required String format,
    required String locale,
    required String content,
  }) async {
    final response = await _request(
      'POST',
      'admin/questions/import',
      authenticated: true,
      body: {'format': format, 'locale': locale, 'content': content},
    );
    return QuestionImportResultDto.fromJson(_decodeObject(response.body));
  }

  Future<AdminQuizPageDto> listAdminQuizzes({
    String? query,
    String? subjectId,
    String? chapterId,
    String? publicationStatus,
    int limit = 50,
    String? cursor,
  }) async {
    final response = await _getWithQuery('admin/quizzes', {
      'limit': '$limit',
      if (subjectId != null) 'subject_id': subjectId,
      if (chapterId != null) 'chapter_id': chapterId,
      if (publicationStatus != null) 'publication_status': publicationStatus,
      if (query != null && query.trim().isNotEmpty) 'q': query.trim(),
      if (cursor != null) 'cursor': cursor,
    });
    return AdminQuizPageDto.fromJson(_decodeObject(response.body));
  }

  Future<AdminQuizDto> getAdminQuiz(String quizId) async {
    final response = await _request(
      'GET',
      'admin/quizzes/$quizId',
      authenticated: true,
    );
    return AdminQuizDto.fromJson(_decodeObject(response.body));
  }

  Future<AdminQuizDto> createAdminQuiz(QuizMutationInputDto input) async {
    final response = await _request(
      'POST',
      'admin/quizzes',
      authenticated: true,
      body: input.toJson(),
    );
    return AdminQuizDto.fromJson(_decodeObject(response.body));
  }

  Future<AdminQuizDto> updateAdminQuiz(
    String quizId,
    QuizMutationInputDto input,
  ) async {
    final response = await _request(
      'PUT',
      'admin/quizzes/$quizId',
      authenticated: true,
      body: input.toJson(),
    );
    return AdminQuizDto.fromJson(_decodeObject(response.body));
  }

  Future<AdminQuizDto> replaceAdminQuizQuestions(
    String quizId,
    List<String> questionIds,
  ) async {
    final response = await _request(
      'PUT',
      'admin/quizzes/$quizId/questions',
      authenticated: true,
      body: {'question_ids': questionIds},
    );
    return AdminQuizDto.fromJson(_decodeObject(response.body));
  }

  Future<AdminQuizDto> setAdminQuizPublished(
    String quizId, {
    required bool published,
  }) async {
    final response = await _request(
      'PUT',
      'admin/quizzes/$quizId/publication',
      authenticated: true,
      body: {'published': published},
    );
    return AdminQuizDto.fromJson(_decodeObject(response.body));
  }

  Future<void> deleteAdminQuiz(String quizId) async {
    await _request(
      'DELETE',
      'admin/quizzes/$quizId',
      authenticated: true,
    );
  }

  Future<AdminEducationalContent> createAdminContent({
    required String kind,
    required String subjectId,
    String? chapterId,
    String? categoryId,
    required List<ContentTranslationInput> translations,
    String status = 'draft',
    int sortOrder = 0,
  }) async {
    final response = await _request(
      'POST',
      'admin/content',
      authenticated: true,
      body: {
        'kind': kind,
        'subject_id': subjectId,
        'chapter_id': chapterId,
        'category_id': categoryId,
        'translations': translations.map((item) => item.toJson()).toList(),
        'status': status,
        'sort_order': sortOrder,
      },
    );
    return AdminEducationalContent.fromJson(_decodeObject(response.body));
  }

  Future<AdminEducationalContent> updateAdminContent({
    required String id,
    List<ContentTranslationInput>? translations,
    String? subjectId,
    String? chapterId,
    bool clearChapter = false,
    String? categoryId,
    bool clearCategory = false,
    String? status,
    int? sortOrder,
  }) async {
    final response = await _request(
      'PATCH',
      'admin/content/$id',
      authenticated: true,
      body: {
        if (translations != null)
          'translations': translations.map((item) => item.toJson()).toList(),
        if (subjectId != null) 'subject_id': subjectId,
        if (chapterId != null) 'chapter_id': chapterId,
        if (clearChapter) 'clear_chapter': true,
        if (categoryId != null) 'category_id': categoryId,
        if (clearCategory) 'clear_category': true,
        if (status != null) 'status': status,
        if (sortOrder != null) 'sort_order': sortOrder,
      },
    );
    return AdminEducationalContent.fromJson(_decodeObject(response.body));
  }

  Future<void> deleteAdminContent(String id) async {
    await _request('DELETE', 'admin/content/$id', authenticated: true);
  }

  Future<ContentDocument> uploadContentPdf({
    required String contentId,
    required String filename,
    required Uint8List bytes,
    required String locale,
    String purpose = 'primary_pdf',
    int sortOrder = 0,
  }) async {
    final response = await _multipartRequest(
      'POST',
      'admin/content/$contentId/files',
      filename: filename,
      bytes: bytes,
      fields: {
        'locale': locale,
        'purpose': purpose,
        'sort_order': '$sortOrder',
      },
    );
    return ContentDocument.fromJson(_decodeObject(response.body));
  }

  Future<ContentDocument> replaceContentPdf({
    required String contentId,
    required String associationId,
    required String filename,
    required Uint8List bytes,
  }) async {
    final response = await _multipartRequest(
      'PUT',
      'admin/content/$contentId/files/$associationId',
      filename: filename,
      bytes: bytes,
    );
    return ContentDocument.fromJson(_decodeObject(response.body));
  }

  Future<void> deleteContentPdf({
    required String contentId,
    required String associationId,
  }) async {
    await _request(
      'DELETE',
      'admin/content/$contentId/files/$associationId',
      authenticated: true,
    );
  }

  void setAccessToken(String? token) => _accessToken = token;

  void setTokenRefreshHandler(TokenRefreshHandler? handler) {
    _tokenRefreshHandler = handler;
  }

  void setSessionRevokedHandler(SessionRevokedHandler? handler) {
    _sessionRevokedHandler = handler;
  }

  Future<NamedItemPage> _listNamedItems(
    String path, {
    required String locale,
    required int limit,
    String? cursor,
  }) async {
    final response = await _getWithQuery(path, {
      'locale': locale,
      'limit': '$limit',
      if (cursor != null) 'cursor': cursor,
    });
    return NamedItemPage.fromJson(_decodeObject(response.body));
  }

  Future<AdminNamedItemPage> _listAdminNamedItems(
    String path, {
    required int limit,
    String? subjectId,
    String? cursor,
    String? query,
    String? status,
  }) async {
    final response = await _getWithQuery(path, {
      'limit': '$limit',
      if (subjectId != null) 'subject_id': subjectId,
      if (cursor != null) 'cursor': cursor,
      if (query != null && query.trim().isNotEmpty) 'q': query.trim(),
      if (status != null) 'publication_status': status,
    });
    return AdminNamedItemPage.fromJson(_decodeObject(response.body));
  }

  Future<AdminNamedItem> _createAdminNamedItem(
    String path, {
    required List<NamedTranslationInput> translations,
    required String status,
    required int sortOrder,
    String? subjectId,
  }) async {
    final response = await _request(
      'POST',
      path,
      authenticated: true,
      body: {
        if (subjectId != null) 'subject_id': subjectId,
        'translations': translations.map((item) => item.toJson()).toList(),
        'status': status,
        'sort_order': sortOrder,
      },
    );
    return AdminNamedItem.fromJson(_decodeObject(response.body));
  }

  Future<NotificationPageDto> listNotifications(
      {String locale = 'en', int limit = 25, int offset = 0}) async {
    final response = await _getWithQuery('me/notifications', {
      'locale': locale,
      'limit': '$limit',
      'offset': '$offset',
    });
    return NotificationPageDto.fromJson(_decodeObject(response.body));
  }

  Future<int> getUnreadNotificationCount() async {
    final response = await _request('GET', 'me/notifications/unread-count',
        authenticated: true);
    return _decodeObject(response.body)['unread_count'] as int;
  }

  Future<void> markNotificationRead(String id) async {
    await _request('PATCH', 'me/notifications/$id/read', authenticated: true);
  }

  Future<void> markAllNotificationsRead() async {
    await _request('POST', 'me/notifications/read-all', authenticated: true);
  }

  Future<void> deleteNotification(String id) async {
    await _request('DELETE', 'me/notifications/$id', authenticated: true);
  }

  Future<NotificationGroupPageDto> listNotificationGroups(
      {int limit = 25, int offset = 0}) async {
    final response = await _getWithQuery('admin/notification-groups', {
      'limit': '$limit',
      'offset': '$offset',
    });
    return NotificationGroupPageDto.fromJson(_decodeObject(response.body));
  }

  Future<NotificationGroupDto> saveNotificationGroup(
      {String? id,
      required String name,
      required List<String> memberIds}) async {
    final response = await _request(
        id == null ? 'POST' : 'PUT',
        id == null
            ? 'admin/notification-groups'
            : 'admin/notification-groups/$id',
        authenticated: true,
        body: {'name': name, 'member_ids': memberIds});
    return NotificationGroupDto.fromJson(_decodeObject(response.body));
  }

  Future<NotificationCampaignPageDto> listNotificationCampaigns(
      {int limit = 25, int offset = 0}) async {
    final response = await _getWithQuery('admin/notifications', {
      'limit': '$limit',
      'offset': '$offset',
    });
    return NotificationCampaignPageDto.fromJson(_decodeObject(response.body));
  }

  Future<NotificationCampaignDto> createNotificationCampaign(
      {required String type,
      required String audience,
      String? groupId,
      required String titleEn,
      String? titleAr,
      required String bodyEn,
      String? bodyAr,
      required DateTime scheduledAt}) async {
    final response = await _request('POST', 'admin/notifications',
        authenticated: true,
        body: {
          'type': type,
          'audience': audience,
          'group_id': groupId,
          'title_en': titleEn,
          'title_ar': titleAr,
          'body_en': bodyEn,
          'body_ar': bodyAr,
          'scheduled_at': scheduledAt.toUtc().toIso8601String(),
        });
    return NotificationCampaignDto.fromJson(_decodeObject(response.body));
  }

  Future<NotificationCampaignDto> cancelNotificationCampaign(String id) async {
    final response = await _request('POST', 'admin/notifications/$id/cancel',
        authenticated: true);
    return NotificationCampaignDto.fromJson(_decodeObject(response.body));
  }

  Future<http.Response> _getWithQuery(
    String path,
    Map<String, String> parameters,
  ) {
    final uri = _resolve(path).replace(queryParameters: parameters);
    return _request(
      'GET',
      uri.toString(),
      authenticated: true,
      pathIsAbsolute: true,
    );
  }

  Future<http.Response> _multipartRequest(
    String method,
    String path, {
    required String filename,
    required Uint8List bytes,
    MediaType? contentType,
    Map<String, String> fields = const {},
    bool retryAfterRefresh = true,
  }) async {
    final request = http.MultipartRequest(method, _resolve(path))
      ..headers['Accept'] = 'application/json'
      ..fields.addAll(fields)
      ..files.add(
        http.MultipartFile.fromBytes(
          'file',
          bytes,
          filename: filename,
          contentType: contentType ?? MediaType('application', 'pdf'),
        ),
      );
    if (_accessToken != null) {
      request.headers['Authorization'] = 'Bearer $_accessToken';
    }
    try {
      final streamed = await _httpClient.send(request).timeout(requestTimeout);
      final response =
          await http.Response.fromStream(streamed).timeout(requestTimeout);
      if (response.statusCode == 401 &&
          retryAfterRefresh &&
          _tokenRefreshHandler != null) {
        final refreshedToken = await _refreshAccessToken();
        if (refreshedToken != null) {
          _accessToken = refreshedToken;
          return await _multipartRequest(
            method,
            path,
            filename: filename,
            bytes: bytes,
            contentType: contentType,
            fields: fields,
            retryAfterRefresh: false,
          );
        }
      }
      _throwForFailure(response);
      return response;
    } on TimeoutException catch (error) {
      throw ApiException.network('The request timed out.', error);
    } on http.ClientException catch (error) {
      throw ApiException.network('The server could not be reached.', error);
    }
  }

  Future<http.Response> _request(
    String method,
    String path, {
    Map<String, Object?>? body,
    bool authenticated = false,
    bool retryAfterRefresh = true,
    bool pathIsAbsolute = false,
    Duration? timeout,
  }) async {
    final uri = pathIsAbsolute ? Uri.parse(path) : _resolve(path);
    final effectiveTimeout = timeout ?? requestTimeout;
    try {
      final request = http.Request(method, uri)
        ..headers['Accept'] = 'application/json';
      if (body != null) {
        request.headers['Content-Type'] = 'application/json; charset=utf-8';
        request.body = jsonEncode(body);
      }
      if (authenticated && _accessToken != null) {
        request.headers['Authorization'] = 'Bearer $_accessToken';
      }
      final streamed =
          await _httpClient.send(request).timeout(effectiveTimeout);
      final response =
          await http.Response.fromStream(streamed).timeout(effectiveTimeout);

      if (response.statusCode == 401 &&
          authenticated &&
          retryAfterRefresh &&
          _tokenRefreshHandler != null) {
        final refreshedToken = await _refreshAccessToken();
        if (refreshedToken != null) {
          _accessToken = refreshedToken;
          return await _request(
            method,
            path,
            body: body,
            authenticated: true,
            retryAfterRefresh: false,
            pathIsAbsolute: pathIsAbsolute,
            timeout: timeout,
          );
        }
      }
      _throwForFailure(response);
      return response;
    } on TimeoutException catch (error) {
      throw ApiException.network('The request timed out.', error);
    } on http.ClientException catch (error) {
      throw ApiException.network('The server could not be reached.', error);
    }
  }

  Future<Uint8List> _downloadPdf(
    String fileId, {
    bool retryAfterRefresh = true,
  }) async {
    final request = http.Request('GET', _resolve('files/$fileId/content'))
      ..headers['Accept'] = 'application/pdf';
    if (_accessToken != null) {
      request.headers['Authorization'] = 'Bearer $_accessToken';
    }
    try {
      final streamed = await _httpClient.send(request).timeout(documentTimeout);
      if (streamed.statusCode == 401 &&
          retryAfterRefresh &&
          _tokenRefreshHandler != null) {
        final response =
            await http.Response.fromStream(streamed).timeout(requestTimeout);
        final refreshedToken = await _refreshAccessToken();
        if (refreshedToken != null) {
          _accessToken = refreshedToken;
          return await _downloadPdf(fileId, retryAfterRefresh: false);
        }
        _throwForFailure(response);
        throw StateError('An HTTP failure did not throw an ApiException.');
      }
      if (streamed.statusCode < 200 || streamed.statusCode >= 300) {
        final response =
            await http.Response.fromStream(streamed).timeout(requestTimeout);
        _throwForFailure(response);
        throw StateError('An HTTP failure did not throw an ApiException.');
      }
      final contentLength = streamed.contentLength;
      if (contentLength != null && contentLength > maxDocumentBytes) {
        await _cancelResponse(streamed);
        throw const FormatException(
            'The PDF exceeds the client download limit.');
      }
      final mimeType =
          streamed.headers['content-type']?.split(';').first.trim();
      if (mimeType != 'application/pdf') {
        await _cancelResponse(streamed);
        throw const FormatException('The server response is not a PDF.');
      }
      final output = BytesBuilder(copy: false);
      var received = 0;
      await for (final chunk in streamed.stream.timeout(documentTimeout)) {
        received += chunk.length;
        if (received > maxDocumentBytes) {
          throw const FormatException(
              'The PDF exceeds the client download limit.');
        }
        output.add(chunk);
      }
      final bytes = output.takeBytes();
      if (bytes.length < 5 ||
          bytes[0] != 0x25 ||
          bytes[1] != 0x50 ||
          bytes[2] != 0x44 ||
          bytes[3] != 0x46 ||
          bytes[4] != 0x2D) {
        throw const FormatException(
            'The downloaded PDF has an invalid signature.');
      }
      return bytes;
    } on TimeoutException catch (error) {
      throw ApiException.network('The PDF download timed out.', error);
    } on http.ClientException catch (error) {
      throw ApiException.network('The server could not be reached.', error);
    }
  }

  Future<void> _cancelResponse(http.StreamedResponse response) async {
    final subscription = response.stream.listen((_) {});
    await subscription.cancel();
  }

  Future<String?> _refreshAccessToken() {
    final existing = _refreshInFlight;
    if (existing != null) return existing;
    final refresh = _tokenRefreshHandler!();
    _refreshInFlight = refresh;
    return refresh.whenComplete(() {
      if (identical(_refreshInFlight, refresh)) {
        _refreshInFlight = null;
      }
    });
  }

  void _throwForFailure(http.Response response) {
    if (response.statusCode < 200 || response.statusCode >= 300) {
      final problem = _tryDecodeProblem(response.body);
      if (response.statusCode == 401 && problem?.code == 'session_revoked') {
        _accessToken = null;
        _sessionRevokedHandler?.call();
      }
      throw ApiException.response(
        statusCode: response.statusCode,
        problem: problem,
      );
    }
  }

  Uri _resolve(String path) {
    final normalizedBase = baseUri.toString().replaceFirst(RegExp(r'/+$'), '');
    final normalizedPath = path.replaceFirst(RegExp(r'^/+'), '');
    return Uri.parse('$normalizedBase/$normalizedPath');
  }

  static Uri _validateBaseUri(Uri value) {
    if (!value.hasScheme || !value.hasAuthority) {
      throw ArgumentError.value(value, 'baseUri', 'Must be an absolute URI.');
    }
    if (value.scheme != 'http' && value.scheme != 'https') {
      throw ArgumentError.value(value, 'baseUri', 'Must use HTTP or HTTPS.');
    }
    if (value.hasQuery || value.hasFragment) {
      throw ArgumentError.value(
        value,
        'baseUri',
        'Must not include a query or fragment.',
      );
    }
    return value;
  }

  static Map<String, Object?> _decodeObject(String body) {
    final decoded = jsonDecode(body);
    if (decoded is! Map<String, Object?>) {
      throw const FormatException('Expected a JSON object.');
    }
    return decoded;
  }

  static ApiProblem? _tryDecodeProblem(String body) {
    try {
      return ApiProblem.fromJson(_decodeObject(body));
    } on FormatException {
      return null;
    }
  }

  void close() => _httpClient.close();
}
