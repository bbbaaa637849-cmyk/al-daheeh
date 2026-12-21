final class AICapabilityDto {
  const AICapabilityDto({
    required this.available,
    required this.providerName,
    required this.modelName,
    required this.reasonCode,
    required this.capabilities,
    required this.ragAvailable,
    required this.embeddingProviderName,
    required this.embeddingModelName,
    required this.embeddingModelVersion,
    required this.ragReasonCode,
  });

  factory AICapabilityDto.fromJson(Map<String, Object?> json) {
    return AICapabilityDto(
      available: _boolean(json, 'available'),
      providerName: _string(json, 'provider_name'),
      modelName: _nullableString(json, 'model_name'),
      reasonCode: _nullableString(json, 'reason_code'),
      capabilities: _stringList(json, 'capabilities'),
      ragAvailable: _boolean(json, 'rag_available'),
      embeddingProviderName: _string(json, 'embedding_provider_name'),
      embeddingModelName: _nullableString(json, 'embedding_model_name'),
      embeddingModelVersion: _nullableString(json, 'embedding_model_version'),
      ragReasonCode: _nullableString(json, 'rag_reason_code'),
    );
  }

  final bool available;
  final String providerName;
  final String? modelName;
  final String? reasonCode;
  final List<String> capabilities;
  final bool ragAvailable;
  final String embeddingProviderName;
  final String? embeddingModelName;
  final String? embeddingModelVersion;
  final String? ragReasonCode;
}

final class RAGScopeInputDto {
  const RAGScopeInputDto.subject(this.subjectId) : contentIds = const [];

  const RAGScopeInputDto.content(this.contentIds) : subjectId = null;

  final String? subjectId;
  final List<String> contentIds;

  Map<String, Object?> toJson() => {
        if (subjectId != null) 'subject_id': subjectId,
        if (contentIds.isNotEmpty) 'content_ids': contentIds,
      };
}

final class AIContextInputDto {
  const AIContextInputDto({
    required this.label,
    required this.content,
    this.sourceId,
  });

  final String label;
  final String content;
  final String? sourceId;

  Map<String, Object?> toJson() => {
        'label': label,
        'content': content,
        if (sourceId != null) 'source_id': sourceId,
      };
}

final class AIMessageDto {
  const AIMessageDto({
    required this.id,
    required this.sequence,
    required this.role,
    required this.content,
    required this.providerName,
    required this.modelName,
    required this.createdAt,
    required this.citations,
  });

  factory AIMessageDto.fromJson(Map<String, Object?> json) {
    return AIMessageDto(
      id: _string(json, 'id'),
      sequence: _integer(json, 'sequence'),
      role: _string(json, 'role'),
      content: _string(json, 'content'),
      providerName: _nullableString(json, 'provider_name'),
      modelName: _nullableString(json, 'model_name'),
      createdAt: _dateTime(json, 'created_at'),
      citations: _objectList(json, 'citations')
          .map(AICitationDto.fromJson)
          .toList(growable: false),
    );
  }

  final String id;
  final int sequence;
  final String role;
  final String content;
  final String? providerName;
  final String? modelName;
  final DateTime createdAt;
  final List<AICitationDto> citations;
}

final class AICitationDto {
  const AICitationDto({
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

  factory AICitationDto.fromJson(Map<String, Object?> json) {
    return AICitationDto(
      sourceOrder: _integer(json, 'source_order'),
      chunkId: _nullableString(json, 'chunk_id'),
      contentId: _nullableString(json, 'content_id'),
      contentFileId: _nullableString(json, 'content_file_id'),
      sourceTitle: _string(json, 'source_title'),
      locale: _string(json, 'locale'),
      pageStart: _nullableInteger(json, 'page_start'),
      pageEnd: _nullableInteger(json, 'page_end'),
      excerpt: _string(json, 'excerpt'),
    );
  }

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

final class RAGIngestionDto {
  const RAGIngestionDto({
    required this.id,
    required this.contentId,
    required this.sourceKind,
    required this.sourceId,
    required this.locale,
    required this.sourceSha256,
    required this.status,
    required this.chunkCount,
    required this.embeddingProviderName,
    required this.embeddingModelName,
    required this.embeddingModelVersion,
    required this.errorCode,
    required this.errorDetail,
    required this.createdAt,
    required this.startedAt,
    required this.completedAt,
  });

  factory RAGIngestionDto.fromJson(Map<String, Object?> json) {
    return RAGIngestionDto(
      id: _string(json, 'id'),
      contentId: _string(json, 'content_id'),
      sourceKind: _string(json, 'source_kind'),
      sourceId: _string(json, 'source_id'),
      locale: _string(json, 'locale'),
      sourceSha256: _string(json, 'source_sha256'),
      status: _string(json, 'status'),
      chunkCount: _integer(json, 'chunk_count'),
      embeddingProviderName: _nullableString(json, 'embedding_provider_name'),
      embeddingModelName: _nullableString(json, 'embedding_model_name'),
      embeddingModelVersion: _nullableString(json, 'embedding_model_version'),
      errorCode: _nullableString(json, 'error_code'),
      errorDetail: _nullableString(json, 'error_detail'),
      createdAt: _dateTime(json, 'created_at'),
      startedAt: _nullableDateTime(json, 'started_at'),
      completedAt: _nullableDateTime(json, 'completed_at'),
    );
  }

  final String id;
  final String contentId;
  final String sourceKind;
  final String sourceId;
  final String locale;
  final String sourceSha256;
  final String status;
  final int chunkCount;
  final String? embeddingProviderName;
  final String? embeddingModelName;
  final String? embeddingModelVersion;
  final String? errorCode;
  final String? errorDetail;
  final DateTime createdAt;
  final DateTime? startedAt;
  final DateTime? completedAt;
}

final class RAGContentStatusDto {
  const RAGContentStatusDto({required this.contentId, required this.items});

  factory RAGContentStatusDto.fromJson(Map<String, Object?> json) {
    return RAGContentStatusDto(
      contentId: _string(json, 'content_id'),
      items: _objectList(json, 'items')
          .map(RAGIngestionDto.fromJson)
          .toList(growable: false),
    );
  }

  final String contentId;
  final List<RAGIngestionDto> items;
}

final class AIConversationSummaryDto {
  const AIConversationSummaryDto({
    required this.id,
    required this.title,
    required this.purpose,
    required this.messageCount,
    required this.lastMessagePreview,
    required this.createdAt,
    required this.updatedAt,
  });

  factory AIConversationSummaryDto.fromJson(Map<String, Object?> json) {
    return AIConversationSummaryDto(
      id: _string(json, 'id'),
      title: _string(json, 'title'),
      purpose: _string(json, 'purpose'),
      messageCount: _integer(json, 'message_count'),
      lastMessagePreview: _nullableString(json, 'last_message_preview'),
      createdAt: _dateTime(json, 'created_at'),
      updatedAt: _dateTime(json, 'updated_at'),
    );
  }

  final String id;
  final String title;
  final String purpose;
  final int messageCount;
  final String? lastMessagePreview;
  final DateTime createdAt;
  final DateTime updatedAt;
}

final class AIConversationPageDto {
  const AIConversationPageDto({required this.items, required this.nextCursor});

  factory AIConversationPageDto.fromJson(Map<String, Object?> json) {
    return AIConversationPageDto(
      items: _objectList(json, 'items')
          .map(AIConversationSummaryDto.fromJson)
          .toList(growable: false),
      nextCursor: _nullableString(json, 'next_cursor'),
    );
  }

  final List<AIConversationSummaryDto> items;
  final String? nextCursor;
}

final class AIConversationDetailDto {
  const AIConversationDetailDto({
    required this.summary,
    required this.messages,
  });

  factory AIConversationDetailDto.fromJson(Map<String, Object?> json) {
    return AIConversationDetailDto(
      summary: AIConversationSummaryDto.fromJson(json),
      messages: _objectList(json, 'messages')
          .map(AIMessageDto.fromJson)
          .toList(growable: false),
    );
  }

  final AIConversationSummaryDto summary;
  final List<AIMessageDto> messages;
}

final class AIMessageExchangeDto {
  const AIMessageExchangeDto({
    required this.userMessage,
    required this.assistantMessage,
  });

  factory AIMessageExchangeDto.fromJson(Map<String, Object?> json) {
    return AIMessageExchangeDto(
      userMessage: AIMessageDto.fromJson(_object(json, 'user_message')),
      assistantMessage:
          AIMessageDto.fromJson(_object(json, 'assistant_message')),
    );
  }

  final AIMessageDto userMessage;
  final AIMessageDto assistantMessage;
}

String _string(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is! String) {
    throw FormatException('Expected "$key" to be a string.');
  }
  return value;
}

String? _nullableString(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value == null) return null;
  if (value is! String) {
    throw FormatException('Expected "$key" to be a string or null.');
  }
  return value;
}

bool _boolean(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is! bool) {
    throw FormatException('Expected "$key" to be a boolean.');
  }
  return value;
}

int _integer(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is! int) {
    throw FormatException('Expected "$key" to be an integer.');
  }
  return value;
}

int? _nullableInteger(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value == null) return null;
  if (value is! int) {
    throw FormatException('Expected "$key" to be an integer or null.');
  }
  return value;
}

DateTime _dateTime(Map<String, Object?> json, String key) {
  final value = _string(json, key);
  final parsed = DateTime.tryParse(value);
  if (parsed == null) {
    throw FormatException('Expected "$key" to be an ISO-8601 date.');
  }
  return parsed;
}

DateTime? _nullableDateTime(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value == null) return null;
  if (value is! String) {
    throw FormatException('Expected "$key" to be a date string or null.');
  }
  final parsed = DateTime.tryParse(value);
  if (parsed == null) {
    throw FormatException('Expected "$key" to be an ISO-8601 date.');
  }
  return parsed;
}

Map<String, Object?> _object(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is! Map<String, Object?>) {
    throw FormatException('Expected "$key" to be an object.');
  }
  return value;
}

List<Map<String, Object?>> _objectList(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is! List<Object?>) {
    throw FormatException('Expected "$key" to be an array.');
  }
  return value.map((item) {
    if (item is! Map<String, Object?>) {
      throw FormatException('Expected every "$key" item to be an object.');
    }
    return item;
  }).toList(growable: false);
}

List<String> _stringList(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is! List<Object?> || value.any((item) => item is! String)) {
    throw FormatException('Expected "$key" to be a string array.');
  }
  return value.cast<String>().toList(growable: false);
}
