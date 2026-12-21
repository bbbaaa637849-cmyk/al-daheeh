import 'dart:convert';
import 'dart:typed_data';

import 'package:api_client/api_client.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:test/test.dart';

void main() {
  test('serializes educational search filters and parses localized content',
      () async {
    final transport = MockClient((request) async {
      expect(request.method, 'GET');
      expect(request.url.path, '/api/v1/content');
      expect(request.url.queryParameters, {
        'locale': 'ar',
        'limit': '10',
        'kind': 'book',
        'subject_id': 'subject-1',
        'category_id': 'category-1',
        'q': 'algebra',
      });
      expect(request.headers['Authorization'], 'Bearer access-token');
      return _jsonResponse(_contentPage(), 200);
    });
    final client = _client(transport)..setAccessToken('access-token');

    final page = await client.listContent(
      locale: 'ar',
      kind: 'book',
      subjectId: 'subject-1',
      categoryId: 'category-1',
      query: '  algebra  ',
      limit: 10,
    );

    expect(page.items.single.title, 'كتاب الجبر');
    expect(page.items.single.files.single.pageCount, 42);
    client.close();
  });

  test('admin create serializes translations and publication state', () async {
    final transport = MockClient((request) async {
      expect(request.method, 'POST');
      expect(request.url.path, '/api/v1/admin/subjects');
      final body = jsonDecode(request.body) as Map<String, Object?>;
      expect(body['status'], 'published');
      expect(body['sort_order'], 2);
      expect((body['translations'] as List<Object?>).length, 2);
      return _jsonResponse(_adminSubject(), 201);
    });
    final client = _client(transport)..setAccessToken('admin-token');

    final created = await client.createAdminSubject(
      translations: const [
        NamedTranslationInput(locale: 'en', name: 'Mathematics'),
        NamedTranslationInput(locale: 'ar', name: 'الرياضيات'),
      ],
      status: 'published',
      sortOrder: 2,
    );

    expect(created.status, 'published');
    expect(created.translations.last.name, 'الرياضيات');
    client.close();
  });

  test('PDF upload uses authenticated multipart form data', () async {
    final transport = MockClient((request) async {
      expect(request.method, 'POST');
      expect(request.url.path, '/api/v1/admin/content/content-1/files');
      expect(request.headers['Authorization'], 'Bearer admin-token');
      expect(request.headers['content-type'],
          startsWith('multipart/form-data; boundary='));
      expect(request.body, contains('filename="lesson.pdf"'));
      expect(request.body, contains('application/pdf'));
      expect(request.body, contains('primary_pdf'));
      return _jsonResponse(_document(), 201);
    });
    final client = _client(transport)..setAccessToken('admin-token');

    final document = await client.uploadContentPdf(
      contentId: 'content-1',
      filename: 'lesson.pdf',
      bytes: Uint8List.fromList('%PDF-1.7'.codeUnits),
      locale: 'en',
    );

    expect(document.originalFilename, 'lesson.pdf');
    expect(document.mimeType, 'application/pdf');
    client.close();
  });
}

ApiClient _client(http.Client transport) => ApiClient(
      baseUri: Uri.parse('http://localhost:8000/api/v1'),
      httpClient: transport,
    );

http.Response _jsonResponse(Map<String, Object?> body, int status) =>
    http.Response.bytes(
      utf8.encode(jsonEncode(body)),
      status,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );

Map<String, Object?> _contentPage() => {
      'items': [
        {
          'id': 'content-1',
          'kind': 'book',
          'subject_id': 'subject-1',
          'chapter_id': null,
          'category_id': 'category-1',
          'locale': 'ar',
          'available_locales': ['ar', 'en'],
          'title': 'كتاب الجبر',
          'description': 'كتاب تعليمي',
          'body': null,
          'files': [_document()],
          'is_favorite': false,
        },
      ],
      'next_cursor': null,
    };

Map<String, Object?> _adminSubject() => {
      'id': 'subject-1',
      'status': 'published',
      'sort_order': 2,
      'translations': [
        {'locale': 'en', 'name': 'Mathematics', 'description': null},
        {'locale': 'ar', 'name': 'الرياضيات', 'description': null},
      ],
      'subject_id': null,
    };

Map<String, Object?> _document() => {
      'association_id': 'association-1',
      'file_id': 'file-1',
      'locale': 'en',
      'purpose': 'primary_pdf',
      'sort_order': 0,
      'original_filename': 'lesson.pdf',
      'mime_type': 'application/pdf',
      'size_bytes': 1024,
      'sha256':
          'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa',
      'page_count': 42,
      'text_available': true,
    };
