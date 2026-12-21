import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:student_mobile/core/network/api_providers.dart';
import 'package:student_mobile/features/assistant/data/api_ai_repository.dart';
import 'package:student_mobile/features/assistant/domain/ai_entities.dart';
import 'package:student_mobile/features/assistant/domain/ai_repository.dart';

final aiRepositoryProvider = Provider<AIRepository>((ref) {
  return ApiAIRepository(ref.watch(apiClientProvider));
});

final aiAvailabilityProvider = FutureProvider<AIAvailability>((ref) {
  return ref.watch(aiRepositoryProvider).getCapabilities();
});

final aiConversationsProvider =
    FutureProvider<List<AIConversation>>((ref) async {
  final repository = ref.watch(aiRepositoryProvider);
  final conversations = <AIConversation>[];
  String? cursor;
  for (var pageNumber = 0; pageNumber < 100; pageNumber += 1) {
    final page = await repository.listConversations(cursor: cursor);
    conversations.addAll(page.items);
    cursor = page.nextCursor;
    if (cursor == null) return List.unmodifiable(conversations);
  }
  throw StateError(
      'AI conversation pagination exceeded the client safety limit.');
});
