import 'dart:convert';

import 'package:api_client/api_client.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:test/test.dart';

void main() {
  test('parses AI capabilities and paginated conversation history', () async {
    final transport = MockClient((request) async {
      expect(request.headers['Authorization'], 'Bearer access-token');
      if (request.url.path.endsWith('/capabilities')) {
        return http.Response(
          jsonEncode({
            'available': false,
            'provider_name': 'disabled',
            'model_name': null,
            'reason_code': 'provider_not_configured',
            'capabilities': ['general', 'math_steps'],
            'rag_available': false,
            'embedding_provider_name': 'disabled',
            'embedding_model_name': null,
            'embedding_model_version': null,
            'rag_reason_code': 'provider_not_configured',
          }),
          200,
        );
      }
      expect(request.url.queryParameters, {'limit': '20'});
      return http.Response(
        jsonEncode({
          'items': [_summaryBody()],
          'next_cursor': 'next-page',
        }),
        200,
      );
    });
    final client = ApiClient(
      baseUri: Uri.parse('http://localhost:8000/api/v1'),
      httpClient: transport,
    )..setAccessToken('access-token');

    final capability = await client.getAiCapabilities();
    final history = await client.listAiConversations();

    expect(capability.available, isFalse);
    expect(capability.reasonCode, 'provider_not_configured');
    expect(capability.ragAvailable, isFalse);
    expect(history.items.single.title, 'Physics help');
    expect(history.nextCursor, 'next-page');
    client.close();
  });

  test('serializes conversation creation and context-aware messages', () async {
    final requests = <http.Request>[];
    final transport = MockClient((request) async {
      requests.add(request);
      if (request.url.path.endsWith('/conversations')) {
        expect(jsonDecode(request.body), {
          'title': 'Physics help',
          'purpose': 'explain_concept',
        });
        return http.Response(jsonEncode(_detailBody()), 201);
      }
      expect(jsonDecode(request.body), {
        'content': 'Explain gravity.',
        'context': [
          {
            'label': 'Lesson',
            'content': 'Objects attract each other.',
            'source_id': 'lesson-1',
          }
        ],
      });
      return http.Response(
        jsonEncode({
          'user_message':
              _messageBody(role: 'user', content: 'Explain gravity.'),
          'assistant_message': _messageBody(
            role: 'assistant',
            content: 'Gravity explanation.',
            sequence: 2,
          ),
        }),
        201,
      );
    });
    final client = ApiClient(
      baseUri: Uri.parse('http://localhost:8000/api/v1'),
      httpClient: transport,
    )..setAccessToken('access-token');

    final conversation = await client.createAiConversation(
      title: ' Physics help ',
      purpose: 'explain_concept',
    );
    final exchange = await client.sendAiMessage(
      conversation.summary.id,
      content: 'Explain gravity.',
      context: const [
        AIContextInputDto(
          label: 'Lesson',
          content: 'Objects attract each other.',
          sourceId: 'lesson-1',
        ),
      ],
    );

    expect(requests, hasLength(2));
    expect(exchange.assistantMessage.content, 'Gravity explanation.');
    client.close();
  });

  test('loads and clears one AI conversation', () async {
    final transport = MockClient((request) async {
      if (request.method == 'DELETE') return http.Response('', 204);
      return http.Response(jsonEncode(_detailBody()), 200);
    });
    final client = ApiClient(
      baseUri: Uri.parse('http://localhost:8000/api/v1'),
      httpClient: transport,
    )..setAccessToken('access-token');

    final detail = await client.getAiConversation('conversation-1');
    await client.clearAiConversation('conversation-1');

    expect(detail.messages.single.content, 'Question');
    client.close();
  });

  test('serializes RAG scope and parses citations', () async {
    final transport = MockClient((request) async {
      expect(jsonDecode(request.body), {
        'content': 'Explain the chain rule.',
        'context': <Object?>[],
        'rag_scope': {
          'content_ids': ['lesson-1'],
        },
      });
      return http.Response(
        jsonEncode({
          'user_message': _messageBody(
            role: 'user',
            content: 'Explain the chain rule.',
          ),
          'assistant_message': _messageBody(
            role: 'assistant',
            content: 'Use the derivative of the outer function.',
            sequence: 2,
            citations: [_citationBody()],
          ),
        }),
        201,
      );
    });
    final client = ApiClient(
      baseUri: Uri.parse('http://localhost:8000/api/v1'),
      httpClient: transport,
    )..setAccessToken('access-token');

    final exchange = await client.sendAiMessage(
      'conversation-1',
      content: 'Explain the chain rule.',
      ragScope: const RAGScopeInputDto.content(['lesson-1']),
    );

    expect(exchange.assistantMessage.citations.single.sourceOrder, 1);
    expect(exchange.assistantMessage.citations.single.pageStart, 8);
    client.close();
  });

  test('loads, processes, and removes admin RAG state', () async {
    final requests = <http.Request>[];
    final transport = MockClient((request) async {
      requests.add(request);
      if (request.method == 'DELETE') return http.Response('', 204);
      if (request.method == 'POST') {
        expect(jsonDecode(request.body), {'force': true});
      }
      return http.Response(jsonEncode(_ragStatusBody()), 200);
    });
    final client = ApiClient(
      baseUri: Uri.parse('http://localhost:8000/api/v1'),
      httpClient: transport,
    )..setAccessToken('access-token');

    final status = await client.getAdminRagStatus('lesson-1');
    final processed = await client.processAdminRag('lesson-1', force: true);
    await client.removeAdminRag('lesson-1');

    expect(status.items.single.status, 'completed');
    expect(processed.items.single.embeddingModelVersion, 'digest-v1');
    expect(requests.map((item) => item.method), ['GET', 'POST', 'DELETE']);
    client.close();
  });

  test('rejects malformed AI message timestamps', () {
    expect(
      () => AIMessageDto.fromJson(
        _messageBody(role: 'user', content: 'Question')
          ..['created_at'] = 'not-a-date',
      ),
      throwsFormatException,
    );
  });
}

Map<String, Object?> _summaryBody() => {
      'id': 'conversation-1',
      'title': 'Physics help',
      'purpose': 'explain_concept',
      'message_count': 1,
      'last_message_preview': 'Question',
      'created_at': '2026-08-27T12:00:00Z',
      'updated_at': '2026-08-27T12:01:00Z',
    };

Map<String, Object?> _detailBody() => {
      ..._summaryBody(),
      'messages': [_messageBody(role: 'user', content: 'Question')],
    };

Map<String, Object?> _messageBody({
  required String role,
  required String content,
  int sequence = 1,
  List<Map<String, Object?>> citations = const [],
}) =>
    {
      'id': 'message-$sequence',
      'sequence': sequence,
      'role': role,
      'content': content,
      'provider_name': role == 'assistant' ? 'test-fake' : null,
      'model_name': role == 'assistant' ? 'test-model' : null,
      'created_at': '2026-08-27T12:00:00Z',
      'citations': citations,
    };

Map<String, Object?> _citationBody() => {
      'source_order': 1,
      'chunk_id': 'chunk-1',
      'content_id': 'lesson-1',
      'content_file_id': null,
      'source_title': 'Differentiation',
      'locale': 'en',
      'page_start': 8,
      'page_end': 8,
      'excerpt': 'The chain rule differentiates a composite function.',
    };

Map<String, Object?> _ragStatusBody() => {
      'content_id': 'lesson-1',
      'items': [
        {
          'id': 'ingestion-1',
          'content_id': 'lesson-1',
          'source_kind': 'body',
          'source_id': 'translation-1',
          'locale': 'en',
          'source_sha256': 'abc123',
          'status': 'completed',
          'chunk_count': 2,
          'embedding_provider_name': 'ollama',
          'embedding_model_name': 'nomic-embed-text',
          'embedding_model_version': 'digest-v1',
          'error_code': null,
          'error_detail': null,
          'created_at': '2026-09-05T10:00:00Z',
          'started_at': '2026-09-05T10:00:01Z',
          'completed_at': '2026-09-05T10:00:02Z',
        },
      ],
    };
