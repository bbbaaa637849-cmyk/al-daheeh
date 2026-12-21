import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:student_mobile/features/catalog/domain/catalog_entities.dart';
import 'package:student_mobile/features/reader/domain/reader_entities.dart';
import 'package:student_mobile/features/reader/domain/reader_repository.dart';
import 'package:student_mobile/features/reader/presentation/pdf_reader_screen.dart';
import 'package:student_mobile/features/reader/presentation/pdf_viewer_adapter.dart';
import 'package:student_mobile/features/reader/presentation/reader_controller.dart';
import 'package:student_mobile/l10n/generated/app_localizations.dart';
import 'package:study_design_system/design_system.dart';

const _document = CatalogDocument(
  associationId: 'association-1',
  fileId: 'file-1',
  filename: 'algebra.pdf',
  locale: 'en',
  pageCount: 4,
  textAvailable: true,
);

void main() {
  testWidgets('renders loading and honest PDF failure states', (tester) async {
    final completer = Completer<ReaderSession>();
    final repository = _FakeReaderRepository(completer.future);
    await tester.pumpWidget(_app(repository, _FakePdfViewerAdapter()));

    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    completer.completeError(const FormatException('invalid PDF'));
    await tester.pumpAndSettle();
    expect(
      find.text(
        'The PDF could not be opened. It may be invalid, unavailable, or you may not have access.',
      ),
      findsOneWidget,
    );
    expect(find.byKey(const Key('retryPdfButton')), findsOneWidget);
  });

  testWidgets('resumes, navigates, zooms, searches, and persists progress',
      (tester) async {
    final repository = _FakeReaderRepository(Future.value(_session()));
    final viewer = _FakePdfViewerAdapter();
    await tester.pumpWidget(_app(repository, viewer));
    await tester.pumpAndSettle();

    expect(viewer.initialPage, 2);
    expect(find.text('Page 2 of 4'), findsOneWidget);
    expect(find.text('50%'), findsOneWidget);
    expect(tester.getTopLeft(find.text('Page 2 of 4')).dx,
        lessThan(tester.getTopLeft(find.text('50%')).dx));

    await tester.tap(find.byKey(const Key('nextPageButton')));
    await tester.pump(const Duration(milliseconds: 700));
    await tester.pump();
    expect(viewer.lastRequestedPage, 3);
    expect(repository.savedPages, contains(3));
    expect(find.text('75%'), findsOneWidget);

    await tester.tap(find.byKey(const Key('zoomInButton')));
    await tester.tap(find.byKey(const Key('zoomOutButton')));
    expect(viewer.zoomInCalls, 1);
    expect(viewer.zoomOutCalls, 1);

    await tester.tap(find.byKey(const Key('pdfSearchButton')));
    await tester.pump();
    await tester.enterText(find.byKey(const Key('pdfSearchField')), 'matrix');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pump();
    expect(viewer.lastSearch, 'matrix');
    expect(find.text('1 of 2'), findsOneWidget);
  });

  testWidgets('adds, lists, and removes a page bookmark', (tester) async {
    final repository = _FakeReaderRepository(Future.value(_session()));
    final viewer = _FakePdfViewerAdapter();
    await tester.pumpWidget(_app(repository, viewer));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('togglePageBookmarkButton')));
    await tester.pumpAndSettle();
    expect(repository.addedPages, [2]);

    await tester.tap(find.byKey(const Key('pageBookmarksButton')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('pageBookmark-2')), findsOneWidget);

    await tester.tap(
      find.descendant(
        of: find.byKey(const Key('pageBookmark-2')),
        matching: find.byIcon(Icons.delete_outline),
      ),
    );
    await tester.pumpAndSettle();
    expect(repository.removedPages, [2]);
  });

  testWidgets('uses RTL page navigation icons in Arabic', (tester) async {
    final repository = _FakeReaderRepository(Future.value(_session()));
    final viewer = _FakePdfViewerAdapter();
    await tester
        .pumpWidget(_app(repository, viewer, locale: const Locale('ar')));
    await tester.pumpAndSettle();

    final previousIcon = tester.widget<Icon>(
      find.descendant(
        of: find.byKey(const Key('previousPageButton')),
        matching: find.byType(Icon),
      ),
    );
    expect(previousIcon.icon, Icons.chevron_left);
    expect(previousIcon.icon!.matchTextDirection, isTrue);
    expect(find.text('الصفحة 2 من 4'), findsOneWidget);
  });

  testWidgets(
      'dark PDF filter leaves controls readable and hides toolbar while reading',
      (tester) async {
    final viewer = _FakePdfViewerAdapter();
    await tester.pumpWidget(_app(
        _FakeReaderRepository(Future.value(_session())), viewer,
        dark: true));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('pdfPageColorFilter')), findsOneWidget);
    expect(viewer.nightMode, isTrue);
    viewer.onViewerInteraction?.call();
    await tester.pump();
    expect(find.byKey(const Key('nextPageButton')), findsNothing);
    viewer.onViewerTap?.call();
    await tester.pump();
    expect(find.byKey(const Key('nextPageButton')), findsOneWidget);
  });
}

ReaderSession _session() => ReaderSession(
      bytes: Uint8List.fromList([0x25, 0x50, 0x44, 0x46, 0x2D]),
      progress: const ReadingProgress(
        lastPage: 2,
        furthestPage: 2,
        pageCount: 4,
        percentage: 50,
      ),
      bookmarks: const [],
    );

Widget _app(
  _FakeReaderRepository repository,
  _FakePdfViewerAdapter viewer, {
  Locale locale = const Locale('en'),
  bool dark = false,
}) {
  return ProviderScope(
    overrides: [
      readerRepositoryProvider.overrideWithValue(repository),
      pdfViewerAdapterFactoryProvider.overrideWithValue(() => viewer),
    ],
    child: MaterialApp(
      locale: locale,
      theme: dark ? StudyTheme.dark() : StudyTheme.light(),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: const PdfReaderScreen(document: _document, title: 'Algebra'),
    ),
  );
}

final class _FakeReaderRepository implements ReaderRepository {
  _FakeReaderRepository(this.session);

  final Future<ReaderSession> session;
  final savedPages = <int>[];
  final addedPages = <int>[];
  final removedPages = <int>[];

  @override
  Future<ReaderSession> openDocument({
    required String fileId,
    required String contentFileId,
  }) =>
      session;

  @override
  Future<ReadingProgress> saveProgress({
    required String contentFileId,
    required int currentPage,
  }) async {
    savedPages.add(currentPage);
    return ReadingProgress(
      lastPage: currentPage,
      furthestPage: currentPage,
      pageCount: 4,
      percentage: currentPage / 4 * 100,
    );
  }

  @override
  Future<PageBookmark> addBookmark({
    required String contentFileId,
    required int pageNumber,
  }) async {
    addedPages.add(pageNumber);
    return PageBookmark(
      id: 'bookmark-$pageNumber',
      pageNumber: pageNumber,
      createdAt: DateTime.utc(2026, 8, 27),
    );
  }

  @override
  Future<void> removeBookmark({
    required String contentFileId,
    required int pageNumber,
  }) async {
    removedPages.add(pageNumber);
  }
}

final class _FakePdfViewerAdapter extends PdfViewerAdapter {
  ValueChanged<int>? _onPageChanged;
  VoidCallback? onViewerTap;
  VoidCallback? onViewerInteraction;
  bool? nightMode;
  int? initialPage;
  int? lastRequestedPage;
  int zoomInCalls = 0;
  int zoomOutCalls = 0;
  String? lastSearch;
  PdfSearchState _searchState = const PdfSearchState();

  @override
  bool get isReady => true;

  @override
  PdfSearchState get searchState => _searchState;

  @override
  Widget buildViewer({
    required Uint8List bytes,
    required String sourceName,
    required int initialPage,
    required ValueChanged<int> onPageChanged,
    required VoidCallback onError,
    required VoidCallback onViewerTap,
    required VoidCallback onViewerInteraction,
    required bool nightMode,
  }) {
    this.initialPage ??= initialPage;
    _onPageChanged = onPageChanged;
    this.onViewerTap = onViewerTap;
    this.onViewerInteraction = onViewerInteraction;
    this.nightMode = nightMode;
    return const ColoredBox(
      key: Key('fakePdfSurface'),
      color: Colors.white,
    );
  }

  @override
  Future<void> goToPage(int pageNumber) async {
    lastRequestedPage = pageNumber;
    _onPageChanged?.call(pageNumber);
  }

  @override
  Future<void> zoomIn() async => zoomInCalls += 1;

  @override
  Future<void> zoomOut() async => zoomOutCalls += 1;

  @override
  void search(String query) {
    lastSearch = query;
    _searchState = const PdfSearchState(currentMatch: 1, matchCount: 2);
    notifyListeners();
  }

  @override
  Future<void> nextSearchMatch() async {}

  @override
  Future<void> previousSearchMatch() async {}

  @override
  void clearSearch() {
    _searchState = const PdfSearchState();
    notifyListeners();
  }
}
