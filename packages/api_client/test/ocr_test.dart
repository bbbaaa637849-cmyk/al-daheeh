import 'dart:convert';

import 'package:api_client/api_client.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:test/test.dart';

void main() {
  test('triggerFileOcr and searchFileOcr serialize and parse responses',
      () async {
    final mockHttp = MockClient((request) async {
      if (request.method == 'POST' &&
          request.url.path == '/api/v1/admin/files/file-1/ocr') {
        return http.Response(
          jsonEncode({
            'file_id': 'file-1',
            'text_available': false,
            'ocr_status': 'queued',
            'ocr_page_count': 0,
            'error_detail': null,
          }),
          202,
          headers: {'content-type': 'application/json'},
        );
      }
      if (request.method == 'GET' &&
          request.url.path == '/api/v1/files/file-1/ocr-search') {
        expect(request.url.queryParameters['q'], 'نيوتن');
        return http.Response(
          jsonEncode({
            'file_id': 'file-1',
            'query': 'نيوتن',
            'matches': [
              {'page_number': 2, 'snippet': 'قانون نيوتن الأول للحركة'},
            ],
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      }
      return http.Response('not found', 404);
    });

    final client = ApiClient(
      baseUri: Uri.parse('http://127.0.0.1:8000/api/v1'),
      httpClient: mockHttp,
    )..setAccessToken('token');

    final queued = await client.triggerFileOcr('file-1');
    expect(queued.ocrStatus, 'queued');
    expect(queued.textAvailable, isFalse);

    final results = await client.searchFileOcr('file-1', query: 'نيوتن');
    expect(results.matches, hasLength(1));
    expect(results.matches.single.pageNumber, 2);
  });
}
