import 'dart:convert';

import 'package:api_client/api_client.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:test/test.dart';

void main() {
  test('decodes real progress and sends authenticated locale', () async {
    var expectedLimit = '25';
    var expectedOffset = '0';
    final client = ApiClient(
      baseUri: Uri.parse('http://localhost:8000/api/v1'),
      httpClient: MockClient((request) async {
        expect(request.url.path, '/api/v1/me/progress/dashboard');
        expect(request.url.queryParameters['locale'], 'ar');
        expect(request.url.queryParameters['subject_limit'], expectedLimit);
        expect(request.url.queryParameters['subject_offset'], expectedOffset);
        expect(request.headers['Authorization'], 'Bearer test-token');
        return http.Response.bytes(
            utf8.encode(jsonEncode({
              'overview': {
                'books_opened': 1,
                'reading_documents': 1,
                'reading_average_percent': 50.0,
                'completed_lessons': 2,
                'quiz_attempts': 1,
                'quiz_average_percent': 75.0,
                'questions_solved': 4,
                'correct_answers': 3,
                'wrong_answers': 1,
                'study_sessions': 2,
                'study_duration_seconds': 90,
                'ai_usage_count': 1,
              },
              'subjects': [
                {
                  'subject_id': 'subject-1',
                  'subject_name': 'رياضيات',
                  'completed_lessons': 2,
                  'available_lessons': 3,
                  'books_opened': 1,
                  'reading_documents': 1,
                  'reading_average_percent': 50.0,
                  'quiz_attempts': 1,
                  'quiz_average_percent': 75.0,
                  'questions_solved': 4,
                  'correct_answers': 3,
                  'wrong_answers': 1,
                  'study_duration_seconds': 90,
                }
              ],
              'subjects_total': 1,
              'subjects_next_offset': null,
              'week_start': '2026-10-12',
              'weekly_study': [
                {
                  'day': '2026-10-12',
                  'study_duration_seconds': 90,
                  'sessions': 2,
                }
              ],
              'recent_quizzes': [
                {
                  'attempt_id': 'attempt-1',
                  'quiz_id': 'quiz-1',
                  'title': 'اختبار',
                  'percentage': 75.0,
                  'passed': true,
                  'submitted_at': '2026-10-12T10:00:00Z',
                  'time_spent_seconds': 120,
                }
              ],
              'weak_topics': [
                {
                  'subject_id': 'subject-1',
                  'chapter_id': null,
                  'subject_name': 'رياضيات',
                  'chapter_name': null,
                  'questions_solved': 4,
                  'correct_answers': 1,
                  'wrong_answers': 3,
                  'accuracy_percent': 25.0,
                }
              ],
            })),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'});
      }),
    );
    client.setAccessToken('test-token');
    final dashboard = await client.getProgressDashboard(locale: 'ar');
    expect(dashboard.overview.booksOpened, 1);
    expect(dashboard.overview.studyDurationSeconds, 90);
    expect(dashboard.subjects.single.subjectName, 'رياضيات');
    expect(dashboard.recentQuizzes.single.percentage, 75.0);
    expect(dashboard.weakTopics.single.wrongAnswers, 3);
    expectedLimit = '100';
    expectedOffset = '25';
    await client.getProgressDashboard(
        locale: 'ar', subjectLimit: 100, subjectOffset: 25);
    client.close();
  });

  test('lesson completion uses server state for both mutations', () async {
    var completed = false;
    final client = ApiClient(
      baseUri: Uri.parse('http://localhost:8000/api/v1'),
      httpClient: MockClient((request) async {
        expect(request.url.path, '/api/v1/me/lessons/lesson-1/completion');
        expect(request.headers['Authorization'], 'Bearer test-token');
        if (request.method == 'PUT') completed = true;
        if (request.method == 'DELETE') completed = false;
        return http.Response(
            jsonEncode({
              'content_id': 'lesson-1',
              'completed': completed,
              'completed_at': completed ? '2026-10-12T10:00:00Z' : null,
            }),
            200);
      }),
    );
    client.setAccessToken('test-token');
    expect((await client.getLessonCompletion('lesson-1')).completed, false);
    expect(
        (await client.setLessonCompletion('lesson-1', true)).completed, true);
    expect(
        (await client.setLessonCompletion('lesson-1', false)).completed, false);
    client.close();
  });
}
