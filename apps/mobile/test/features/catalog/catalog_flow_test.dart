import 'dart:async';
import 'dart:typed_data';

import 'package:api_client/api_client.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:student_mobile/app/app.dart';
import 'package:student_mobile/features/assistant/domain/ai_entities.dart';
import 'package:student_mobile/features/assistant/domain/ai_repository.dart';
import 'package:student_mobile/features/assistant/presentation/assistant_providers.dart';
import 'package:student_mobile/features/auth/domain/auth_repository.dart';
import 'package:student_mobile/features/auth/domain/student_profile.dart';
import 'package:student_mobile/features/auth/presentation/auth_controller.dart';
import 'package:student_mobile/features/catalog/domain/catalog_entities.dart';
import 'package:student_mobile/features/catalog/domain/catalog_repository.dart';
import 'package:student_mobile/features/catalog/presentation/catalog_controller.dart';
import 'package:student_mobile/features/catalog/presentation/student_home_screen.dart';
import 'package:student_mobile/features/progress/data/progress_repository.dart';
import 'package:student_mobile/l10n/generated/app_localizations.dart';

const _student = StudentProfile(
  id: 'student-id',
  email: 'student@example.com',
  displayName: 'Student',
  roles: ['student'],
  preferredUiLocale: 'en',
  preferredContentLocale: 'en',
);

void main() {
  testWidgets('subjects screen renders real success and empty states',
      (tester) async {
    final repository = _CatalogFake(
      subjects: const [
        CatalogNamedItem(
          id: 'math',
          name: 'Mathematics',
          description: 'Published subject',
        ),
      ],
    );
    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('subject-math')), findsOneWidget);
    expect(find.byKey(const Key('openPlanner')), findsOneWidget);
    expect(find.byKey(const Key('homeProgressCard')), findsOneWidget);
    expect(find.byKey(const Key('homeTodayTasksSection')), findsOneWidget);
    expect(find.text('Mathematics'), findsOneWidget);

    repository.subjects = const [];
    final container = ProviderScope.containerOf(
      tester.element(find.byType(StudentApp)),
    );
    container.invalidate(subjectsProvider);
    await tester.pumpAndSettle();
    expect(
        find.text('No published subjects are available yet.'), findsOneWidget);
  });

  testWidgets('subjects screen renders loading and error states',
      (tester) async {
    final pending = Completer<CatalogPage<CatalogNamedItem>>();
    final repository = _CatalogFake(subjectFuture: pending.future);
    await tester.pumpWidget(_app(repository));
    await tester.pump(const Duration(milliseconds: 1800));
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    pending.completeError(StateError('offline'));
    await tester.pumpAndSettle();
    expect(
      find.text('Educational content could not be loaded. Try again.'),
      findsOneWidget,
    );
    expect(find.text('Retry'), findsOneWidget);
  });

  testWidgets('calculator tool opens the physical scientific interface',
      (tester) async {
    tester.view.physicalSize = const Size(430, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(_app(_CatalogFake()));
    await tester.runAsync(
      () => precacheImage(
        const AssetImage('assets/branding/al-daheeh-icon-v1.png'),
        tester.element(find.byType(StudentApp)),
      ),
    );
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.byKey(const Key('openCalculator')),
      260,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.drag(
      find.byType(CustomScrollView),
      const Offset(0, -220),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('openCalculator')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('physicalCalculatorBody')), findsOneWidget);
    expect(find.byKey(const Key('calculatorLcdDisplay')), findsOneWidget);
    expect(find.byKey(const Key('calculatorEvaluate')), findsOneWidget);
  });

  testWidgets('floating bottom navigation keeps its visual baseline',
      (tester) async {
    tester.view.physicalSize = const Size(430, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(_app(_CatalogFake()));
    await tester.runAsync(
      () => precacheImage(
        const AssetImage('assets/branding/al-daheeh-icon-v1.png'),
        tester.element(find.byType(StudentApp)),
      ),
    );
    await tester.pumpAndSettle();

    await expectLater(
      find.byKey(const Key('modernBottomNavigationGoldenBoundary')),
      matchesGoldenFile('goldens/floating_bottom_navigation.png'),
    );
  });

  testWidgets('explore screen searches and filters published content',
      (tester) async {
    const item = CatalogContent(
      id: 'book-1',
      kind: 'book',
      subjectId: 'math',
      chapterId: null,
      categoryId: null,
      title: 'Algebra essentials',
      description: 'A focused algebra guide.',
      body: null,
      files: [],
      isFavorite: false,
    );
    final repository = _CatalogFake(contentItems: const [item]);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          catalogRepositoryProvider.overrideWithValue(repository),
          contentLocaleProvider.overrideWithValue('en'),
        ],
        child: const MaterialApp(
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: ExploreContentScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Explore'), findsOneWidget);
    expect(find.byKey(const Key('content-book-1')), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('contentSearchField')),
      'algebra',
    );
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(repository.lastQuery, 'algebra');

    await tester.ensureVisible(find.text('Books'));
    await tester.tap(find.text('Books'));
    await tester.pumpAndSettle();
    expect(repository.lastKind, 'book');
  });

  testWidgets(
      'content detail starts an assistant conversation with its RAG scope',
      (tester) async {
    const content = CatalogContent(
      id: 'lesson-1',
      kind: 'lesson',
      subjectId: 'math',
      chapterId: null,
      categoryId: null,
      title: 'Chain rule',
      description: null,
      body: 'Composite functions use the chain rule.',
      files: [],
      isFavorite: false,
    );
    final catalog = _CatalogFake(content: content);
    final ai = _AssistantFake();
    final progress = _ProgressFake();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          catalogRepositoryProvider.overrideWithValue(catalog),
          contentLocaleProvider.overrideWithValue('en'),
          aiRepositoryProvider.overrideWithValue(ai),
          progressRepositoryProvider.overrideWithValue(progress),
        ],
        child: const MaterialApp(
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: ContentDetailScreen(contentId: 'lesson-1'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('askAssistantAboutContent')));
    await tester.pumpAndSettle();

    expect(ai.createdTitle, 'Chain rule');
    expect(find.byKey(const Key('ragScopeChip')), findsOneWidget);
    expect(find.text('1 selected sources'), findsOneWidget);
  });

  testWidgets('lesson completion follows persisted repository state',
      (tester) async {
    const lesson = CatalogContent(
      id: 'lesson-1',
      kind: 'lesson',
      subjectId: 'math',
      chapterId: null,
      categoryId: null,
      title: 'Fractions',
      description: null,
      body: 'A fraction is part of a whole.',
      files: [],
      isFavorite: false,
    );
    final progress = _ProgressFake();
    await tester.pumpWidget(ProviderScope(
      overrides: [
        catalogRepositoryProvider
            .overrideWithValue(_CatalogFake(content: lesson)),
        contentLocaleProvider.overrideWithValue('en'),
        progressRepositoryProvider.overrideWithValue(progress),
      ],
      child: const MaterialApp(
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: ContentDetailScreen(contentId: 'lesson-1'),
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Mark lesson complete'), findsOneWidget);
    await tester.tap(find.byKey(const Key('lessonCompletionButton')));
    await tester.pumpAndSettle();
    expect(progress.completed, true);
    expect(find.text('Lesson completed — tap to undo'), findsOneWidget);
    await tester.tap(find.byKey(const Key('lessonCompletionButton')));
    await tester.pumpAndSettle();
    expect(progress.completed, false);
  });
}

Widget _app(_CatalogFake repository) {
  return ProviderScope(
    overrides: [
      authRepositoryProvider.overrideWithValue(const _RestoredAuth()),
      catalogRepositoryProvider.overrideWithValue(repository),
    ],
    child: const StudentApp(),
  );
}

final class _RestoredAuth implements AuthRepository {
  const _RestoredAuth();

  @override
  Future<StudentProfile?> restoreSession() async => _student;

  @override
  Future<void> clearLocalSession() async {}

  @override
  Future<Uint8List> loadAvatar() async => Uint8List(0);

  @override
  Future<StudentProfile> uploadAvatar({
    required String filename,
    required String contentType,
    required Uint8List bytes,
  }) async =>
      _student;

  @override
  void dispose() {}

  @override
  Future<StudentProfile> login(
          {required String email, required String password}) async =>
      _student;

  @override
  Future<void> requestPasswordReset({required String email}) async {}

  @override
  Future<void> confirmPasswordReset({
    required String email,
    required String code,
    required String password,
    required String passwordConfirmation,
  }) async {}

  @override
  Future<void> logout() async {}

  @override
  Future<void> deleteAccount({
    required String currentPassword,
    String? reason,
  }) async {}

  @override
  Future<StudentProfile> register({
    required String email,
    required String displayName,
    required String password,
    required String passwordConfirmation,
    required String preferredUiLocale,
    required String preferredContentLocale,
  }) async =>
      _student;

  @override
  Future<StudentProfile> updateProfile({
    required String displayName,
    required String preferredUiLocale,
    required String preferredContentLocale,
  }) async =>
      _student;
}

final class _CatalogFake implements CatalogRepository {
  _CatalogFake({
    this.subjects = const [],
    this.subjectFuture,
    this.content,
    this.contentItems = const [],
  });

  List<CatalogNamedItem> subjects;
  final Future<CatalogPage<CatalogNamedItem>>? subjectFuture;
  final CatalogContent? content;
  final List<CatalogContent> contentItems;
  String? lastKind;
  String? lastQuery;

  @override
  Future<CatalogPage<CatalogNamedItem>> listSubjects(
      {required String locale}) async {
    return subjectFuture ?? CatalogPage(items: subjects, nextCursor: null);
  }

  @override
  Future<CatalogPage<CatalogNamedItem>> listCategories(
          {required String locale}) async =>
      const CatalogPage<CatalogNamedItem>(items: [], nextCursor: null);

  @override
  Future<CatalogPage<CatalogNamedItem>> listChapters({
    required String subjectId,
    required String locale,
  }) async =>
      const CatalogPage<CatalogNamedItem>(items: [], nextCursor: null);

  @override
  Future<CatalogPage<CatalogContent>> listContent({
    required String locale,
    String? kind,
    String? subjectId,
    String? chapterId,
    String? categoryId,
    String? query,
  }) async {
    lastKind = kind;
    lastQuery = query;
    return CatalogPage<CatalogContent>(
      items: contentItems,
      nextCursor: null,
    );
  }

  @override
  Future<CatalogContent> getContent({
    required String contentId,
    required String locale,
  }) async =>
      content ?? (throw StateError('No content'));

  @override
  Future<void> setFavorite(
      {required String contentId, required bool favorite}) async {}

  @override
  Future<CatalogLibrary> getLibrary({required String locale}) async =>
      const CatalogLibrary(favorites: [], recent: []);

  @override
  Future<CatalogPage<CatalogContent>> listFavoritesPage({
    required String locale,
    String? kind,
    String? query,
    String? cursor,
    int limit = 25,
  }) async =>
      const CatalogPage(items: [], nextCursor: null);

  @override
  Future<CatalogPage<CatalogContent>> listRecentPage({
    required String locale,
    String? query,
    String? cursor,
    int limit = 25,
  }) async =>
      const CatalogPage(items: [], nextCursor: null);
}

final class _AssistantFake implements AIRepository {
  String? createdTitle;

  @override
  Future<AIConversationDetail> createConversation({
    String? title,
    required AIPurpose purpose,
  }) async {
    createdTitle = title;
    return AIConversationDetail(
      conversation: _conversation(title ?? 'Conversation'),
      messages: const [],
    );
  }

  @override
  Future<AIAvailability> getCapabilities() async => AIAvailability(
        available: true,
        providerName: 'test',
        modelName: 'test',
        reasonCode: null,
        capabilities: AIPurpose.values.toSet(),
        ragAvailable: true,
      );

  @override
  Future<AIConversationDetail> getConversation(String conversationId) async {
    return AIConversationDetail(
      conversation: _conversation(createdTitle ?? 'Conversation'),
      messages: const [],
    );
  }

  @override
  Future<AIConversationPage> listConversations({String? cursor}) async =>
      const AIConversationPage(items: [], nextCursor: null);

  @override
  Future<AIMessageExchange> sendMessage(
    String conversationId, {
    required String content,
    List<AIContextInput> context = const [],
    RAGScope? ragScope,
  }) =>
      throw UnimplementedError();

  @override
  Future<void> clearConversation(String conversationId) async {}
}

final class _ProgressFake implements ProgressRepository {
  bool completed = false;

  @override
  Future<ProgressDashboardDto> dashboard(String locale,
          {int subjectOffset = 0}) =>
      throw UnimplementedError();

  @override
  Future<LessonCompletionDto> lessonCompletion(String contentId) async =>
      LessonCompletionDto(
          contentId: contentId, completed: completed, completedAt: null);

  @override
  Future<LessonCompletionDto> setLessonCompletion(
      String contentId, bool value) async {
    completed = value;
    return LessonCompletionDto(
        contentId: contentId, completed: completed, completedAt: null);
  }
}

AIConversation _conversation(String title) => AIConversation(
      id: 'conversation-1',
      title: title,
      purpose: AIPurpose.explainConcept,
      messageCount: 0,
      lastMessagePreview: null,
      createdAt: DateTime.utc(2026, 9, 5),
      updatedAt: DateTime.utc(2026, 9, 5),
    );
