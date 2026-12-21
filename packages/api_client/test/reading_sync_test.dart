import 'dart:convert';

import 'package:api_client/api_client.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:test/test.dart';

void main() {
  test('syncReadingState serializes payload and parses authoritative result',
      () async {
    late Map<String, Object?> sentBody;
    final mockClient = MockClient((request) async {
      expect(request.method, 'POST');
      expect(request.url.path, '/api/v1/me/reading/cf-1/sync');
      expect(request.headers['authorization'], 'Bearer token-1');
      sentBody = Map<String, Object?>.from(
        jsonDecode(request.body) as Map,
      );
      return http.Response(
        jsonEncode({
          'client_mutation_id': 'mut-1',
          'applied': true,
          'progress': {
            'content_file_id': 'cf-1',
            'last_page': 2,
            'furthest_page': 5,
            'page_count': 10,
            'progress_percentage': 50.0,
            'updated_at': '2026-12-01T12:00:00Z',
          },
          'bookmarks': [
            {
              'id': 'bm-1',
              'content_file_id': 'cf-1',
              'page_number': 5,
              'created_at': '2026-12-01T12:00:00Z',
            },
          ],
        }),
        200,
        headers: {'content-type': 'application/json'},
      );
    });

    final client = ApiClient(
      baseUri: Uri.parse('http://127.0.0.1:8000/api/v1'),
      httpClient: mockClient,
    )..setAccessToken('token-1');
    final result = await client.syncReadingState(
      'cf-1',
      ReadingStateSyncRequestDto(
        clientMutationId: 'mut-1',
        lastPage: 2,
        furthestPage: 5,
        clientUpdatedAt: DateTime.utc(2026, 12, 1, 11, 59),
        bookmarkOperations: [
          BookmarkSyncOperationDto(
            pageNumber: 5,
            action: BookmarkSyncAction.add,
            clientTimestamp: DateTime.utc(2026, 12, 1, 11, 58),
          ),
        ],
      ),
    );

    expect(sentBody['client_mutation_id'], 'mut-1');
    expect(sentBody['furthest_page'], 5);
    expect((sentBody['bookmark_operations'] as List).length, 1);
    expect(result.applied, isTrue);
    expect(result.progress.furthestPage, 5);
    expect(result.bookmarks.single.pageNumber, 5);
  });
}
