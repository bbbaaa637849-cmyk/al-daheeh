import 'dart:convert';
import 'dart:async';
import 'dart:typed_data';

import 'package:api_client/api_client.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:test/test.dart';

void main() {
  test('parses the liveness response from the versioned API', () async {
    final transport = MockClient((request) async {
      expect(
          request.url.toString(), 'http://localhost:8000/api/v1/health/live');
      expect(request.headers['Accept'], 'application/json');
      return http.Response(
        jsonEncode({
          'status': 'ok',
          'service': 'Student Learning API',
          'version': '0.1.0',
        }),
        200,
      );
    });
    final client = ApiClient(
      baseUri: Uri.parse('http://localhost:8000/api/v1/'),
      httpClient: transport,
    );

    final result = await client.checkLiveness();

    expect(result.isHealthy, isTrue);
    expect(result.service, 'Student Learning API');
    expect(result.version, '0.1.0');
    client.close();
  });

  test('returns structured problem details for failed requests', () async {
    final transport = MockClient(
      (_) async => http.Response(
        jsonEncode({
          'type': 'https://local.invalid/problems/service-unavailable',
          'title': 'Service unavailable',
          'status': 503,
          'code': 'service_unavailable',
          'detail': 'The database is not available.',
          'request_id': 'request-1',
        }),
        503,
      ),
    );
    final client = ApiClient(
      baseUri: Uri.parse('http://localhost:8000/api/v1'),
      httpClient: transport,
    );

    await expectLater(
      client.checkLiveness(),
      throwsA(
        isA<ApiException>()
            .having((error) => error.statusCode, 'statusCode', 503)
            .having(
              (error) => error.problem?.code,
              'problem code',
              'service_unavailable',
            ),
      ),
    );
    client.close();
  });

  test('rejects a non-HTTP base URI', () {
    expect(
      () => ApiClient(baseUri: Uri.parse('file:///tmp/api')),
      throwsArgumentError,
    );
  });

  test('serializes login and parses the authenticated user and tokens',
      () async {
    final transport = MockClient((request) async {
      expect(request.url.path, '/api/v1/auth/login');
      expect(request.method, 'POST');
      expect(
        jsonDecode(request.body),
        {'email': 'student@example.com', 'password': 'secure password'},
      );
      return http.Response(jsonEncode(_authenticationBody()), 200);
    });
    final client = ApiClient(
      baseUri: Uri.parse('http://localhost:8000/api/v1'),
      httpClient: transport,
    );

    final result = await client.login(
      email: 'student@example.com',
      password: 'secure password',
    );

    expect(result.user.displayName, 'Student');
    expect(result.user.roles, ['student']);
    expect(result.tokens.accessToken, 'access-token');
    expect(result.tokens.refreshToken, 'refresh-token');
    client.close();
  });

  test('sends device metadata and manages active sessions', () async {
    final requests = <http.Request>[];
    final transport = MockClient((request) async {
      requests.add(request);
      if (request.url.path.endsWith('/auth/login')) {
        return http.Response(jsonEncode(_authenticationBody()), 200);
      }
      if (request.method == 'GET') {
        return http.Response(
          jsonEncode({
            'items': [
              {
                'id': 'session-1',
                'device_name': 'Android phone',
                'platform': 'android',
                'os_version': '15',
                'approx_location': null,
                'last_active_at': '2026-11-14T12:00:00Z',
                'expires_at': '2026-12-14T12:00:00Z',
                'created_at': '2026-11-14T11:00:00Z',
                'is_current': true,
              },
            ],
            'active_count': 1,
          }),
          200,
        );
      }
      return http.Response('', 204);
    });
    final client = ApiClient(
      baseUri: Uri.parse('http://localhost:8000/api/v1'),
      httpClient: transport,
    )..setAccessToken('access-token');

    await client.login(
      email: 'student@example.com',
      password: 'secure password',
      device: const DeviceMetadata(
        installationId: 'installation-1',
        deviceName: 'Android phone',
        platform: 'android',
        osVersion: '15',
      ),
    );
    final sessions = await client.listActiveSessions();
    await client.revokeActiveSession('session-2');
    await client.revokeOtherActiveSessions();

    expect(jsonDecode(requests.first.body), {
      'email': 'student@example.com',
      'password': 'secure password',
      'installation_id': 'installation-1',
      'device_name': 'Android phone',
      'platform': 'android',
      'os_version': '15',
    });
    expect(sessions.activeCount, 1);
    expect(sessions.items.single.isCurrent, isTrue);
    expect(requests[2].url.path, '/api/v1/me/sessions/session-2');
    expect(requests[3].url.path, '/api/v1/me/sessions/others');
    client.close();
  });

  test('reports a server-revoked session to the application', () async {
    final transport = MockClient((_) async => http.Response(
          jsonEncode({
            'type': 'https://local.invalid/problems/session-revoked',
            'title': 'Session revoked',
            'status': 401,
            'code': 'session_revoked',
            'detail': 'This session is no longer active.',
            'request_id': 'request-1',
          }),
          401,
        ));
    var revokedCalls = 0;
    final client = ApiClient(
      baseUri: Uri.parse('http://localhost:8000/api/v1'),
      httpClient: transport,
    )
      ..setAccessToken('access-token')
      ..setSessionRevokedHandler(() => revokedCalls += 1);

    await expectLater(client.getCurrentUser(), throwsA(isA<ApiException>()));

    expect(revokedCalls, 1);
    client.close();
  });

  test('uploads and downloads the protected profile avatar', () async {
    var requestCount = 0;
    final transport = MockClient((request) async {
      requestCount += 1;
      expect(request.headers['Authorization'], 'Bearer access-token');
      expect(request.url.path, '/api/v1/users/me/avatar');
      if (requestCount == 1) {
        expect(request.method, 'PUT');
        expect(
            request.headers['Content-Type'], startsWith('multipart/form-data'));
        final multipartBody = latin1.decode(request.bodyBytes);
        expect(multipartBody, contains('filename="avatar.png"'));
        expect(
            multipartBody.toLowerCase(), contains('content-type: image/png'));
        final user = Map<String, Object?>.from(
          _authenticationBody()['user']! as Map<String, Object?>,
        )..['avatar_updated_at'] = '2026-11-14T10:00:00Z';
        return http.Response(jsonEncode(user), 200);
      }
      expect(request.method, 'GET');
      return http.Response.bytes([1, 2, 3], 200);
    });
    final client = ApiClient(
      baseUri: Uri.parse('http://localhost:8000/api/v1'),
      httpClient: transport,
    )..setAccessToken('access-token');

    final user = await client.uploadCurrentUserAvatar(
      filename: 'avatar.png',
      contentType: 'image/png',
      bytes: Uint8List.fromList([1, 2, 3]),
    );
    final avatar = await client.downloadCurrentUserAvatar();

    expect(user.avatarUpdatedAt, DateTime.utc(2026, 11, 14, 10));
    expect(avatar, [1, 2, 3]);
    client.close();
  });

  test('serializes password reset request and confirmation', () async {
    final requests = <http.Request>[];
    final transport = MockClient((request) async {
      requests.add(request);
      return http.Response('', requests.length == 1 ? 202 : 204);
    });
    final client = ApiClient(
      baseUri: Uri.parse('http://localhost:8000/api/v1'),
      httpClient: transport,
    );

    await client.requestPasswordReset(email: 'student@example.com');
    await client.confirmPasswordReset(
      email: 'student@example.com',
      code: '1234567890',
      password: 'new correct horse battery staple',
      passwordConfirmation: 'new correct horse battery staple',
    );

    expect(requests[0].url.path, '/api/v1/auth/password-reset/request');
    expect(jsonDecode(requests[0].body), {'email': 'student@example.com'});
    expect(requests[1].url.path, '/api/v1/auth/password-reset/confirm');
    expect(jsonDecode(requests[1].body), {
      'email': 'student@example.com',
      'code': '1234567890',
      'password': 'new correct horse battery staple',
      'password_confirmation': 'new correct horse battery staple',
    });
    client.close();
  });

  test('planner sends authenticated dates and maps dashboard and task page',
      () async {
    final paths = <String>[];
    final transport = MockClient((request) async {
      paths.add(request.url.path);
      expect(request.headers['Authorization'], 'Bearer access-token');
      if (request.url.path.endsWith('/dashboard')) {
        expect(request.url.queryParameters['today'], '2026-10-16');
        return http.Response(
            jsonEncode({
              'today': '2026-10-16',
              'today_count': 1,
              'overdue_count': 0,
              'completed_count': 2,
              'weekly_completed_count': 2,
              'weekly_total_count': 3,
              'weekly_progress_percent': 67,
              'weekly_study_seconds': 1800,
              'active_session': null,
            }),
            200);
      }
      expect(request.url.queryParameters['from_date'], '2026-10-16');
      return http.Response(
          jsonEncode({
            'items': [
              {
                'id': 'task-1',
                'title': 'Fractions',
                'notes': null,
                'subject_id': null,
                'chapter_id': null,
                'priority': 'high',
                'estimated_minutes': 45,
                'due_date': '2026-10-16',
                'status': 'pending',
                'completed_at': null,
                'created_at': '2026-10-16T08:00:00Z',
                'updated_at': '2026-10-16T08:00:00Z',
              }
            ],
            'total': 1,
            'limit': 50,
            'offset': 0,
          }),
          200);
    });
    final client = ApiClient(
        baseUri: Uri.parse('http://localhost:8000/api/v1'),
        httpClient: transport)
      ..setAccessToken('access-token');

    final dashboard = await client.getPlannerDashboard(
        today: '2026-10-16', utcOffsetMinutes: 120);
    final page = await client.listStudyTasks(
      today: '2026-10-16',
      fromDate: '2026-10-16',
      toDate: '2026-10-16',
    );
    expect(dashboard.weeklyProgressPercent, 67);
    expect(dashboard.weeklyStudySeconds, 1800);
    expect(page.total, 1);
    expect(page.items.single.title, 'Fractions');
    expect(paths,
        ['/api/v1/me/study-planner/dashboard', '/api/v1/me/study-tasks']);
    client.close();
  });

  test('uses one refresh operation for concurrent unauthorized requests',
      () async {
    var refreshCalls = 0;
    var requestCalls = 0;
    final refreshCompleter = Completer<String?>();
    final transport = MockClient((request) async {
      requestCalls += 1;
      if (request.headers['Authorization'] == 'Bearer refreshed-access') {
        return http.Response(jsonEncode(_authenticationBody()['user']), 200);
      }
      return http.Response(
        jsonEncode({
          'type': 'https://local.invalid/problems/unauthorized',
          'title': 'Authentication failed',
          'status': 401,
          'code': 'unauthorized',
          'detail': 'Authentication is required.',
          'request_id': 'request-1',
        }),
        401,
      );
    });
    final client = ApiClient(
      baseUri: Uri.parse('http://localhost:8000/api/v1'),
      httpClient: transport,
    )..setAccessToken('expired-access');
    client.setTokenRefreshHandler(() {
      refreshCalls += 1;
      return refreshCompleter.future;
    });

    final first = client.getCurrentUser();
    final second = client.getCurrentUser();
    await Future<void>.delayed(Duration.zero);
    refreshCompleter.complete('refreshed-access');
    final users = await Future.wait([first, second]);

    expect(
        users.map((user) => user.email), everyElement('student@example.com'));
    expect(refreshCalls, 1);
    expect(requestCalls, 4);
    client.close();
  });

  test('serializes reading state and bookmark requests', () async {
    final requests = <http.Request>[];
    final transport = MockClient((request) async {
      requests.add(request);
      if (request.url.path.endsWith('/progress') && request.method == 'PUT') {
        expect(jsonDecode(request.body), {'current_page': 2});
        return http.Response(jsonEncode(_progressBody()), 200);
      }
      if (request.url.path.endsWith('/bookmarks')) {
        return http.Response(
          jsonEncode({
            'items': [_bookmarkBody()]
          }),
          200,
        );
      }
      if (request.method == 'DELETE') return http.Response('', 204);
      return http.Response(jsonEncode(_bookmarkBody()), 201);
    });
    final client = ApiClient(
      baseUri: Uri.parse('http://localhost:8000/api/v1'),
      httpClient: transport,
    )..setAccessToken('access-token');

    final progress = await client.saveReadingProgress(
      'association-1',
      currentPage: 2,
    );
    final bookmarks = await client.getPageBookmarks('association-1');
    final added = await client.addPageBookmark(
      'association-1',
      pageNumber: 2,
    );
    await client.removePageBookmark('association-1', pageNumber: 2);

    expect(progress.progressPercentage, 40);
    expect(bookmarks.single.pageNumber, 2);
    expect(added.contentFileId, 'association-1');
    expect(requests, hasLength(4));
    expect(
      requests.every(
        (request) => request.headers['Authorization'] == 'Bearer access-token',
      ),
      isTrue,
    );
    client.close();
  });

  test('downloads only bounded PDF responses with a valid signature', () async {
    final validTransport = MockClient(
      (_) async => http.Response(
        '%PDF-test',
        200,
        headers: {'content-type': 'application/pdf'},
      ),
    );
    final validClient = ApiClient(
      baseUri: Uri.parse('http://localhost:8000/api/v1'),
      httpClient: validTransport,
    );
    final bytes = await validClient.downloadPdf('file-1');
    expect(bytes.sublist(0, 2), [0x25, 0x50]);
    validClient.close();

    final invalidTransport = MockClient(
      (_) async => http.Response(
        'not a pdf',
        200,
        headers: {'content-type': 'application/pdf'},
      ),
    );
    final invalidClient = ApiClient(
      baseUri: Uri.parse('http://localhost:8000/api/v1'),
      httpClient: invalidTransport,
    );
    await expectLater(
      invalidClient.downloadPdf('file-1'),
      throwsA(isA<FormatException>()),
    );
    invalidClient.close();

    final oversizedTransport = MockClient(
      (_) async => http.Response(
        '%PDF-test',
        200,
        headers: {'content-type': 'application/pdf'},
      ),
    );
    final oversizedClient = ApiClient(
      baseUri: Uri.parse('http://localhost:8000/api/v1'),
      httpClient: oversizedTransport,
      maxDocumentBytes: 4,
    );
    await expectLater(
      oversizedClient.downloadPdf('file-1'),
      throwsA(isA<FormatException>()),
    );
    oversizedClient.close();
  });

  test('browses questions and submits answers with typed responses', () async {
    final requests = <http.Request>[];
    final transport = MockClient((request) async {
      requests.add(request);
      if (request.method == 'POST') {
        expect(jsonDecode(request.body), {
          'revision_id': 'revision-1',
          'answer': 'b',
        });
        return http.Response(
          jsonEncode({
            'attempt_id': 'attempt-1',
            'question_id': 'question-1',
            'revision_id': 'revision-1',
            'is_correct': true,
            'awarded_marks': 2,
            'marks': 2,
            'correct_answer': 'b',
            'explanation': 'Two plus two is four.',
          }),
          201,
        );
      }
      return http.Response(
        jsonEncode({
          'items': [
            {
              'id': 'question-1',
              'revision_id': 'revision-1',
              'subject_id': 'subject-1',
              'chapter_id': null,
              'lesson_id': null,
              'locale': 'en',
              'available_locales': ['en'],
              'difficulty': 'medium',
              'question_type': 'multiple_choice',
              'question_text': 'What is two plus two?',
              'options': [
                {'id': 'option-1', 'key': 'b', 'text': 'Four'},
              ],
              'marks': 2,
            }
          ],
          'next_cursor': null,
        }),
        200,
      );
    });
    final client = ApiClient(
      baseUri: Uri.parse('http://localhost:8000/api/v1'),
      httpClient: transport,
    )..setAccessToken('access-token');

    final page = await client.listQuestions(
      locale: 'en',
      difficulty: 'medium',
    );
    final result = await client.submitQuestionAnswer(
      questionId: page.items.single.id,
      revisionId: page.items.single.revisionId,
      answer: 'b',
      locale: 'en',
    );

    expect(page.items.single.questionText, 'What is two plus two?');
    expect(result.isCorrect, isTrue);
    expect(result.explanation, 'Two plus two is four.');
    expect(requests.first.url.queryParameters['difficulty'], 'medium');
    expect(requests.last.url.queryParameters['locale'], 'en');
    client.close();
  });

  test('serializes an admin question mutation without changing answer types',
      () async {
    late Map<String, Object?> body;
    final transport = MockClient((request) async {
      body = (jsonDecode(request.body) as Map).cast<String, Object?>();
      return http.Response(jsonEncode(_adminQuestionBody()), 201);
    });
    final client = ApiClient(
      baseUri: Uri.parse('http://localhost:8000/api/v1'),
      httpClient: transport,
    )..setAccessToken('admin-access');
    final input = QuestionMutationInputDto(
      subjectId: 'subject-1',
      chapterId: null,
      lessonId: null,
      difficulty: 'easy',
      questionType: 'true_false',
      translations: const [
        QuestionTranslationInputDto(
          locale: 'en',
          questionText: 'Two is even.',
          explanation: 'Two divides evenly by two.',
        ),
      ],
      options: const [],
      correctAnswer: true,
      marks: 1,
      status: 'published',
    );

    final created = await client.createAdminQuestion(input);

    expect(body['correct_answer'], isTrue);
    expect(created.correctAnswer, isTrue);
    expect(created.version, 1);
    client.close();
  });
}

Map<String, Object?> _adminQuestionBody() => {
      'id': 'question-1',
      'subject_id': 'subject-1',
      'chapter_id': null,
      'lesson_id': null,
      'difficulty': 'easy',
      'question_type': 'true_false',
      'status': 'published',
      'current_revision_id': 'revision-1',
      'version': 1,
      'translations': [
        {
          'locale': 'en',
          'question_text': 'Two is even.',
          'explanation': 'Two divides evenly by two.',
        }
      ],
      'options': <Object?>[],
      'correct_answer': true,
      'marks': 1,
      'created_by': 'admin-1',
      'created_at': '2026-09-13T10:00:00Z',
      'updated_at': '2026-09-13T10:00:00Z',
      'published_at': '2026-09-13T10:00:00Z',
    };

Map<String, Object?> _progressBody() => {
      'content_file_id': 'association-1',
      'last_page': 2,
      'furthest_page': 2,
      'page_count': 5,
      'progress_percentage': 40.0,
      'updated_at': '2026-08-27T12:00:00Z',
    };

Map<String, Object?> _bookmarkBody() => {
      'id': 'bookmark-1',
      'content_file_id': 'association-1',
      'page_number': 2,
      'created_at': '2026-08-27T12:00:00Z',
    };

Map<String, Object?> _authenticationBody() {
  return {
    'user': {
      'id': '4c85ac2d-7cd4-4511-9b54-d47a8e5ea6d4',
      'email': 'student@example.com',
      'display_name': 'Student',
      'status': 'active',
      'roles': ['student'],
      'preferred_ui_locale': 'en',
      'preferred_content_locale': 'ar',
      'avatar_updated_at': null,
      'created_at': '2026-08-26T10:00:00Z',
      'updated_at': '2026-08-26T10:00:00Z',
    },
    'tokens': {
      'access_token': 'access-token',
      'refresh_token': 'refresh-token',
      'token_type': 'Bearer',
      'expires_in': 900,
    },
  };
}
