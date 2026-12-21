import 'dart:convert';

import 'package:api_client/api_client.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:test/test.dart';

void main() {
  test('admin refresh tolerates a slow cold browser fetch', () async {
    final transport = MockClient((_) async {
      await Future<void>.delayed(const Duration(milliseconds: 30));
      return http.Response('', 401);
    });
    final client = ApiClient(
      baseUri: Uri.parse('http://localhost:8000/api/v1'),
      httpClient: transport,
      requestTimeout: const Duration(milliseconds: 5),
    );

    await expectLater(
      client.refreshAdminSession(),
      throwsA(
        isA<ApiException>().having((error) => error.statusCode, 'status', 401),
      ),
    );
    client.close();
  });

  test('admin dashboard parses stored counts and sends bearer auth', () async {
    final transport = MockClient((request) async {
      expect(request.url.path, '/api/v1/admin/dashboard');
      expect(request.headers['Authorization'], 'Bearer admin-token');
      return _json({
        'generated_at': '2026-10-23T12:00:00Z',
        'active_window_start': '2026-09-23T12:00:00Z',
        'inventory': {
          'total_students': 5,
          'active_students': 3,
          'subjects': 2,
          'books': 1,
          'summaries': 0,
          'questions': 4,
          'quizzes': 1,
          'completed_quizzes': 7,
          'study_duration_seconds': 5400,
          'indexed_ai_sources': 2,
        },
        'daily_activity': [
          {
            'day': '2026-10-23',
            'reading_updates': 2,
            'quiz_submissions': 1,
            'ai_responses': 0,
            'study_duration_seconds': 1800,
          },
        ],
        'recent_activity': [
          {
            'id': 'event-1',
            'actor_id': 'admin-1',
            'action': 'POST',
            'route': '/admin/content',
            'target_id': null,
            'occurred_at': '2026-10-23T11:00:00Z',
          },
        ],
      });
    });
    final client = _client(transport)..setAccessToken('admin-token');

    final dashboard = await client.getAdminDashboard();

    expect(dashboard.inventory.totalStudents, 5);
    expect(dashboard.inventory.activeStudents, 3);
    expect(dashboard.inventory.completedQuizzes, 7);
    expect(dashboard.inventory.studyDurationSeconds, 5400);
    expect(dashboard.inventory.indexedAiSources, 2);
    expect(dashboard.dailyActivity.single.readingUpdates, 2);
    expect(dashboard.dailyActivity.single.studyDurationSeconds, 1800);
    expect(dashboard.recentActivity.single.route, '/admin/content');
    client.close();
  });

  test('admin users use scoped search, pagination and authenticated writes',
      () async {
    final paths = <String>[];
    final transport = MockClient((request) async {
      expect(request.headers['Authorization'], 'Bearer admin-token');
      paths.add(request.url.path);
      if (request.method == 'GET') {
        expect(request.url.queryParameters['role'], 'student');
        expect(request.url.queryParameters['q'], 'Amina');
        expect(request.url.queryParameters['cursor'], 'page-2');
        expect(request.url.queryParameters['limit'], '10');
        return _json({
          'items': [_user()],
          'next_cursor': null
        });
      }
      if (request.method == 'POST') {
        final body = jsonDecode(request.body) as Map<String, Object?>;
        expect(body['role'], 'student');
        expect(body['password'], 'secure password one');
        expect(body['password_confirmation'], 'secure password one');
        return _json(_user(), status: 201);
      }
      if (request.method == 'PATCH') {
        expect(jsonDecode(request.body), {'status': 'disabled'});
        return _json({..._user(), 'status': 'disabled'});
      }
      expect(request.method, 'DELETE');
      return http.Response('', 204);
    });
    final client = _client(transport)..setAccessToken('admin-token');

    final page = await client.listAdminUsers(
      role: 'student',
      query: 'Amina',
      cursor: 'page-2',
      limit: 10,
    );
    final created = await client.createAdminUser(
      email: 'amina@example.com',
      displayName: 'Amina',
      password: 'secure password one',
      passwordConfirmation: 'secure password one',
      role: 'student',
    );
    final disabled = await client.updateAdminUser('user-1', status: 'disabled');
    await client.deleteAdminUser('user-1');

    expect(page.items.single.email, 'amina@example.com');
    expect(created.roles, ['student']);
    expect(disabled.status, 'disabled');
    expect(paths, everyElement(startsWith('/api/v1/admin/users')));
    client.close();
  });

  test('admin question import sends the selected real format and locale',
      () async {
    final transport = MockClient((request) async {
      expect(request.method, 'POST');
      expect(request.url.path, '/api/v1/admin/questions/import');
      expect(request.headers['Authorization'], 'Bearer admin-token');
      final body = jsonDecode(request.body) as Map<String, Object?>;
      expect(body['format'], 'csv');
      expect(body['locale'], 'ar');
      expect(body['content'], startsWith('subject_id,question_text'));
      return _json({'created_count': 0, 'questions': []}, status: 201);
    });
    final client = _client(transport)..setAccessToken('admin-token');

    final result = await client.importAdminQuestions(
      format: 'csv',
      locale: 'ar',
      content: 'subject_id,question_text\nsubject-1,سؤال',
    );

    expect(result.createdCount, 0);
    expect(result.questions, isEmpty);
    client.close();
  });
}

ApiClient _client(http.Client transport) => ApiClient(
      baseUri: Uri.parse('http://localhost:8000/api/v1'),
      httpClient: transport,
    );

http.Response _json(Map<String, Object?> value, {int status = 200}) =>
    http.Response(jsonEncode(value), status);

Map<String, Object?> _user() => {
      'id': 'user-1',
      'email': 'amina@example.com',
      'display_name': 'Amina',
      'status': 'active',
      'roles': ['student'],
      'preferred_ui_locale': 'en',
      'preferred_content_locale': 'ar',
      'created_at': '2026-10-23T09:00:00Z',
      'updated_at': '2026-10-23T09:00:00Z',
    };
