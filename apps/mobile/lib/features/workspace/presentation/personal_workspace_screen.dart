import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:student_mobile/features/calculator/domain/calculation_history_entry.dart';
import 'package:student_mobile/features/calculator/presentation/calculator_providers.dart';
import 'package:student_mobile/features/catalog/domain/catalog_entities.dart';
import 'package:student_mobile/features/catalog/presentation/catalog_controller.dart';
import 'package:student_mobile/features/catalog/presentation/student_home_screen.dart';
import 'package:student_mobile/features/questions/domain/question_entities.dart';
import 'package:student_mobile/features/questions/presentation/practice_question_screen.dart';
import 'package:student_mobile/features/reader/domain/reader_entities.dart';
import 'package:student_mobile/features/reader/presentation/pdf_reader_screen.dart';
import 'package:student_mobile/features/reader/presentation/reader_controller.dart';
import 'package:student_mobile/features/workspace/domain/workspace_entities.dart';
import 'package:student_mobile/features/workspace/presentation/note_editor_screen.dart';
import 'package:student_mobile/features/workspace/presentation/workspace_providers.dart';
import 'package:student_mobile/l10n/generated/app_localizations.dart';
import 'package:study_design_system/design_system.dart';

final class PersonalWorkspaceScreen extends ConsumerWidget {
  const PersonalWorkspaceScreen({super.key, required this.userId});

  final String userId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final locale = ref.watch(contentLocaleProvider);
    final catalog = ref.watch(catalogRepositoryProvider);
    final workspace = ref.watch(workspaceRepositoryProvider);
    final notesRevision = ref.watch(workspaceNotesRevisionProvider);
    final dark = Theme.of(context).brightness == Brightness.dark;
    return DefaultTabController(
      length: 7,
      child: Scaffold(
        appBar: AppBar(
          title: Text(l10n.workspaceTitle),
          bottom: TabBar(
            isScrollable: true,
            labelColor: dark ? StudyColors.turquoise : null,
            unselectedLabelColor: dark ? StudyColors.darkMutedText : null,
            indicator: dark
                ? BoxDecoration(
                    color: StudyColors.darkSurface,
                    border: Border.all(color: StudyColors.turquoise),
                    borderRadius: BorderRadius.circular(20),
                  )
                : null,
            tabs: [
              Tab(text: l10n.workspaceSavedContent),
              Tab(text: l10n.workspaceOfflineDownloads),
              Tab(text: l10n.workspaceNotes),
              Tab(text: l10n.workspaceBookmarks),
              Tab(text: l10n.workspaceQuestions),
              Tab(text: l10n.recentTitle),
              Tab(text: l10n.workspaceCalculations),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _SavedContentTab(locale: locale),
            _OfflineDownloadsTab(userId: userId),
            _PagedList<PersonalNote>(
              key: ValueKey('workspace-notes-$notesRevision'),
              searchHint: l10n.workspaceNoteSearch,
              header: Builder(
                  builder: (context) => Padding(
                        padding: const EdgeInsetsDirectional.only(bottom: 12),
                        child: FilledButton.icon(
                          onPressed: () async {
                            await Navigator.of(context).push<bool>(
                              MaterialPageRoute(
                                  builder: (_) => const NoteEditorScreen()),
                            );
                          },
                          icon: const Icon(Icons.note_add_outlined),
                          label: Text(l10n.workspaceAddNote),
                        ),
                      )),
              load: (cursor, query) =>
                  workspace.listNotes(cursor: cursor, query: query),
              itemBuilder: (context, note, reload) => Card(
                child: ListTile(
                  key: Key('workspace-note-${note.id}'),
                  leading: const Icon(Icons.sticky_note_2_outlined),
                  title: Text(note.title),
                  subtitle: note.pageNumber == null
                      ? Text(note.body,
                          maxLines: 2, overflow: TextOverflow.ellipsis)
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                              Text(l10n.workspaceAttachedPage(note.pageNumber!),
                                  style:
                                      TextStyle(color: StudyColors.turquoise)),
                              Text(note.body,
                                  maxLines: 2, overflow: TextOverflow.ellipsis),
                            ]),
                  onTap: () async {
                    await Navigator.of(context).push<bool>(
                      MaterialPageRoute(
                          builder: (_) => NoteEditorScreen(note: note)),
                    );
                  },
                  trailing: IconButton(
                    tooltip: l10n.workspaceDelete,
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () async {
                      final confirmed = await showDialog<bool>(
                        context: context,
                        builder: (dialogContext) => AlertDialog(
                          title: Text(l10n.workspaceDelete),
                          content: Text(l10n.workspaceDeleteNoteConfirm),
                          actions: [
                            TextButton(
                              onPressed: () =>
                                  Navigator.of(dialogContext).pop(false),
                              child: Text(l10n.workspaceCancel),
                            ),
                            FilledButton(
                              onPressed: () =>
                                  Navigator.of(dialogContext).pop(true),
                              child: Text(l10n.workspaceDelete),
                            ),
                          ],
                        ),
                      );
                      if (confirmed != true) return;
                      try {
                        await workspace.deleteNote(note.id);
                        ref
                            .read(workspaceNotesRevisionProvider.notifier)
                            .state += 1;
                      } catch (_) {
                        if (context.mounted) _error(context);
                      }
                    },
                  ),
                ),
              ),
            ),
            _PagedList<WorkspaceBookmark>(
              key: ValueKey('workspace-bookmarks-$locale'),
              load: (cursor, _) =>
                  workspace.listBookmarks(locale: locale, cursor: cursor),
              itemBuilder: (context, bookmark, reload) => Card(
                child: ListTile(
                  leading: const Icon(Icons.bookmark),
                  title: Text(l10n.workspacePage(bookmark.pageNumber)),
                  subtitle: bookmark.contentTitle == null
                      ? null
                      : Text(bookmark.contentTitle!),
                  onTap: () async {
                    try {
                      final content = await catalog.getContent(
                        contentId: bookmark.contentId,
                        locale: locale,
                      );
                      final document = content.files.firstWhere(
                        (file) => file.associationId == bookmark.contentFileId,
                      );
                      if (!context.mounted) return;
                      await Navigator.of(context).push(MaterialPageRoute<void>(
                        builder: (_) => PdfReaderScreen(
                          document: document,
                          title: content.title,
                          initialPage: bookmark.pageNumber,
                        ),
                      ));
                      reload();
                    } catch (_) {
                      if (context.mounted) _error(context);
                    }
                  },
                ),
              ),
            ),
            _PagedList<PracticeQuestion>(
              key: ValueKey('workspace-questions-$locale'),
              searchHint: l10n.workspaceQuestionSearch,
              load: (cursor, query) => workspace.listSavedQuestions(
                locale: locale,
                cursor: cursor,
                query: query,
              ),
              itemBuilder: (context, question, reload) => Card(
                child: ListTile(
                  key: Key('workspace-question-${question.id}'),
                  leading: const Icon(Icons.quiz_outlined),
                  title: Text(question.text),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => PracticeQuestionScreen(
                        initialQuestionId: question.id,
                        initialQuestion: question,
                      ),
                    ),
                  ),
                  trailing: IconButton(
                    tooltip: l10n.workspaceRemoveQuestion,
                    icon: const Icon(Icons.bookmark_remove_outlined),
                    onPressed: () async {
                      try {
                        await workspace.removeSavedQuestion(question.id);
                        reload();
                      } catch (_) {
                        if (context.mounted) _error(context);
                      }
                    },
                  ),
                ),
              ),
            ),
            _PagedList<CatalogContent>(
              key: ValueKey('workspace-recent-$locale'),
              searchHint: l10n.searchContent,
              load: (cursor, query) async {
                final page = await catalog.listRecentPage(
                  locale: locale,
                  query: query,
                  cursor: cursor,
                );
                return WorkspacePage(
                    items: page.items, nextCursor: page.nextCursor);
              },
              itemBuilder: (context, content, _) => ContentCard(item: content),
            ),
            _CalculationHistoryTab(userId: userId),
          ],
        ),
      ),
    );
  }
}

void _error(BuildContext context) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
    content: Text(AppLocalizations.of(context).workspaceActionFailed),
  ));
}

final class _SavedContentTab extends ConsumerStatefulWidget {
  const _SavedContentTab({required this.locale});
  final String locale;

  @override
  ConsumerState<_SavedContentTab> createState() => _SavedContentTabState();
}

final class _SavedContentTabState extends ConsumerState<_SavedContentTab> {
  String? _kind;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final catalog = ref.watch(catalogRepositoryProvider);
    final latest = ref.watch(libraryProvider).valueOrNull?.recent.firstOrNull;
    return Column(
      children: [
        if (latest != null)
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 0),
            child: Card(
              child: ListTile(
                key: const Key('workspaceLatestViewed'),
                leading: const Icon(Icons.history_rounded),
                title: Text(l10n.recentTitle),
                subtitle: Text(latest.title,
                    maxLines: 1, overflow: TextOverflow.ellipsis),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                  builder: (_) => ContentDetailScreen(contentId: latest.id),
                )),
              ),
            ),
          ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 0),
          child: Row(children: [
            for (final (kind, label) in [
              (null, l10n.favoritesTitle),
              ('book', l10n.workspaceBooks),
              ('summary', l10n.workspaceSummaries),
            ])
              Padding(
                padding: const EdgeInsetsDirectional.only(end: 8),
                child: ChoiceChip(
                  label: Text(label),
                  selected: _kind == kind,
                  onSelected: (_) => setState(() => _kind = kind),
                ),
              ),
          ]),
        ),
        Expanded(
            child: _PagedList<CatalogContent>(
          key: ValueKey(
              'workspace-favorites-${widget.locale}-${_kind ?? 'all'}'),
          searchHint: l10n.searchContent,
          load: (cursor, query) async {
            final page = await catalog.listFavoritesPage(
              locale: widget.locale,
              kind: _kind,
              query: query,
              cursor: cursor,
            );
            return WorkspacePage(
                items: page.items, nextCursor: page.nextCursor);
          },
          itemBuilder: (context, content, reload) => Card(
            child: ListTile(
              leading: Icon(content.kind == 'book'
                  ? Icons.menu_book_outlined
                  : Icons.summarize_outlined),
              title: Text(content.title),
              onTap: () async {
                await Navigator.of(context).push(MaterialPageRoute<void>(
                  builder: (_) => ContentDetailScreen(contentId: content.id),
                ));
                reload();
              },
              trailing: IconButton(
                tooltip: l10n.removeFavorite,
                icon: const Icon(Icons.favorite),
                onPressed: () async {
                  try {
                    await catalog.setFavorite(
                        contentId: content.id, favorite: false);
                    ref.invalidate(libraryProvider);
                    reload();
                  } catch (_) {
                    if (context.mounted) _error(context);
                  }
                },
              ),
            ),
          ),
        )),
      ],
    );
  }
}

final class _PagedList<T> extends StatefulWidget {
  const _PagedList({
    super.key,
    required this.load,
    required this.itemBuilder,
    this.searchHint,
    this.header,
  });

  final Future<WorkspacePage<T>> Function(String? cursor, String? query) load;
  final Widget Function(BuildContext context, T item, VoidCallback reload)
      itemBuilder;
  final String? searchHint;
  final Widget? header;

  @override
  State<_PagedList<T>> createState() => _PagedListState<T>();
}

final class _PagedListState<T> extends State<_PagedList<T>> {
  final _search = TextEditingController();
  final _items = <T>[];
  String? _cursor;
  String? _query;
  bool _loading = false;
  bool _errorState = false;
  bool _loaded = false;
  int _generation = 0;

  @override
  void initState() {
    super.initState();
    _load(reset: true);
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void reload() => _load(reset: true);

  Future<void> _load({required bool reset}) async {
    if (_loading && !reset) return;
    final generation = ++_generation;
    setState(() {
      _loading = true;
      _errorState = false;
      if (reset) {
        _items.clear();
        _cursor = null;
        _loaded = false;
      }
    });
    try {
      final page = await widget.load(_cursor, _query);
      if (!mounted || generation != _generation) return;
      setState(() {
        _items.addAll(page.items);
        _cursor = page.nextCursor;
        _loaded = true;
      });
    } catch (_) {
      if (mounted && generation == _generation) {
        setState(() => _errorState = true);
      }
    } finally {
      if (mounted && generation == _generation) {
        setState(() => _loading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return RefreshIndicator(
      onRefresh: () => _load(reset: true),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsetsDirectional.all(16),
        children: [
          if (widget.header != null) widget.header!,
          if (widget.searchHint != null) ...[
            TextField(
              controller: _search,
              maxLength: 200,
              decoration: InputDecoration(
                labelText: widget.searchHint,
                prefixIcon: const Icon(Icons.search),
                suffixIcon: IconButton(
                  tooltip: l10n.clearFilters,
                  onPressed: () {
                    _search.clear();
                    _query = null;
                    reload();
                  },
                  icon: const Icon(Icons.clear),
                ),
                border: const OutlineInputBorder(),
              ),
              onSubmitted: (value) {
                _query = value.trim().isEmpty ? null : value.trim();
                reload();
              },
            ),
            const SizedBox(height: 12),
          ],
          if (_loading && !_loaded)
            const Center(child: CircularProgressIndicator())
          else if (_errorState && _items.isEmpty)
            Center(
                child: TextButton.icon(
              onPressed: reload,
              icon: const Icon(Icons.refresh),
              label: Text(l10n.retry),
            ))
          else if (_items.isEmpty)
            Center(
                child: Padding(
              padding: const EdgeInsetsDirectional.all(32),
              child: Text(l10n.workspaceEmpty),
            ))
          else
            for (final item in _items)
              widget.itemBuilder(context, item, reload),
          if (_errorState && _items.isNotEmpty)
            TextButton(
                onPressed: () => _load(reset: false), child: Text(l10n.retry)),
          if (_cursor != null)
            Padding(
              padding: const EdgeInsetsDirectional.only(top: 12, bottom: 24),
              child: OutlinedButton(
                onPressed: _loading ? null : () => _load(reset: false),
                child: Text(l10n.workspaceLoadMore),
              ),
            ),
        ],
      ),
    );
  }
}

final class _CalculationHistoryTab extends ConsumerWidget {
  const _CalculationHistoryTab({required this.userId});
  final String userId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final history = ref.watch(calculationHistoryProvider(userId));
    return history.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (_, __) => Center(child: Text(l10n.workspaceActionFailed)),
      data: (entries) => _historyList(entries, l10n),
    );
  }

  Widget _historyList(
      List<CalculationHistoryEntry> entries, AppLocalizations l10n) {
    return ListView(
      padding: const EdgeInsetsDirectional.all(16),
      children: [
        Text(l10n.workspaceLocalHistory),
        const SizedBox(height: 12),
        if (entries.isEmpty) Text(l10n.workspaceEmpty),
        for (final entry in entries)
          Card(
              child: ListTile(
            title: Directionality(
              textDirection: TextDirection.ltr,
              child: Text(entry.expression),
            ),
            subtitle: Directionality(
              textDirection: TextDirection.ltr,
              child: Text(entry.result),
            ),
          )),
      ],
    );
  }
}

final class _OfflineDownloadsTab extends ConsumerStatefulWidget {
  const _OfflineDownloadsTab({required this.userId});
  final String userId;

  @override
  ConsumerState<_OfflineDownloadsTab> createState() =>
      _OfflineDownloadsTabState();
}

final class _OfflineDownloadsTabState
    extends ConsumerState<_OfflineDownloadsTab> {
  late Future<List<OfflinePdfEntry>> _downloadsFuture;
  var _syncing = false;

  @override
  void initState() {
    super.initState();
    _downloadsFuture = _load();
  }

  Future<List<OfflinePdfEntry>> _load() {
    return ref.read(offlinePdfManagerProvider).listDownloads();
  }

  void _reload() {
    setState(() => _downloadsFuture = _load());
  }

  Future<void> _syncAll() async {
    if (_syncing) return;
    final l10n = AppLocalizations.of(context);
    setState(() => _syncing = true);
    try {
      await ref.read(offlinePdfManagerProvider).syncAllPending();
      if (!mounted) return;
      _reload();
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l10n.offlineSyncSuccess)));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l10n.offlineSyncFailed)));
    } finally {
      if (mounted) setState(() => _syncing = false);
    }
  }

  String _formatBytes(int bytes) {
    if (bytes >= 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
    return '${(bytes / 1024).ceil()} KB';
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    ref.listen<int>(offlineDownloadsRevisionProvider, (_, __) => _reload());
    return FutureBuilder<List<OfflinePdfEntry>>(
      future: _downloadsFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(
            child: TextButton.icon(
              onPressed: _reload,
              icon: const Icon(Icons.refresh),
              label: Text(l10n.retry),
            ),
          );
        }
        final entries = snapshot.data ?? const <OfflinePdfEntry>[];
        if (entries.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsetsDirectional.all(32),
              child: Text(l10n.workspaceOfflineEmpty),
            ),
          );
        }
        final hasPending = entries.any((item) => item.hasPendingSync);
        return ListView(
          padding: const EdgeInsetsDirectional.all(16),
          children: [
            if (hasPending)
              Padding(
                padding: const EdgeInsetsDirectional.only(bottom: 12),
                child: FilledButton.icon(
                  key: const Key('workspaceOfflineSyncAllButton'),
                  onPressed: _syncing ? null : _syncAll,
                  icon: const Icon(Icons.sync),
                  label: Text(l10n.workspaceOfflineSyncAll),
                ),
              ),
            for (final entry in entries)
              Card(
                child: ListTile(
                  key: Key('offline-pdf-${entry.contentFileId}'),
                  leading: Icon(
                    entry.hasPendingSync
                        ? Icons.sync_problem_outlined
                        : Icons.offline_pin_outlined,
                  ),
                  title: Text(entry.title),
                  subtitle: Text(
                    entry.hasPendingSync
                        ? '${l10n.workspaceOfflineMeta(entry.pageCount, _formatBytes(entry.sizeBytes))} · ${l10n.offlinePendingSyncBanner}'
                        : l10n.workspaceOfflineMeta(
                            entry.pageCount,
                            _formatBytes(entry.sizeBytes),
                          ),
                  ),
                  onTap: () async {
                    final doc = CatalogDocument(
                      associationId: entry.contentFileId,
                      fileId: entry.fileId,
                      filename: entry.filename,
                      locale: entry.locale,
                      pageCount: entry.pageCount,
                      textAvailable: entry.textAvailable,
                      sha256: entry.sha256,
                      sizeBytes: entry.sizeBytes,
                    );
                    await Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => PdfReaderScreen(
                          document: doc,
                          title: entry.title,
                        ),
                      ),
                    );
                    _reload();
                  },
                  trailing: IconButton(
                    tooltip: l10n.offlineRemoveAction,
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () async {
                      final confirmed = await showDialog<bool>(
                        context: context,
                        builder: (dialogContext) => AlertDialog(
                          title: Text(l10n.offlineRemoveAction),
                          content: Text(l10n.workspaceOfflineRemoveConfirm),
                          actions: [
                            TextButton(
                              onPressed: () =>
                                  Navigator.of(dialogContext).pop(false),
                              child: Text(l10n.workspaceCancel),
                            ),
                            FilledButton(
                              onPressed: () =>
                                  Navigator.of(dialogContext).pop(true),
                              child: Text(l10n.workspaceDelete),
                            ),
                          ],
                        ),
                      );
                      if (confirmed != true) return;
                      await ref
                          .read(offlinePdfManagerProvider)
                          .removeDownload(entry.contentFileId);
                      _reload();
                    },
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
