import 'package:student_mobile/features/assistant/domain/ai_entities.dart';

abstract interface class AIRepository {
  Future<AIAvailability> getCapabilities();

  Future<AIConversationPage> listConversations({String? cursor});

  Future<AIConversationDetail> createConversation({
    String? title,
    required AIPurpose purpose,
  });

  Future<AIConversationDetail> getConversation(String conversationId);

  Future<AIMessageExchange> sendMessage(
    String conversationId, {
    required String content,
    List<AIContextInput> context = const [],
    RAGScope? ragScope,
  });

  Future<void> clearConversation(String conversationId);
}
