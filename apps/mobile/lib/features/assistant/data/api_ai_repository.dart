import 'package:api_client/api_client.dart';
import 'package:student_mobile/features/assistant/domain/ai_entities.dart';
import 'package:student_mobile/features/assistant/domain/ai_repository.dart';

final class ApiAIRepository implements AIRepository {
  const ApiAIRepository(this._client);

  final ApiClient _client;

  @override
  Future<AIAvailability> getCapabilities() async {
    final value = await _client.getAiCapabilities();
    return AIAvailability(
      available: value.available,
      providerName: value.providerName,
      modelName: value.modelName,
      reasonCode: value.reasonCode,
      capabilities: value.capabilities.map(AIPurpose.fromApi).toSet(),
      ragAvailable: value.ragAvailable,
      embeddingProviderName: value.embeddingProviderName,
      embeddingModelName: value.embeddingModelName,
      embeddingModelVersion: value.embeddingModelVersion,
      ragReasonCode: value.ragReasonCode,
    );
  }

  @override
  Future<AIConversationPage> listConversations({String? cursor}) async {
    final page = await _client.listAiConversations(cursor: cursor, limit: 50);
    return AIConversationPage(
      items: page.items.map(_conversation).toList(growable: false),
      nextCursor: page.nextCursor,
    );
  }

  @override
  Future<AIConversationDetail> createConversation({
    String? title,
    required AIPurpose purpose,
  }) async {
    return _detail(
      await _client.createAiConversation(
        title: title,
        purpose: purpose.apiValue,
      ),
    );
  }

  @override
  Future<AIConversationDetail> getConversation(String conversationId) async {
    return _detail(await _client.getAiConversation(conversationId));
  }

  @override
  Future<AIMessageExchange> sendMessage(
    String conversationId, {
    required String content,
    List<AIContextInput> context = const [],
    RAGScope? ragScope,
  }) async {
    try {
      final value = await _client.sendAiMessage(
        conversationId,
        content: content,
        context: context
            .map(
              (item) => AIContextInputDto(
                label: item.label,
                content: item.content,
                sourceId: item.sourceId,
              ),
            )
            .toList(growable: false),
        ragScope: ragScope == null
            ? null
            : ragScope.subjectId != null
                ? RAGScopeInputDto.subject(ragScope.subjectId!)
                : RAGScopeInputDto.content(ragScope.contentIds),
      );
      return AIMessageExchange(
        userMessage: _message(value.userMessage),
        assistantMessage: _message(value.assistantMessage),
      );
    } on ApiException catch (error) {
      throw AIRequestFailure(error.problem?.code);
    }
  }

  @override
  Future<void> clearConversation(String conversationId) {
    return _client.clearAiConversation(conversationId);
  }

  AIConversationDetail _detail(AIConversationDetailDto value) {
    return AIConversationDetail(
      conversation: _conversation(value.summary),
      messages: value.messages.map(_message).toList(growable: false),
    );
  }

  AIConversation _conversation(AIConversationSummaryDto value) {
    return AIConversation(
      id: value.id,
      title: value.title,
      purpose: AIPurpose.fromApi(value.purpose),
      messageCount: value.messageCount,
      lastMessagePreview: value.lastMessagePreview,
      createdAt: value.createdAt,
      updatedAt: value.updatedAt,
    );
  }

  AIMessage _message(AIMessageDto value) {
    if (value.role != 'user' && value.role != 'assistant') {
      throw FormatException('Unknown AI message role "${value.role}".');
    }
    return AIMessage(
      id: value.id,
      sequence: value.sequence,
      isAssistant: value.role == 'assistant',
      content: value.content,
      providerName: value.providerName,
      modelName: value.modelName,
      createdAt: value.createdAt,
      citations: value.citations
          .map(
            (item) => AICitation(
              sourceOrder: item.sourceOrder,
              chunkId: item.chunkId,
              contentId: item.contentId,
              contentFileId: item.contentFileId,
              sourceTitle: item.sourceTitle,
              locale: item.locale,
              pageStart: item.pageStart,
              pageEnd: item.pageEnd,
              excerpt: item.excerpt,
            ),
          )
          .toList(growable: false),
    );
  }
}
