import 'dart:convert';

import 'package:api_client/api_client.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:test/test.dart';

void main() {
  test('notes use bearer auth, search/pagination, and typed attachments',
      () async {
    final requests = <http.Request>[];
    final transport = MockClient((request) async {
      requests.add(request);
      expect(request.headers['Authorization'], 'Bearer student-token');
      if (request.method == 'POST') {
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        expect(body['content_file_id'], 'file-1');
        expect(body['page_number'], 2);
        return http.Response(jsonEncode(_note), 201);
      }
      return http.Response(
          jsonEncode({
            'items': [_note],
            'next_cursor': 'next-1',
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'});
    });
    final api = ApiClient(
      baseUri: Uri.parse('http://localhost:8000/api/v1'),
      httpClient: transport,
    )..setAccessToken('student-token');

    final created = await api.createPersonalNote(
      title: 'Proof',
      body: 'Remember the step',
      contentFileId: 'file-1',
      pageNumber: 2,
    );
    final page = await api.listPersonalNotes(query: 'proof', cursor: 'old');

    expect(created.pageNumber, 2);
    expect(page.items.single.title, 'Proof');
    expect(page.nextCursor, 'next-1');
    expect(requests.last.url.queryParameters['q'], 'proof');
    expect(requests.last.url.queryParameters['cursor'], 'old');
    api.close();
  });

  test('saved questions stay answer-free in the typed response', () async {
    final transport = MockClient((request) async {
      expect(request.url.path, '/api/v1/me/saved-questions');
      expect(request.url.queryParameters['locale'], 'ar');
      return http.Response(
          jsonEncode({
            'items': [
              {
                'id': 'question-1',
                'revision_id': 'revision-1',
                'subject_id': 'subject-1',
                'chapter_id': null,
                'lesson_id': null,
                'locale': 'ar',
                'available_locales': ['ar'],
                'difficulty': 'easy',
                'question_type': 'true_false',
                'question_text': 'سؤال؟',
                'options': <Object?>[],
                'marks': 1,
              }
            ],
            'next_cursor': null,
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'});
    });
    final api = ApiClient(
      baseUri: Uri.parse('http://localhost:8000/api/v1'),
      httpClient: transport,
    )..setAccessToken('student-token');

    final page = await api.listSavedQuestions(locale: 'ar');

    expect(page.items.single.questionText, 'سؤال؟');
    expect(page.items.single.questionType, 'true_false');
    api.close();
  });

  test('bookmarks carry the localized content title and page', () async {
    final transport = MockClient((request) async {
      expect(request.url.queryParameters['locale'], 'ar');
      return http.Response(
          jsonEncode({
            'items': [
              {
                'id': 'bookmark-1',
                'content_id': 'content-1',
                'content_title': 'كتاب الجبر',
                'content_file_id': 'file-1',
                'page_number': 2,
                'created_at': '2026-10-16T10:00:00Z',
              }
            ],
            'next_cursor': null,
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'});
    });
    final api = ApiClient(
      baseUri: Uri.parse('http://localhost:8000/api/v1'),
      httpClient: transport,
    )..setAccessToken('student-token');

    final page = await api.listWorkspaceBookmarks(locale: 'ar');

    expect(page.items.single.contentTitle, 'كتاب الجبر');
    expect(page.items.single.pageNumber, 2);
    api.close();
  });
}

final _note = {
  'id': 'note-1',
  'title': 'Proof',
  'body': 'Remember the step',
  'content_id': 'content-1',
  'content_file_id': 'file-1',
  'page_number': 2,
  'created_at': '2026-10-16T10:00:00Z',
  'updated_at': '2026-10-16T10:00:00Z',
};
