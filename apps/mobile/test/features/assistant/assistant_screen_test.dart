import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:student_mobile/features/assistant/domain/ai_entities.dart';
import 'package:student_mobile/features/assistant/domain/ai_repository.dart';
import 'package:student_mobile/features/assistant/presentation/assistant_providers.dart';
import 'package:student_mobile/features/assistant/presentation/assistant_screen.dart';
import 'package:student_mobile/features/catalog/domain/catalog_entities.dart';
import 'package:student_mobile/features/catalog/domain/catalog_repository.dart';
import 'package:student_mobile/features/catalog/presentation/catalog_controller.dart';
import 'package:student_mobile/features/workspace/domain/workspace_entities.dart';
import 'package:student_mobile/features/workspace/domain/workspace_repository.dart';
import 'package:student_mobile/features/workspace/presentation/workspace_providers.dart';
import 'package:student_mobile/l10n/generated/app_localizations.dart';

void main() {
  testWidgets('shows real loading, unavailable, and empty states',
      (tester) async {
    final repository = _FakeAIRepository(
      availability: _availability(available: false),
    )..historyCompleter = Completer<AIConversationPage>();
    await _pump(tester, repository: repository);

    await tester.tap(find.byKey(const Key('assistantHistoryButton')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text('Previous conversations'), findsOneWidget);
    repository.historyCompleter!.complete(
      const AIConversationPage(items: [], nextCursor: null),
    );
    await tester.pumpAndSettle();

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('aiUnavailableState')), findsOneWidget);
    await tester.tap(find.byKey(const Key('assistantHistoryButton')));
    await tester.pumpAndSettle();
    expect(find.text('Start your first conversation with da7hee7.'),
        findsOneWidget);
  });

  testWidgets('capability request failure leaves welcome and chat usable',
      (tester) async {
    final repository = _FakeAIRepository(availability: _availability())
      ..availabilityError = true;
    await _pump(tester, repository: repository);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('aiUnavailableState')), findsOneWidget);
    expect(find.byKey(const Key('sendWelcomeMessage')), findsOneWidget);

    await tester.tap(find.byKey(const Key('newConversationButton')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('aiUnavailableState')), findsOneWidget);
    expect(find.byKey(const Key('aiMessageField')), findsOneWidget);
  });

  testWidgets('renders conversation history and honest error retry state',
      (tester) async {
    final repository = _FakeAIRepository(
      availability: _availability(),
      conversations: [_conversation()],
    );
    await _pump(tester, repository: repository);
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('assistantHistoryButton')));
    await tester.pumpAndSettle();

    expect(find.text('Physics help'), findsOneWidget);
    expect(find.text('Previous answer'), findsOneWidget);

    repository.historyError = true;
    await tester.pumpWidget(const SizedBox.shrink());
    await _pump(tester, repository: repository);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('assistantHistoryButton')));
    await tester.pumpAndSettle();
    expect(
        find.text('Conversation history could not be loaded.'), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);
  });

  testWidgets('new conversation opens chat directly without choosing a type',
      (tester) async {
    final repository = _FakeAIRepository(availability: _availability());
    await _pump(tester, repository: repository);
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('newConversationButton')));
    await tester.pumpAndSettle();
    expect(repository.createdTitle, isNull);
    expect(repository.createdPurpose, AIPurpose.general);
    expect(find.byKey(const Key('conversationPurposeField')), findsNothing);
    expect(find.text('da7hee7'), findsOneWidget);
    expect(find.text('Ask the first question in this conversation.'),
        findsOneWidget);
  });

  testWidgets('welcome attachment opens the chat context input directly',
      (tester) async {
    final repository = _FakeAIRepository(availability: _availability());
    await _pump(tester, repository: repository);
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Add context'));
    await tester.pumpAndSettle();

    expect(repository.createdPurpose, AIPurpose.general);
    expect(find.byKey(const Key('aiContextField')), findsOneWidget);
    expect(find.byKey(const Key('conversationPurposeField')), findsNothing);
  });

  testWidgets('quick action creates and sends a real first question',
      (tester) async {
    final repository = _FakeAIRepository(availability: _availability());
    await _pump(tester, repository: repository, locale: const Locale('ar'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('assistantPrompt-2')));
    await tester.pumpAndSettle();

    expect(repository.createdPurpose, AIPurpose.mathSteps);
    expect(repository.sentContent, 'حل مسألة خطوة بخطوة');
    expect(find.text('Local answer'), findsOneWidget);
  });

  testWidgets('history search filters stored conversations', (tester) async {
    final repository =
        _FakeAIRepository(availability: _availability(), conversations: [
      _conversation(title: 'Physics help'),
      _conversation(id: 'conversation-2', title: 'Algebra help')
    ]);
    await _pump(tester, repository: repository);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('assistantHistoryButton')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('aiHistorySearch')), 'Algebra');
    await tester.pumpAndSettle();

    expect(find.text('Algebra help'), findsOneWidget);
    expect(find.text('Physics help'), findsNothing);
  });

  testWidgets('chat history can open a new general conversation directly',
      (tester) async {
    final repository = _FakeAIRepository(availability: _availability());
    await _pumpChat(tester, repository: repository);
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('chatHistoryButton')));
    await tester.pumpAndSettle();
    expect(find.text('Previous conversations'), findsOneWidget);
    await tester.tap(find.byTooltip('New conversation'));
    await tester.pumpAndSettle();

    expect(repository.createdPurpose, AIPurpose.general);
    expect(find.byKey(const Key('aiMessageField')), findsOneWidget);
    expect(find.byKey(const Key('conversationPurposeField')), findsNothing);
  });

  testWidgets('sends context, displays both messages, and copies the response',
      (tester) async {
    final repository = _FakeAIRepository(availability: _availability());
    await _pumpChat(tester, repository: repository);
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('toggleAiContext')));
    await tester.pump();
    await tester.enterText(
        find.byKey(const Key('aiContextField')), 'Newton lesson');
    await tester.enterText(
        find.byKey(const Key('aiMessageField')), 'Explain gravity');
    await tester.tap(find.byKey(const Key('sendAiMessage')));
    await tester.pumpAndSettle();

    expect(repository.sentContent, 'Explain gravity');
    expect(repository.sentContext.single.content, 'Newton lesson');
    expect(find.text('Explain gravity'), findsOneWidget);
    expect(find.text('Local answer'), findsOneWidget);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (_) async => null);
    addTearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null),
    );
    await tester.tap(find.byTooltip('Copy response'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Response copied.'), findsOneWidget);
  });

  testWidgets(
      'shows send failures and clears a conversation after confirmation',
      (tester) async {
    final repository = _FakeAIRepository(
      availability: _availability(),
      messages: [_assistantMessage()],
    )..sendError = true;
    await _pumpChat(tester, repository: repository);
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('aiMessageField')), 'Question');
    await tester.tap(find.byKey(const Key('sendAiMessage')));
    await tester.pumpAndSettle();
    expect(find.textContaining('could not be sent'), findsOneWidget);

    await tester.tap(find.byKey(const Key('clearConversationButton')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('confirmClearConversation')));
    await tester.pumpAndSettle();
    expect(repository.clearCalls, 1);
    expect(find.text('Ask the first question in this conversation.'),
        findsOneWidget);
  });

  testWidgets('assistant UI follows Arabic RTL direction', (tester) async {
    final repository = _FakeAIRepository(
      availability: _availability(available: false),
    );
    await _pump(
      tester,
      repository: repository,
      locale: const Locale('ar'),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('أهلاً بك مع da7hee7'), findsOneWidget);
    expect(find.textContaining('مساعدك الدراسي'), findsOneWidget);
    final directionality = tester.widget<Directionality>(
      find.byType(Directionality).first,
    );
    expect(directionality.textDirection, TextDirection.rtl);
  });

  testWidgets('English chat mirrors bubbles and keeps send on the right',
      (tester) async {
    final repository = _FakeAIRepository(
      availability: _availability(),
      messages: [_userMessage(), _assistantMessage()],
    );
    await _pumpChat(tester, repository: repository, locale: const Locale('en'));
    await tester.pumpAndSettle();
    final user = find.byKey(const Key('ai-message-user-message'));
    final assistant = find.byKey(const Key('ai-message-assistant-message'));
    expect(tester.getTopLeft(user).dx,
        greaterThan(tester.getTopLeft(assistant).dx));
    expect(
        tester.getCenter(find.byKey(const Key('sendAiMessage'))).dx,
        greaterThan(
            tester.getCenter(find.byKey(const Key('aiMessageField'))).dx));
    expect(find.textContaining('test-model'), findsNothing);
  });

  testWidgets('brands the assistant without showing provider details',
      (tester) async {
    final repository = _FakeAIRepository(
      availability: _availability(providerName: 'openrouter'),
    );
    await _pump(tester, repository: repository);
    await tester.pumpAndSettle();
    expect(find.textContaining('Welcome to da7hee7'), findsOneWidget);
    expect(find.textContaining('Your study companion'), findsOneWidget);
    expect(find.textContaining('openrouter'), findsNothing);
    expect(find.textContaining('OpenRouter'), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
    await _pump(tester, repository: repository, locale: const Locale('ar'));
    await tester.pumpAndSettle();
    expect(find.textContaining('مساعدك الدراسي'), findsOneWidget);
    expect(find.textContaining('OpenRouter'), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
    await _pumpChat(tester, repository: repository);
    await tester.pumpAndSettle();
    expect(find.textContaining('Your study companion'), findsOneWidget);
    expect(find.textContaining('OpenRouter'), findsNothing);
  });

  testWidgets('selects a subject RAG scope and sends it with the question',
      (tester) async {
    final repository = _FakeAIRepository(
      availability: _availability(ragAvailable: true),
    );
    await _pumpChat(
      tester,
      repository: repository,
      catalogRepository: _FakeCatalogRepository(),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('chooseRagScope')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('rag-subject-subject-1')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('ragScopeChip')), findsOneWidget);
    await tester.enterText(
      find.byKey(const Key('aiMessageField')),
      'Explain the chain rule',
    );
    await tester.tap(find.byKey(const Key('sendAiMessage')));
    await tester.pumpAndSettle();

    expect(repository.sentRagScope?.subjectId, 'subject-1');
    expect(repository.sentContext, isEmpty);
  });

  testWidgets('renders persisted educational citations', (tester) async {
    final citation = AICitation(
      sourceOrder: 1,
      chunkId: 'chunk-1',
      contentId: 'content-1',
      contentFileId: null,
      sourceTitle: 'Differentiation',
      locale: 'en',
      pageStart: 8,
      pageEnd: 8,
      excerpt: 'The chain rule differentiates composite functions.',
    );
    final repository = _FakeAIRepository(
      availability: _availability(),
      messages: [
        _assistantMessage(citations: [citation])
      ],
    );
    await _pumpChat(tester, repository: repository);
    await tester.pumpAndSettle();

    expect(find.text('Educational sources'), findsOneWidget);
    expect(find.textContaining('[S1] Differentiation'), findsOneWidget);
    await tester.tap(find.byKey(const Key('ai-citation-1')));
    await tester.pumpAndSettle();
    expect(find.text(citation.excerpt), findsOneWidget);
  });

  testWidgets('citation preview saves its real excerpt to personal notes',
      (tester) async {
    final citation = AICitation(
        sourceOrder: 1,
        chunkId: 'chunk-1',
        contentId: 'content-1',
        contentFileId: null,
        sourceTitle: 'Physics book',
        locale: 'en',
        pageStart: 14,
        pageEnd: 14,
        excerpt: 'Ohm law excerpt');
    final workspace = _FakeWorkspaceRepository();
    final repository =
        _FakeAIRepository(availability: _availability(), messages: [
      _assistantMessage(citations: [citation])
    ]);
    await _pumpChat(tester,
        repository: repository, workspaceRepository: workspace);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('ai-citation-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('saveCitation')));
    await tester.pumpAndSettle();

    expect(workspace.savedTitle, 'Physics book');
    expect(workspace.savedBody, 'Ohm law excerpt');
    expect(find.text('Saved to your personal space.'), findsOneWidget);
  });
}

Future<void> _pump(
  WidgetTester tester, {
  required _FakeAIRepository repository,
  Locale locale = const Locale('en'),
}) {
  tester.view.physicalSize = const Size(430, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  return tester.pumpWidget(
    ProviderScope(
      overrides: [aiRepositoryProvider.overrideWithValue(repository)],
      child: MaterialApp(
        locale: locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: const AssistantScreen(),
      ),
    ),
  );
}

Future<void> _pumpChat(
  WidgetTester tester, {
  required _FakeAIRepository repository,
  CatalogRepository? catalogRepository,
  WorkspaceRepository? workspaceRepository,
  Locale locale = const Locale('en'),
}) {
  tester.view.physicalSize = const Size(430, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  return tester.pumpWidget(
    ProviderScope(
      overrides: [
        aiRepositoryProvider.overrideWithValue(repository),
        if (catalogRepository != null)
          catalogRepositoryProvider.overrideWithValue(catalogRepository),
        if (catalogRepository != null)
          contentLocaleProvider.overrideWithValue('en'),
        if (workspaceRepository != null)
          workspaceRepositoryProvider.overrideWithValue(workspaceRepository),
      ],
      child: MaterialApp(
        locale: locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: const AIChatScreen(
          conversationId: 'conversation-1',
          initialTitle: 'Physics help',
        ),
      ),
    ),
  );
}

final class _FakeWorkspaceRepository implements WorkspaceRepository {
  String? savedTitle;
  String? savedBody;

  @override
  Future<PersonalNote> createNote(
      {required String title,
      required String body,
      String? contentId,
      String? contentFileId,
      int? pageNumber}) async {
    savedTitle = title;
    savedBody = body;
    return PersonalNote(
        id: 'note-1',
        title: title,
        body: body,
        contentId: contentId,
        contentFileId: contentFileId,
        pageNumber: pageNumber);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

AIAvailability _availability({
  bool available = true,
  bool ragAvailable = false,
  String? providerName,
}) =>
    AIAvailability(
      available: available,
      providerName: providerName ?? (available ? 'ollama' : 'disabled'),
      modelName: available ? 'local-model' : null,
      reasonCode: available ? null : 'provider_not_configured',
      capabilities: AIPurpose.values.toSet(),
      ragAvailable: ragAvailable,
    );

AIConversation _conversation(
        {String id = 'conversation-1', String title = 'Physics help'}) =>
    AIConversation(
      id: id,
      title: title,
      purpose: AIPurpose.explainConcept,
      messageCount: 1,
      lastMessagePreview: 'Previous answer',
      createdAt: DateTime.utc(2026, 8, 27),
      updatedAt: DateTime.utc(2026, 8, 27, 1),
    );

AIMessage _userMessage() => AIMessage(
      id: 'user-message',
      sequence: 1,
      isAssistant: false,
      content: 'Explain gravity',
      providerName: null,
      modelName: null,
      createdAt: DateTime.utc(2026, 8, 27),
    );

AIMessage _assistantMessage({List<AICitation> citations = const []}) =>
    AIMessage(
      id: 'assistant-message',
      sequence: 2,
      isAssistant: true,
      content: 'Local answer',
      providerName: 'test-fake',
      modelName: 'test-model',
      createdAt: DateTime.utc(2026, 8, 27),
      citations: citations,
    );

final class _FakeAIRepository implements AIRepository {
  _FakeAIRepository({
    required this.availability,
    this.conversations = const [],
    this.messages = const [],
  });

  final AIAvailability availability;
  List<AIConversation> conversations;
  List<AIMessage> messages;
  Completer<AIConversationPage>? historyCompleter;
  bool historyError = false;
  bool availabilityError = false;
  bool sendError = false;
  String? createdTitle;
  AIPurpose? createdPurpose;
  String? sentContent;
  List<AIContextInput> sentContext = const [];
  RAGScope? sentRagScope;
  int clearCalls = 0;

  @override
  Future<void> clearConversation(String conversationId) async {
    clearCalls += 1;
    messages = [];
  }

  @override
  Future<AIConversationDetail> createConversation({
    String? title,
    required AIPurpose purpose,
  }) async {
    createdTitle = title;
    createdPurpose = purpose;
    final conversation = _conversation(title: title ?? 'New conversation');
    conversations = [conversation, ...conversations];
    return AIConversationDetail(conversation: conversation, messages: const []);
  }

  @override
  Future<AIAvailability> getCapabilities() async {
    if (availabilityError) throw StateError('capabilities failed');
    return availability;
  }

  @override
  Future<AIConversationDetail> getConversation(String conversationId) async {
    return AIConversationDetail(
      conversation:
          conversations.isEmpty ? _conversation() : conversations.first,
      messages: messages,
    );
  }

  @override
  Future<AIConversationPage> listConversations({String? cursor}) async {
    if (historyError) throw StateError('history failed');
    if (historyCompleter != null) return historyCompleter!.future;
    return AIConversationPage(items: conversations, nextCursor: null);
  }

  @override
  Future<AIMessageExchange> sendMessage(
    String conversationId, {
    required String content,
    List<AIContextInput> context = const [],
    RAGScope? ragScope,
  }) async {
    if (sendError) throw StateError('send failed');
    sentContent = content;
    sentContext = context;
    sentRagScope = ragScope;
    final user = _userMessage();
    final assistant = _assistantMessage();
    messages = [...messages, user, assistant];
    return AIMessageExchange(userMessage: user, assistantMessage: assistant);
  }
}

final class _FakeCatalogRepository implements CatalogRepository {
  @override
  Future<CatalogPage<CatalogNamedItem>> listSubjects({
    required String locale,
  }) async {
    return const CatalogPage(
      items: [
        CatalogNamedItem(
          id: 'subject-1',
          name: 'Mathematics',
          description: null,
        ),
      ],
      nextCursor: null,
    );
  }

  @override
  Future<CatalogPage<CatalogContent>> listContent({
    required String locale,
    String? kind,
    String? subjectId,
    String? chapterId,
    String? categoryId,
    String? query,
  }) async {
    return const CatalogPage(
      items: [
        CatalogContent(
          id: 'content-1',
          kind: 'book',
          subjectId: 'subject-1',
          chapterId: null,
          categoryId: null,
          title: 'Calculus book',
          description: null,
          body: null,
          files: [],
          isFavorite: false,
        ),
      ],
      nextCursor: null,
    );
  }

  @override
  Future<CatalogPage<CatalogNamedItem>> listCategories({
    required String locale,
  }) =>
      throw UnimplementedError();

  @override
  Future<CatalogPage<CatalogNamedItem>> listChapters({
    required String subjectId,
    required String locale,
  }) =>
      throw UnimplementedError();

  @override
  Future<CatalogContent> getContent({
    required String contentId,
    required String locale,
  }) =>
      throw UnimplementedError();

  @override
  Future<CatalogLibrary> getLibrary({required String locale}) =>
      throw UnimplementedError();

  @override
  Future<CatalogPage<CatalogContent>> listFavoritesPage({
    required String locale,
    String? kind,
    String? query,
    String? cursor,
    int limit = 25,
  }) =>
      throw UnimplementedError();

  @override
  Future<CatalogPage<CatalogContent>> listRecentPage({
    required String locale,
    String? query,
    String? cursor,
    int limit = 25,
  }) =>
      throw UnimplementedError();

  @override
  Future<void> setFavorite({
    required String contentId,
    required bool favorite,
  }) =>
      throw UnimplementedError();
}
