import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:api_client/api_client.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:student_mobile/features/catalog/domain/catalog_entities.dart';
import 'package:student_mobile/features/reader/data/api_reader_repository.dart';
import 'package:student_mobile/features/reader/data/offline_aware_reader_repository.dart';
import 'package:student_mobile/features/reader/data/offline_pdf_store.dart';
import 'package:student_mobile/features/reader/domain/reader_entities.dart';
import 'package:student_mobile/features/reader/domain/reader_repository.dart';
import 'package:student_mobile/features/reader/presentation/pdf_reader_screen.dart';
import 'package:student_mobile/features/reader/presentation/pdf_viewer_adapter.dart';
import 'package:student_mobile/features/reader/presentation/reader_controller.dart';
import 'package:student_mobile/l10n/generated/app_localizations.dart';

final _samplePdf = Uint8List.fromList(utf8.encode('%PDF-1.7\n%offline-test\n'));
final _sampleHash = sha256.convert(_samplePdf).toString();

CatalogDocument _doc({String? hash}) => CatalogDocument(
      associationId: 'assoc-1',
      fileId: 'file-1',
      filename: 'physics.pdf',
      locale: 'en',
      pageCount: 5,
      textAvailable: true,
      sha256: hash ?? _sampleHash,
      sizeBytes: _samplePdf.length,
    );

void main() {
  test('LocalOfflinePdfStore verifies SHA-256 and isolates downloads per user',
      () async {
    final tempDir = await Directory.systemTemp.createTemp('offline_pdf_test_');
    addTearDown(() => tempDir.delete(recursive: true));

    final store = LocalOfflinePdfStore(
      rootDirectoryProvider: () async => tempDir,
    );
    const progress = ReadingProgress(
      lastPage: 2,
      furthestPage: 3,
      pageCount: 5,
      percentage: 60,
    );

    // Rejects mismatched SHA-256.
    await expectLater(
      () => store.saveDownload(
        userId: 'user-a',
        document: _doc(hash: '0' * 64),
        title: 'Physics',
        bytes: _samplePdf,
        progress: progress,
        bookmarks: const [],
      ),
      throwsFormatException,
    );

    // Saves valid PDF for user-a and keeps user-b isolated.
    final saved = await store.saveDownload(
      userId: 'user-a',
      document: _doc(),
      title: 'Physics',
      bytes: _samplePdf,
      progress: progress,
      bookmarks: const [],
    );
    expect(saved.sha256, _sampleHash);
    expect(await store.listDownloads('user-a'), hasLength(1));
    expect(await store.listDownloads('user-b'), isEmpty);
    expect(await store.readPdfBytes('user-a', 'assoc-1'), _samplePdf);

    // Queues offline progress & bookmarks and clears on remove.
    final queuedProgress = await store.queueProgress(
      userId: 'user-a',
      contentFileId: 'assoc-1',
      currentPage: 4,
      timestamp: DateTime.utc(2026, 12, 1, 10),
    );
    expect(queuedProgress!.furthestPage, 4);
    expect(queuedProgress.hasPendingSync, isTrue);

    final queuedBookmark = await store.queueBookmark(
      userId: 'user-a',
      contentFileId: 'assoc-1',
      pageNumber: 4,
      add: true,
      timestamp: DateTime.utc(2026, 12, 1, 10, 1),
    );
    expect(queuedBookmark!.bookmarks.map((b) => b.pageNumber), [4]);
    expect(queuedBookmark.pendingSync!.bookmarkOps, hasLength(1));

    await store.removeDownload('user-a', 'assoc-1');
    expect(await store.listDownloads('user-a'), isEmpty);
  });

  test('OfflineAwareReaderRepository opens offline, queues edits, and syncs',
      () async {
    final tempDir = await Directory.systemTemp.createTemp('offline_repo_test_');
    addTearDown(() => tempDir.delete(recursive: true));

    var networkOffline = false;
    var syncCalls = 0;
    final mockHttp = MockClient((request) async {
      if (networkOffline) {
        throw const SocketException('offline');
      }
      if (request.url.path.endsWith('/content')) {
        return http.Response.bytes(
          _samplePdf,
          200,
          headers: {'content-type': 'application/pdf'},
        );
      }
      if (request.url.path.endsWith('/progress') && request.method == 'GET') {
        return http.Response(
          jsonEncode({
            'content_file_id': 'assoc-1',
            'last_page': 1,
            'furthest_page': 2,
            'page_count': 5,
            'progress_percentage': 40.0,
            'updated_at': '2026-12-01T08:00:00Z',
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      }
      if (request.url.path.endsWith('/bookmarks') && request.method == 'GET') {
        return http.Response(
          jsonEncode({'items': <Object>[]}),
          200,
          headers: {'content-type': 'application/json'},
        );
      }
      if (request.url.path.endsWith('/sync') && request.method == 'POST') {
        syncCalls += 1;
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        return http.Response(
          jsonEncode({
            'client_mutation_id': body['client_mutation_id'],
            'applied': true,
            'progress': {
              'content_file_id': 'assoc-1',
              'last_page': body['last_page'] ?? 1,
              'furthest_page': body['furthest_page'] ?? 4,
              'page_count': 5,
              'progress_percentage': 80.0,
              'updated_at': '2026-12-01T12:00:00Z',
            },
            'bookmarks': [
              {
                'id': 'bm-4',
                'content_file_id': 'assoc-1',
                'page_number': 4,
                'created_at': '2026-12-01T12:00:00Z',
              },
            ],
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      }
      return http.Response('not found', 404);
    });

    final apiClient = ApiClient(
      baseUri: Uri.parse('http://127.0.0.1:8000/api/v1'),
      httpClient: mockHttp,
    )..setAccessToken('tok');
    final store = LocalOfflinePdfStore(
      rootDirectoryProvider: () async => tempDir,
    );
    final repo = OfflineAwareReaderRepository(
      apiClient: apiClient,
      remote: ApiReaderRepository(apiClient),
      store: store,
      currentUserId: () => 'student-1',
      clock: () => DateTime.utc(2026, 12, 1, 11, 0),
    );

    // 1. Download while online.
    await repo.downloadDocument(document: _doc(), title: 'Physics');
    expect(await repo.isDownloaded('assoc-1'), isTrue);

    // 2. Go offline: open local PDF, advance page, add bookmark.
    networkOffline = true;
    final offlineSession = await repo.openDocument(
      fileId: 'file-1',
      contentFileId: 'assoc-1',
    );
    expect(offlineSession.isOffline, isTrue);
    expect(offlineSession.bytes, _samplePdf);

    final localProgress = await repo.saveProgress(
      contentFileId: 'assoc-1',
      currentPage: 4,
    );
    expect(localProgress.furthestPage, 4);
    final localBookmark = await repo.addBookmark(
      contentFileId: 'assoc-1',
      pageNumber: 4,
    );
    expect(localBookmark.pageNumber, 4);

    // 3. Reconnect: openDocument automatically flushes pending sync.
    networkOffline = false;
    final reconnectedSession = await repo.openDocument(
      fileId: 'file-1',
      contentFileId: 'assoc-1',
    );
    expect(syncCalls, 1);
    expect(reconnectedSession.isOffline, isFalse);
    expect(reconnectedSession.hasPendingSync, isFalse);
    expect(reconnectedSession.progress.furthestPage, 4);
    expect(reconnectedSession.bookmarks.map((b) => b.pageNumber), [4]);
  });

  testWidgets('PdfReaderScreen displays offline/pending-sync banner and action',
      (tester) async {
    final repo = _FakeOfflineReaderRepo();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          readerRepositoryProvider.overrideWithValue(repo),
          offlinePdfManagerProvider.overrideWithValue(repo),
          pdfViewerAdapterFactoryProvider
              .overrideWithValue(_MinimalViewerAdapter.new),
        ],
        child: MaterialApp(
          locale: const Locale('ar'),
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: const [Locale('en'), Locale('ar')],
          home: PdfReaderScreen(document: _doc(), title: 'الفيزياء'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('offlineReaderBanner')), findsOneWidget);
    expect(find.byKey(const Key('offlineSyncNowButton')), findsOneWidget);

    await tester.tap(find.byKey(const Key('offlineSyncNowButton')));
    await tester.pumpAndSettle();
    expect(repo.syncedCount, 1);
    expect(find.byKey(const Key('offlineReaderBanner')), findsNothing);
  });

  testWidgets(
      'PdfReaderScreen enables OCR search for OCR-completed scanned PDF',
      (tester) async {
    final repo = _FakeOfflineReaderRepo();
    final viewer = _MinimalViewerAdapter();
    final scannedOcrDoc = CatalogDocument(
      associationId: 'assoc-1',
      fileId: 'file-ocr',
      filename: 'scanned.pdf',
      locale: 'ar',
      pageCount: 5,
      textAvailable: false,
      ocrStatus: 'completed',
      sha256: _sampleHash,
      sizeBytes: _samplePdf.length,
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          readerRepositoryProvider.overrideWithValue(repo),
          offlinePdfManagerProvider.overrideWithValue(repo),
          pdfViewerAdapterFactoryProvider.overrideWithValue(() => viewer),
          ocrSearchRunnerProvider.overrideWithValue(
            (fileId, query) async => FileOcrSearchResultDto(
              fileId: fileId,
              query: query,
              matches: const [
                FileOcrSearchMatchDto(pageNumber: 3, snippet: 'قانون نيوتن'),
                FileOcrSearchMatchDto(pageNumber: 5, snippet: 'تطبيق نيوتن'),
              ],
            ),
          ),
        ],
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: const [Locale('en'), Locale('ar')],
          home: PdfReaderScreen(document: scannedOcrDoc, title: 'Scanned Book'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('pdfSearchButton')));
    await tester.pump();
    await tester.enterText(find.byKey(const Key('pdfSearchField')), 'نيوتن');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();

    expect(find.text('1 of 2'), findsOneWidget);
    expect(viewer.lastPageRequested, 3);
  });
}

final class _FakeOfflineReaderRepo
    implements ReaderRepository, OfflinePdfManager {
  var syncedCount = 0;

  @override
  Future<ReaderSession> openDocument({
    required String fileId,
    required String contentFileId,
  }) async {
    return ReaderSession(
      bytes: _samplePdf,
      progress: const ReadingProgress(
        lastPage: 2,
        furthestPage: 3,
        pageCount: 5,
        percentage: 60,
      ),
      bookmarks: const [],
      isOffline: true,
      hasPendingSync: true,
    );
  }

  @override
  Future<ReadingProgress> saveProgress({
    required String contentFileId,
    required int currentPage,
  }) async =>
      ReadingProgress(
        lastPage: currentPage,
        furthestPage: currentPage,
        pageCount: 5,
        percentage: currentPage * 20,
      );

  @override
  Future<PageBookmark> addBookmark({
    required String contentFileId,
    required int pageNumber,
  }) async =>
      PageBookmark(
        id: 'bm-$pageNumber',
        pageNumber: pageNumber,
        createdAt: DateTime.utc(2026, 12, 1),
      );

  @override
  Future<void> removeBookmark({
    required String contentFileId,
    required int pageNumber,
  }) async {}

  @override
  Future<bool> isDownloaded(String contentFileId) async => true;

  @override
  Future<List<OfflinePdfEntry>> listDownloads() async => const [];

  @override
  Future<OfflinePdfEntry> downloadDocument({
    required CatalogDocument document,
    required String title,
  }) =>
      throw UnimplementedError();

  @override
  Future<void> removeDownload(String contentFileId) async {}

  @override
  Future<OfflinePdfEntry?> syncDocument(String contentFileId) async {
    syncedCount += 1;
    return OfflinePdfEntry(
      contentFileId: contentFileId,
      fileId: 'file-1',
      title: 'الفيزياء',
      filename: 'physics.pdf',
      locale: 'ar',
      pageCount: 5,
      textAvailable: true,
      sha256: _sampleHash,
      sizeBytes: _samplePdf.length,
      downloadedAt: DateTime.utc(2026, 12, 1),
      lastPage: 2,
      furthestPage: 3,
      bookmarks: const [],
    );
  }

  @override
  Future<int> syncAllPending() async => 1;
}

final class _MinimalViewerAdapter extends PdfViewerAdapter {
  int? lastPageRequested;

  @override
  bool get isReady => true;

  @override
  PdfSearchState get searchState => const PdfSearchState();

  @override
  Widget buildViewer({
    required Uint8List bytes,
    required String sourceName,
    required int initialPage,
    required ValueChanged<int> onPageChanged,
    required VoidCallback onViewerTap,
    required VoidCallback onViewerInteraction,
    required bool nightMode,
    required VoidCallback onError,
  }) =>
      const ColoredBox(color: Colors.white);

  @override
  Future<void> goToPage(int pageNumber) async {
    lastPageRequested = pageNumber;
  }

  @override
  Future<void> zoomIn() async {}

  @override
  Future<void> zoomOut() async {}

  @override
  void search(String query) {}

  @override
  Future<void> nextSearchMatch() async {}

  @override
  Future<void> previousSearchMatch() async {}

  @override
  void clearSearch() {}
}
