enum AIPurpose {
  general('general'),
  explainConcept('explain_concept'),
  summarizeContent('summarize_content'),
  practiceQuestions('practice_questions'),
  explainMistake('explain_mistake'),
  mathSteps('math_steps'),
  analyzeContent('analyze_content');

  const AIPurpose(this.apiValue);
  final String apiValue;

  static AIPurpose fromApi(String value) {
    return AIPurpose.values.firstWhere(
      (purpose) => purpose.apiValue == value,
      orElse: () => throw FormatException('Unknown AI purpose "$value".'),
    );
  }
}

final class AIAvailability {
  const AIAvailability({
    required this.available,
    required this.providerName,
    required this.modelName,
    required this.reasonCode,
    required this.capabilities,
    this.ragAvailable = false,
    this.embeddingProviderName = 'disabled',
    this.embeddingModelName,
    this.embeddingModelVersion,
    this.ragReasonCode,
  });

  final bool available;
  final String providerName;
  final String? modelName;
  final String? reasonCode;
  final Set<AIPurpose> capabilities;
  final bool ragAvailable;
  final String embeddingProviderName;
  final String? embeddingModelName;
  final String? embeddingModelVersion;
  final String? ragReasonCode;
}

final class RAGScope {
  const RAGScope.subject({required this.subjectId, required this.label})
      : contentIds = const [];

  const RAGScope.content({required this.contentIds, required this.label})
      : subjectId = null;

  final String? subjectId;
  final List<String> contentIds;
  final String label;
}

final class AICitation {
  const AICitation({
    required this.sourceOrder,
    required this.chunkId,
    required this.contentId,
    required this.contentFileId,
    required this.sourceTitle,
    required this.locale,
    required this.pageStart,
    required this.pageEnd,
    required this.excerpt,
  });

  final int sourceOrder;
  final String? chunkId;
  final String? contentId;
  final String? contentFileId;
  final String sourceTitle;
  final String locale;
  final int? pageStart;
  final int? pageEnd;
  final String excerpt;
}

final class AIMessage {
  const AIMessage({
    required this.id,
    required this.sequence,
    required this.isAssistant,
    required this.content,
    required this.providerName,
    required this.modelName,
    required this.createdAt,
    this.citations = const [],
  });

  final String id;
  final int sequence;
  final bool isAssistant;
  final String content;
  final String? providerName;
  final String? modelName;
  final DateTime createdAt;
  final List<AICitation> citations;
}

final class AIConversation {
  const AIConversation({
    required this.id,
    required this.title,
    required this.purpose,
    required this.messageCount,
    required this.lastMessagePreview,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String title;
  final AIPurpose purpose;
  final int messageCount;
  final String? lastMessagePreview;
  final DateTime createdAt;
  final DateTime updatedAt;
}

final class AIConversationPage {
  const AIConversationPage({required this.items, required this.nextCursor});
  final List<AIConversation> items;
  final String? nextCursor;
}

final class AIConversationDetail {
  const AIConversationDetail({
    required this.conversation,
    required this.messages,
  });

  final AIConversation conversation;
  final List<AIMessage> messages;

  AIConversationDetail copyWith({List<AIMessage>? messages}) {
    return AIConversationDetail(
      conversation: conversation,
      messages: messages ?? this.messages,
    );
  }
}

final class AIContextInput {
  const AIContextInput({
    required this.label,
    required this.content,
    this.sourceId,
  });

  final String label;
  final String content;
  final String? sourceId;
}

final class AIMessageExchange {
  const AIMessageExchange({
    required this.userMessage,
    required this.assistantMessage,
  });

  final AIMessage userMessage;
  final AIMessage assistantMessage;
}

final class AIRequestFailure implements Exception {
  const AIRequestFailure(this.code);

  final String? code;
}
