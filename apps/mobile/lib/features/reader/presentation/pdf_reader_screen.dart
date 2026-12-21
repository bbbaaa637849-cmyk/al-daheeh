import 'dart:async';
import 'dart:math' as math;

import 'package:api_client/api_client.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:student_mobile/features/catalog/domain/catalog_entities.dart';
import 'package:student_mobile/features/reader/data/offline_aware_reader_repository.dart';
import 'package:student_mobile/features/reader/domain/reader_entities.dart';
import 'package:student_mobile/features/reader/domain/reader_repository.dart';
import 'package:student_mobile/features/reader/presentation/pdf_viewer_adapter.dart';
import 'package:student_mobile/features/reader/presentation/reader_controller.dart';
import 'package:student_mobile/features/workspace/presentation/note_editor_screen.dart';
import 'package:student_mobile/l10n/generated/app_localizations.dart';
import 'package:study_design_system/design_system.dart';

final class PdfReaderScreen extends ConsumerStatefulWidget {
  const PdfReaderScreen({
    super.key,
    required this.document,
    required this.title,
    this.initialPage,
  });

  final CatalogDocument document;
  final String title;
  final int? initialPage;

  @override
  ConsumerState<PdfReaderScreen> createState() => _PdfReaderScreenState();
}

final class _PdfReaderScreenState extends ConsumerState<PdfReaderScreen> {
  late final ReaderRepository _repository;
  late final OfflinePdfManager _offlineManager;
  late final PdfViewerAdapter _viewer;
  late Future<ReaderSession> _sessionFuture;
  final _searchController = TextEditingController();
  Timer? _progressDebounce;
  var _currentPage = 1;
  var _furthestPage = 0;
  var _pageCount = 1;
  var _bookmarks = <int, PageBookmark>{};
  var _showSearch = false;
  var _controlsVisible = true;
  var _viewerFailed = false;
  var _savingProgress = false;
  var _isDownloaded = false;
  var _updatingOffline = false;
  var _isOfflineSession = false;
  var _hasPendingSync = false;
  var _syncingOffline = false;
  var _ocrSearching = false;
  var _ocrMatches = const <FileOcrSearchMatchDto>[];
  var _ocrMatchIndex = 0;
  int? _pendingProgressPage;

  bool get _usesOcrSearch =>
      !widget.document.textAvailable &&
      widget.document.ocrStatus == 'completed';

  bool get _canSearch => widget.document.textAvailable || _usesOcrSearch;

  @override
  void initState() {
    super.initState();
    _repository = ref.read(readerRepositoryProvider);
    _offlineManager = ref.read(offlinePdfManagerProvider);
    _viewer = ref.read(pdfViewerAdapterFactoryProvider)()
      ..addListener(_onViewerStateChanged);
    _sessionFuture = _loadSession();
    unawaited(_refreshOfflineFlag());
  }

  Future<void> _refreshOfflineFlag() async {
    try {
      final downloaded =
          await _offlineManager.isDownloaded(widget.document.associationId);
      if (mounted) setState(() => _isDownloaded = downloaded);
    } catch (_) {
      // Ignore offline store lookup failures in minimal environments.
    }
  }

  Future<ReaderSession> _loadSession() async {
    final session = await _repository.openDocument(
      fileId: widget.document.fileId,
      contentFileId: widget.document.associationId,
    );
    _pageCount = session.progress.pageCount;
    _currentPage =
        (widget.initialPage ?? session.progress.lastPage).clamp(1, _pageCount);
    _furthestPage = session.progress.furthestPage.clamp(0, _pageCount);
    _bookmarks = {for (final item in session.bookmarks) item.pageNumber: item};
    _isOfflineSession = session.isOffline;
    _hasPendingSync = session.hasPendingSync;
    return session;
  }

  Future<void> _toggleOfflineDownload() async {
    if (_updatingOffline) return;
    final l10n = AppLocalizations.of(context);
    setState(() => _updatingOffline = true);
    try {
      if (_isDownloaded) {
        await _offlineManager.removeDownload(widget.document.associationId);
        if (!mounted) return;
        ref.read(offlineDownloadsRevisionProvider.notifier).state += 1;
        setState(() {
          _isDownloaded = false;
          _hasPendingSync = false;
        });
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(l10n.offlineRemovedMessage)));
      } else {
        await _offlineManager.downloadDocument(
          document: widget.document,
          title: widget.title,
        );
        if (!mounted) return;
        ref.read(offlineDownloadsRevisionProvider.notifier).state += 1;
        setState(() => _isDownloaded = true);
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
              SnackBar(content: Text(l10n.offlineDownloadedMessage)));
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l10n.offlineDownloadFailed)));
    } finally {
      if (mounted) setState(() => _updatingOffline = false);
    }
  }

  Future<void> _syncOfflineChanges() async {
    if (_syncingOffline) return;
    final l10n = AppLocalizations.of(context);
    setState(() => _syncingOffline = true);
    try {
      final synced =
          await _offlineManager.syncDocument(widget.document.associationId);
      if (!mounted) return;
      if (synced != null) {
        setState(() {
          _furthestPage = synced.progress.furthestPage;
          _bookmarks = {
            for (final item in synced.bookmarks) item.pageNumber: item,
          };
          _isOfflineSession = false;
          _hasPendingSync = synced.hasPendingSync;
        });
        ref.read(offlineDownloadsRevisionProvider.notifier).state += 1;
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(l10n.offlineSyncSuccess)));
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l10n.offlineSyncFailed)));
    } finally {
      if (mounted) setState(() => _syncingOffline = false);
    }
  }

  void _onViewerTap() {
    setState(() => _controlsVisible = !_controlsVisible);
  }

  void _onViewerInteraction() {
    if (mounted && !_showSearch && _controlsVisible) {
      setState(() => _controlsVisible = false);
    }
  }

  void _onViewerStateChanged() {
    if (mounted) setState(() {});
  }

  void _onPageChanged(int pageNumber) {
    if (pageNumber == _currentPage ||
        pageNumber < 1 ||
        pageNumber > _pageCount) {
      return;
    }
    setState(() {
      _currentPage = pageNumber;
      _furthestPage = math.max(_furthestPage, pageNumber);
    });
    _pendingProgressPage = pageNumber;
    _progressDebounce?.cancel();
    _progressDebounce = Timer(
      const Duration(milliseconds: 600),
      () => unawaited(_savePendingProgress()),
    );
  }

  Future<void> _savePendingProgress() async {
    if (_savingProgress) return;
    _savingProgress = true;
    try {
      while (_pendingProgressPage != null) {
        final page = _pendingProgressPage!;
        _pendingProgressPage = null;
        try {
          final progress = await _repository.saveProgress(
            contentFileId: widget.document.associationId,
            currentPage: page,
          );
          if (mounted) {
            setState(() {
              _furthestPage = progress.furthestPage;
              _pageCount = progress.pageCount;
            });
          }
        } catch (_) {
          if (mounted) _showSaveError();
        }
      }
    } finally {
      _savingProgress = false;
      if (_pendingProgressPage != null) unawaited(_savePendingProgress());
    }
  }

  void _showSaveError() {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            AppLocalizations.of(context).readingStateSaveFailed,
          ),
        ),
      );
  }

  Future<void> _toggleCurrentBookmark() async {
    try {
      if (_bookmarks.containsKey(_currentPage)) {
        await _repository.removeBookmark(
          contentFileId: widget.document.associationId,
          pageNumber: _currentPage,
        );
        if (mounted) setState(() => _bookmarks.remove(_currentPage));
      } else {
        final bookmark = await _repository.addBookmark(
          contentFileId: widget.document.associationId,
          pageNumber: _currentPage,
        );
        if (mounted) {
          setState(() => _bookmarks[bookmark.pageNumber] = bookmark);
        }
      }
    } catch (_) {
      if (mounted) _showSaveError();
    }
  }

  Future<void> _removeBookmark(int pageNumber) async {
    try {
      await _repository.removeBookmark(
        contentFileId: widget.document.associationId,
        pageNumber: pageNumber,
      );
      if (mounted) setState(() => _bookmarks.remove(pageNumber));
    } catch (_) {
      if (mounted) _showSaveError();
    }
  }

  Future<void> _submitSearch(String rawQuery) async {
    final query = rawQuery.trim();
    if (!_usesOcrSearch) {
      _viewer.search(query);
      return;
    }
    if (query.isEmpty) {
      setState(() {
        _ocrMatches = const [];
        _ocrMatchIndex = 0;
      });
      return;
    }
    setState(() => _ocrSearching = true);
    try {
      final runner = ref.read(ocrSearchRunnerProvider);
      final result = await runner(widget.document.fileId, query);
      if (!mounted) return;
      setState(() {
        _ocrMatches = result.matches;
        _ocrMatchIndex = 0;
      });
      if (result.matches.isNotEmpty) {
        await _viewer.goToPage(result.matches.first.pageNumber);
      }
    } catch (_) {
      if (mounted) _showSaveError();
    } finally {
      if (mounted) setState(() => _ocrSearching = false);
    }
  }

  Future<void> _stepOcrMatch(int delta) async {
    if (_ocrMatches.isEmpty) return;
    final next = (_ocrMatchIndex + delta) % _ocrMatches.length;
    setState(
        () => _ocrMatchIndex = next < 0 ? next + _ocrMatches.length : next);
    await _viewer.goToPage(_ocrMatches[_ocrMatchIndex].pageNumber);
  }

  void _retry() {
    _viewer.clearSearch();
    _searchController.clear();
    setState(() {
      _viewerFailed = false;
      _showSearch = false;
      _sessionFuture = _loadSession();
    });
  }

  @override
  void dispose() {
    _progressDebounce?.cancel();
    if (_currentPage > 0) {
      _pendingProgressPage = _currentPage;
      unawaited(_savePendingProgress());
    }
    _viewer
      ..removeListener(_onViewerStateChanged)
      ..dispose();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context);
    return FutureBuilder<ReaderSession>(
      future: _sessionFuture,
      builder: (context, snapshot) {
        final loaded = snapshot.hasData && !_viewerFailed;
        return Scaffold(
          appBar: AppBar(
            title: Text(widget.title),
            actions: [
              IconButton(
                key: const Key('offlineDownloadButton'),
                tooltip: _isDownloaded
                    ? localizations.offlineRemoveAction
                    : localizations.offlineDownloadAction,
                onPressed:
                    loaded && !_updatingOffline ? _toggleOfflineDownload : null,
                icon: _updatingOffline
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Icon(
                        _isDownloaded
                            ? Icons.download_done_rounded
                            : Icons.download_for_offline_outlined,
                      ),
              ),
              IconButton(
                tooltip: localizations.workspaceAddNote,
                onPressed: loaded
                    ? () => Navigator.of(context).push(MaterialPageRoute<void>(
                          builder: (_) => NoteEditorScreen(
                            contentFileId: widget.document.associationId,
                            pageNumber: _currentPage,
                          ),
                        ))
                    : null,
                icon: const Icon(Icons.note_add_outlined),
              ),
              IconButton(
                key: const Key('pdfSearchButton'),
                tooltip: _canSearch
                    ? localizations.searchDocument
                    : localizations.searchUnavailable,
                onPressed: loaded && _canSearch
                    ? () => setState(() => _showSearch = !_showSearch)
                    : null,
                icon: const Icon(Icons.search),
              ),
              IconButton(
                key: const Key('pageBookmarksButton'),
                tooltip: localizations.pageBookmarks,
                onPressed: loaded ? _showBookmarks : null,
                icon: const Icon(Icons.bookmarks_outlined),
              ),
              IconButton(
                key: const Key('togglePageBookmarkButton'),
                tooltip: _bookmarks.containsKey(_currentPage)
                    ? localizations.removePageBookmark
                    : localizations.addPageBookmark,
                onPressed: loaded ? _toggleCurrentBookmark : null,
                icon: Icon(
                  _bookmarks.containsKey(_currentPage)
                      ? Icons.bookmark
                      : Icons.bookmark_border,
                ),
              ),
            ],
          ),
          body: _buildBody(snapshot, localizations),
        );
      },
    );
  }

  Widget _buildBody(
    AsyncSnapshot<ReaderSession> snapshot,
    AppLocalizations localizations,
  ) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    if (snapshot.connectionState != ConnectionState.done) {
      return Center(
        child: Semantics(
          label: localizations.loadingDocument,
          child: const CircularProgressIndicator(),
        ),
      );
    }
    if (snapshot.hasError || _viewerFailed) {
      return _ReaderErrorState(onRetry: _retry);
    }
    final session = snapshot.requireData;
    return Column(
      children: [
        if (_isOfflineSession || _hasPendingSync)
          Material(
            key: const Key('offlineReaderBanner'),
            color: Theme.of(context).colorScheme.secondaryContainer,
            child: Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(16, 6, 8, 6),
              child: Row(
                children: [
                  Icon(
                    _hasPendingSync
                        ? Icons.sync_problem_outlined
                        : Icons.offline_pin_outlined,
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _hasPendingSync
                          ? localizations.offlinePendingSyncBanner
                          : localizations.offlineReadingBanner,
                    ),
                  ),
                  if (_hasPendingSync)
                    TextButton(
                      key: const Key('offlineSyncNowButton'),
                      onPressed: _syncingOffline ? null : _syncOfflineChanges,
                      child: Text(localizations.offlineSyncNow),
                    ),
                ],
              ),
            ),
          ),
        if (_showSearch) _buildSearchBar(localizations),
        Expanded(
          child: Builder(builder: (context) {
            final viewer = _viewer.buildViewer(
              bytes: session.bytes,
              sourceName:
                  '${widget.document.fileId}-${widget.document.filename}',
              initialPage: _currentPage,
              onPageChanged: _onPageChanged,
              onViewerTap: _onViewerTap,
              onViewerInteraction: _onViewerInteraction,
              nightMode: dark,
              onError: () {
                if (mounted) setState(() => _viewerFailed = true);
              },
            );
            return dark
                ? ColorFiltered(
                    key: const Key('pdfPageColorFilter'),
                    colorFilter: StudyColorFilters.pdfNight,
                    child: viewer,
                  )
                : viewer;
          }),
        ),
        if (_controlsVisible) ...[
          _buildProgress(localizations),
          _buildToolbar(localizations),
        ],
      ],
    );
  }

  Widget _buildSearchBar(AppLocalizations localizations) {
    final search = _viewer.searchState;
    final isSearching = _usesOcrSearch ? _ocrSearching : search.isSearching;
    final matchCount = _usesOcrSearch ? _ocrMatches.length : search.matchCount;
    final currentMatch = _usesOcrSearch
        ? (_ocrMatches.isEmpty ? 0 : _ocrMatchIndex + 1)
        : search.currentMatch;
    return Material(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(12, 8, 8, 8),
        child: Row(
          children: [
            Expanded(
              child: TextField(
                key: const Key('pdfSearchField'),
                controller: _searchController,
                autofocus: true,
                decoration: InputDecoration(
                  hintText: localizations.searchDocument,
                  isDense: true,
                ),
                textInputAction: TextInputAction.search,
                onSubmitted: (value) => unawaited(_submitSearch(value)),
              ),
            ),
            const SizedBox(width: 8),
            if (isSearching)
              const SizedBox.square(
                dimension: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            else
              Text(
                localizations.searchMatches(
                  currentMatch,
                  matchCount,
                ),
              ),
            IconButton(
              tooltip: localizations.previousPage,
              onPressed: matchCount == 0
                  ? null
                  : (_usesOcrSearch
                      ? () => unawaited(_stepOcrMatch(-1))
                      : _viewer.previousSearchMatch),
              icon: const Icon(Icons.keyboard_arrow_up),
            ),
            IconButton(
              tooltip: localizations.nextPage,
              onPressed: matchCount == 0
                  ? null
                  : (_usesOcrSearch
                      ? () => unawaited(_stepOcrMatch(1))
                      : _viewer.nextSearchMatch),
              icon: const Icon(Icons.keyboard_arrow_down),
            ),
            IconButton(
              tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
              onPressed: () {
                _viewer.clearSearch();
                _searchController.clear();
                setState(() {
                  _ocrMatches = const [];
                  _ocrMatchIndex = 0;
                  _showSearch = false;
                });
              },
              icon: const Icon(Icons.close),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProgress(AppLocalizations localizations) {
    final percentage = _pageCount == 0 ? 0 : _furthestPage / _pageCount;
    final percentValue = (percentage * 100).round();
    return Semantics(
      label: localizations.readingProgress(percentValue),
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(12, 6, 12, 4),
        child: Row(children: [
          Text(localizations.pageIndicator(_currentPage, _pageCount)),
          const SizedBox(width: 12),
          Expanded(
            child: LinearProgressIndicator(
              value: percentage.clamp(0, 1).toDouble(),
            ),
          ),
          const SizedBox(width: 12),
          Text(localizations.readingPercent(percentValue)),
        ]),
      ),
    );
  }

  Widget _buildToolbar(AppLocalizations localizations) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(8, 4, 8, 8),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            IconButton(
              key: const Key('previousPageButton'),
              tooltip: localizations.previousPage,
              onPressed: _viewer.isReady && _currentPage > 1
                  ? () => _viewer.goToPage(_currentPage - 1)
                  : null,
              icon: const Icon(Icons.chevron_left),
            ),
            IconButton(
              key: const Key('nextPageButton'),
              tooltip: localizations.nextPage,
              onPressed: _viewer.isReady && _currentPage < _pageCount
                  ? () => _viewer.goToPage(_currentPage + 1)
                  : null,
              icon: const Icon(Icons.chevron_right),
            ),
            const SizedBox(width: 12),
            IconButton(
              key: const Key('zoomOutButton'),
              tooltip: localizations.zoomOut,
              onPressed: _viewer.isReady ? _viewer.zoomOut : null,
              icon: const Icon(Icons.zoom_out),
            ),
            IconButton(
              key: const Key('zoomInButton'),
              tooltip: localizations.zoomIn,
              onPressed: _viewer.isReady ? _viewer.zoomIn : null,
              icon: const Icon(Icons.zoom_in),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showBookmarks() async {
    final localizations = AppLocalizations.of(context);
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) {
        final pages = _bookmarks.keys.toList()..sort();
        return SafeArea(
          child: Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(16, 0, 16, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  localizations.pageBookmarks,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 8),
                if (pages.isEmpty)
                  Padding(
                    padding:
                        const EdgeInsetsDirectional.symmetric(vertical: 24),
                    child: Text(localizations.noPageBookmarks),
                  )
                else
                  Flexible(
                    child: ListView(
                      shrinkWrap: true,
                      children: [
                        for (final page in pages)
                          ListTile(
                            key: Key('pageBookmark-$page'),
                            leading: const Icon(Icons.bookmark),
                            title: Text(localizations.pageLabel(page)),
                            onTap: () {
                              Navigator.pop(context);
                              unawaited(_viewer.goToPage(page));
                            },
                            trailing: IconButton(
                              tooltip: localizations.removePageBookmark,
                              onPressed: () async {
                                Navigator.pop(context);
                                await _removeBookmark(page);
                              },
                              icon: const Icon(Icons.delete_outline),
                            ),
                          ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

final class _ReaderErrorState extends StatelessWidget {
  const _ReaderErrorState({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsetsDirectional.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.picture_as_pdf_outlined, size: 52),
            const SizedBox(height: 12),
            Text(
              localizations.documentLoadFailed,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            FilledButton(
              key: const Key('retryPdfButton'),
              onPressed: onRetry,
              child: Text(localizations.retry),
            ),
          ],
        ),
      ),
    );
  }
}
