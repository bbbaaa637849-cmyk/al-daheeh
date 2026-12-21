import 'package:api_client/api_client.dart';
import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:student_admin/features/content/domain/admin_content_repository.dart';
import 'package:student_admin/features/content/presentation/admin_content_controller.dart';
import 'package:student_admin/features/content/presentation/admin_curriculum_files_panel.dart';
import 'package:student_admin/features/content/presentation/admin_shell_layout.dart';
import 'package:student_admin/features/management/presentation/admin_accounts_screen.dart';
import 'package:student_admin/features/management/presentation/admin_overview_screen.dart';
import 'package:student_admin/features/management/presentation/admin_questions_screen.dart';
import 'package:student_admin/features/management/presentation/admin_quizzes_screen.dart';
import 'package:student_admin/features/notifications/presentation/admin_notifications_screen.dart';
import 'package:student_admin/l10n/generated/app_localizations.dart';

final class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({
    super.key,
    required this.user,
    required this.themeMode,
    required this.onThemeModeChanged,
    required this.onLocaleChanged,
  });

  final AuthenticatedUser user;
  final ThemeMode themeMode;
  final ValueChanged<ThemeMode> onThemeModeChanged;
  final ValueChanged<Locale> onLocaleChanged;

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

final class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  var _index = 0;

  static const _icons = <IconData>[
    Icons.dashboard_outlined,
    Icons.people_outline,
    Icons.admin_panel_settings_outlined,
    Icons.school_outlined,
    Icons.category_outlined,
    Icons.format_list_numbered,
    Icons.play_lesson_outlined,
    Icons.menu_book_outlined,
    Icons.summarize_outlined,
    Icons.picture_as_pdf_outlined,
    Icons.quiz_outlined,
    Icons.fact_check_outlined,
    Icons.manage_search_outlined,
    Icons.notifications_outlined,
    Icons.settings_outlined,
  ];

  Widget _panel() => switch (_index) {
    0 => AdminOverviewScreen(
      onNavigate: (index) => setState(() => _index = index),
    ),
    1 => const AdminAccountsScreen(role: 'student'),
    2 => const AdminAccountsScreen(role: 'admin'),
    3 => const NamedManagementPanel(resource: 'subjects'),
    4 => const NamedManagementPanel(resource: 'categories'),
    5 => const NamedManagementPanel(resource: 'chapters'),
    6 => const ContentManagementPanel(mode: 'lesson'),
    7 => const ContentManagementPanel(mode: 'book'),
    8 => const ContentManagementPanel(mode: 'summary'),
    9 => const AdminCurriculumFilesPanel(),
    10 => const AdminQuestionsScreen(),
    11 => const AdminQuizzesScreen(),
    13 => const AdminNotificationsScreen(),
    14 => AdminSettingsPanel(
      themeMode: widget.themeMode,
      onThemeModeChanged: widget.onThemeModeChanged,
      onLocaleChanged: widget.onLocaleChanged,
    ),
    _ => const ContentManagementPanel(mode: 'ai'),
  };

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final labels = [
      l.dashboard,
      l.students,
      l.admins,
      l.subjects,
      l.categories,
      l.chapters,
      l.lessons,
      l.books,
      l.summaries,
      l.curriculumPdfNav,
      l.questions,
      l.quizzes,
      l.aiSources,
      l.notificationsTitle,
      l.settingsTitle,
    ];
    return AdminShellLayout(
      user: widget.user,
      labels: labels,
      icons: _icons,
      selectedIndex: _index,
      onSelected: (index) => setState(() => _index = index),
      themeMode: widget.themeMode,
      onThemeModeChanged: widget.onThemeModeChanged,
      onLocaleChanged: widget.onLocaleChanged,
      child: _panel(),
    );
  }
}

final class NamedManagementPanel extends ConsumerStatefulWidget {
  const NamedManagementPanel({super.key, required this.resource});

  final String resource;

  @override
  ConsumerState<NamedManagementPanel> createState() =>
      _NamedManagementPanelState();
}

final class _NamedManagementPanelState
    extends ConsumerState<NamedManagementPanel> {
  final _search = TextEditingController();
  late Future<_NamedData> _future;
  Future<AdminNamedItemPage>? _subjectOptions;
  final _items = <AdminNamedItem>[];
  String? _cursor;
  String? _status;
  String? _subjectId;
  bool _loadingMore = false;

  AdminContentRepository get _repository =>
      ref.read(adminContentRepositoryProvider);

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<_NamedData> _load() async {
    try {
      final pageFuture = _repository.namedPage(
        resource: widget.resource,
        query: _search.text,
        status: _status,
        subjectId: _subjectId,
      );
      final subjectFuture = widget.resource == 'chapters'
          ? (_subjectOptions ??= _repository.subjects())
          : null;
      final results = subjectFuture == null
          ? [await pageFuture]
          : await Future.wait([pageFuture, subjectFuture]);
      final page = results[0];
      final subjects = results.length == 1
          ? <AdminNamedItem>[]
          : results[1].items;
      _items
        ..clear()
        ..addAll(page.items);
      _cursor = page.nextCursor;
      return _NamedData(items: page.items, subjects: subjects);
    } on Object {
      _subjectOptions = null;
      rethrow;
    }
  }

  void _refresh() => setState(() {
    _future = _load();
  });

  Future<void> _loadMore() async {
    if (_cursor == null || _loadingMore) return;
    setState(() => _loadingMore = true);
    try {
      final page = await _repository.namedPage(
        resource: widget.resource,
        query: _search.text,
        status: _status,
        subjectId: _subjectId,
        cursor: _cursor,
      );
      if (mounted) {
        setState(() {
          _items.addAll(page.items);
          _cursor = page.nextCursor;
        });
      }
    } on Object {
      if (mounted) _showFailure(context);
    } finally {
      if (mounted) setState(() => _loadingMore = false);
    }
  }

  Future<void> _edit(
    AdminNamedItem? existing,
    List<AdminNamedItem> subjects,
  ) async {
    final result = await showDialog<_NamedForm>(
      context: context,
      builder: (_) => NamedEditorDialog(
        resource: widget.resource,
        existing: existing,
        subjects: subjects,
      ),
    );
    if (result == null || !mounted) return;
    if (existing?.status == 'published' &&
        result.status != 'published' &&
        !await _confirm(
          context,
          AppLocalizations.of(context).confirmUnpublish,
        )) {
      return;
    }
    try {
      if (existing == null) {
        await _repository.createNamed(
          resource: widget.resource,
          subjectId: result.subjectId,
          translations: result.translations,
          status: result.status,
          sortOrder: result.sortOrder,
        );
      } else {
        await _repository.updateNamed(
          resource: widget.resource,
          id: existing.id,
          subjectId: result.subjectId,
          translations: result.translations,
          status: result.status,
          sortOrder: result.sortOrder,
        );
      }
      if (mounted) _refresh();
    } on Object {
      if (mounted) _showFailure(context);
    }
  }

  Future<void> _archive(AdminNamedItem item) async {
    if (!await _confirm(context, AppLocalizations.of(context).confirmArchive)) {
      return;
    }
    try {
      await _repository.archiveNamed(resource: widget.resource, id: item.id);
      if (mounted) _refresh();
    } on Object {
      if (mounted) _showFailure(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context);
    return FutureBuilder<_NamedData>(
      future: _future,
      builder: (context, snapshot) {
        final title = _resourceLabel(localizations, widget.resource);
        return _ManagementScaffold(
          title: title,
          onAdd: snapshot.hasData
              ? () => _edit(null, snapshot.data!.subjects)
              : null,
          header: Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(20, 8, 20, 8),
            child: Wrap(
              spacing: 10,
              runSpacing: 8,
              children: [
                SizedBox(
                  width: 260,
                  child: TextField(
                    controller: _search,
                    onSubmitted: (_) => _refresh(),
                    decoration: InputDecoration(
                      labelText: localizations.search,
                      border: const OutlineInputBorder(),
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: IconButton(
                        onPressed: _refresh,
                        icon: const Icon(Icons.arrow_forward),
                      ),
                    ),
                  ),
                ),
                SizedBox(
                  width: 160,
                  child: DropdownButtonFormField<String?>(
                    isExpanded: true,
                    initialValue: _status,
                    decoration: InputDecoration(
                      labelText: localizations.status,
                    ),
                    items: [
                      DropdownMenuItem(
                        value: null,
                        child: Text(localizations.allStatuses),
                      ),
                      DropdownMenuItem(
                        value: 'draft',
                        child: Text(localizations.draft),
                      ),
                      DropdownMenuItem(
                        value: 'published',
                        child: Text(localizations.published),
                      ),
                      DropdownMenuItem(
                        value: 'archived',
                        child: Text(localizations.archived),
                      ),
                    ],
                    onChanged: (value) {
                      _status = value;
                      _refresh();
                    },
                  ),
                ),
                if (widget.resource == 'chapters')
                  SizedBox(
                    width: 180,
                    child: DropdownButtonFormField<String?>(
                      isExpanded: true,
                      initialValue: _subjectId,
                      decoration: InputDecoration(
                        labelText: localizations.subject,
                      ),
                      items: [
                        DropdownMenuItem(
                          value: null,
                          child: Text(localizations.allSubjects),
                        ),
                        if (snapshot.hasData)
                          for (final subject in snapshot.requireData.subjects)
                            DropdownMenuItem(
                              value: subject.id,
                              child: Text(_preferredName(subject).name),
                            ),
                      ],
                      onChanged: (value) {
                        _subjectId = value;
                        _refresh();
                      },
                    ),
                  ),
              ],
            ),
          ),
          child: _futureBody(
            context,
            snapshot,
            onRetry: _refresh,
            data: (data) {
              if (_items.isEmpty) return _empty(context);
              return ListView.separated(
                padding: const EdgeInsetsDirectional.all(20),
                itemCount: _items.length + (_cursor == null ? 0 : 1),
                separatorBuilder: (_, __) => const Divider(),
                itemBuilder: (_, index) {
                  if (index == _items.length) {
                    return Center(
                      child: OutlinedButton(
                        onPressed: _loadingMore ? null : _loadMore,
                        child: Text(localizations.loadMore),
                      ),
                    );
                  }
                  final item = _items[index];
                  final translation = _preferredName(item);
                  return ListTile(
                    key: Key('${widget.resource}-${item.id}'),
                    title: Text(translation.name),
                    subtitle: Text(_statusLabel(localizations, item.status)),
                    trailing: Wrap(
                      children: [
                        IconButton(
                          tooltip: localizations.edit,
                          onPressed: () => _edit(item, data.subjects),
                          icon: const Icon(Icons.edit_outlined),
                        ),
                        IconButton(
                          tooltip: localizations.archive,
                          onPressed: item.status == 'archived'
                              ? null
                              : () => _archive(item),
                          icon: const Icon(Icons.archive_outlined),
                        ),
                      ],
                    ),
                  );
                },
              );
            },
          ),
        );
      },
    );
  }
}

final class ContentManagementPanel extends ConsumerStatefulWidget {
  const ContentManagementPanel({super.key, this.mode = 'all'});

  final String mode;

  @override
  ConsumerState<ContentManagementPanel> createState() =>
      _ContentManagementPanelState();
}

final class _ContentManagementPanelState
    extends ConsumerState<ContentManagementPanel> {
  final _search = TextEditingController();
  late Future<_ContentData> _future;
  Future<List<AdminNamedItemPage>>? _lookups;
  final _items = <AdminEducationalContent>[];
  String? _cursor;
  String? _subjectId;
  String? _status;
  bool _loadingMore = false;

  AdminContentRepository get _repository =>
      ref.read(adminContentRepositoryProvider);

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<_ContentData> _load() async {
    try {
      final pageFuture = _repository.contentPage(
        query: _search.text,
        kind: const {'lesson', 'book', 'summary'}.contains(widget.mode)
            ? widget.mode
            : null,
        subjectId: _subjectId,
        status: _status,
      );
      final lookupsFuture = _lookups ??= Future.wait([
        _repository.subjects(),
        _repository.categories(),
        _repository.chapters(),
      ]);
      final results = await Future.wait<Object>([pageFuture, lookupsFuture]);
      final page = results[0] as AdminContentPage;
      final lookups = results[1] as List<AdminNamedItemPage>;
      _items
        ..clear()
        ..addAll(page.items);
      _cursor = page.nextCursor;
      return _ContentData(
        items: page.items,
        subjects: lookups[0].items,
        categories: lookups[1].items,
        chapters: lookups[2].items,
      );
    } on Object {
      _lookups = null;
      rethrow;
    }
  }

  void _refresh() => setState(() {
    _future = _load();
  });

  Future<void> _loadMore() async {
    if (_cursor == null || _loadingMore) return;
    setState(() => _loadingMore = true);
    try {
      final page = await _repository.contentPage(
        query: _search.text,
        kind: const {'lesson', 'book', 'summary'}.contains(widget.mode)
            ? widget.mode
            : null,
        subjectId: _subjectId,
        status: _status,
        cursor: _cursor,
      );
      if (mounted) {
        setState(() {
          _items.addAll(page.items);
          _cursor = page.nextCursor;
        });
      }
    } on Object {
      if (mounted) _showFailure(context);
    } finally {
      if (mounted) setState(() => _loadingMore = false);
    }
  }

  Future<void> _edit(
    AdminEducationalContent? existing,
    _ContentData data,
  ) async {
    final form = await showDialog<_ContentForm>(
      context: context,
      builder: (_) => _ContentEditorDialog(
        existing: existing,
        data: data,
        defaultKind: widget.mode,
      ),
    );
    if (form == null || !mounted) return;
    if (existing?.status == 'published' &&
        form.status != 'published' &&
        !await _confirm(
          context,
          AppLocalizations.of(context).confirmUnpublish,
        )) {
      return;
    }
    try {
      if (existing == null) {
        await _repository.createContent(
          kind: form.kind,
          subjectId: form.subjectId,
          chapterId: form.chapterId,
          categoryId: form.categoryId,
          translations: form.translations,
          status: form.status,
          sortOrder: form.sortOrder,
        );
      } else {
        await _repository.updateContent(
          existing: existing,
          subjectId: form.subjectId,
          chapterId: form.chapterId,
          categoryId: form.categoryId,
          translations: form.translations,
          status: form.status,
          sortOrder: form.sortOrder,
        );
      }
      if (mounted) _refresh();
    } on Object {
      if (mounted) _showFailure(context);
    }
  }

  Future<void> _archive(AdminEducationalContent item) async {
    if (!await _confirm(context, AppLocalizations.of(context).confirmArchive)) {
      return;
    }
    try {
      await _repository.archiveContent(item.id);
      if (mounted) _refresh();
    } on Object {
      if (mounted) _showFailure(context);
    }
  }

  Future<XFile?> _pickPdf() {
    return openFile(
      acceptedTypeGroups: const [
        XTypeGroup(
          label: 'PDF',
          extensions: ['pdf'],
          mimeTypes: ['application/pdf'],
        ),
      ],
    );
  }

  Future<void> _upload(AdminEducationalContent item) async {
    final locale = await _chooseDocumentLocale();
    if (locale == null) return;
    final file = await _pickPdf();
    if (file == null) return;
    try {
      await _repository.uploadPdf(
        contentId: item.id,
        filename: file.name,
        bytes: await file.readAsBytes(),
        locale: locale,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context).pdfUploaded)),
        );
      }
      _refresh();
    } on Object {
      if (mounted) _showFailure(context);
    }
  }

  Future<String?> _chooseDocumentLocale() {
    final localizations = AppLocalizations.of(context);
    return showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text(localizations.fileLocale),
        children: [
          SimpleDialogOption(
            onPressed: () => Navigator.of(context).pop('en'),
            child: Text(localizations.englishLanguage),
          ),
          SimpleDialogOption(
            onPressed: () => Navigator.of(context).pop('ar'),
            child: Text(localizations.arabicLanguage),
          ),
        ],
      ),
    );
  }

  Future<void> _replace(
    AdminEducationalContent item,
    ContentDocument document,
  ) async {
    if (!await _confirm(
      context,
      AppLocalizations.of(context).confirmReplacePdf,
    )) {
      return;
    }
    final file = await _pickPdf();
    if (file == null) return;
    try {
      await _repository.replacePdf(
        contentId: item.id,
        associationId: document.associationId,
        filename: file.name,
        bytes: await file.readAsBytes(),
      );
      _refresh();
    } on Object {
      if (mounted) _showFailure(context);
    }
  }

  Future<void> _deletePdf(
    AdminEducationalContent item,
    ContentDocument document,
  ) async {
    if (!await _confirm(
      context,
      AppLocalizations.of(context).confirmDeletePdf,
    )) {
      return;
    }
    try {
      await _repository.deletePdf(
        contentId: item.id,
        associationId: document.associationId,
      );
      _refresh();
    } on Object {
      if (mounted) _showFailure(context);
    }
  }

  Future<void> _manageRag(AdminEducationalContent item) async {
    await showDialog<void>(
      context: context,
      builder: (_) => _RagManagementDialog(item: item, repository: _repository),
    );
  }

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context);
    return FutureBuilder<_ContentData>(
      future: _future,
      builder: (context, snapshot) => _ManagementScaffold(
        title: switch (widget.mode) {
          'lesson' => localizations.lessons,
          'book' => localizations.books,
          'summary' => localizations.summaries,
          'files' => localizations.files,
          'ai' => localizations.aiSources,
          _ => localizations.content,
        },
        showAdd: widget.mode != 'files' && widget.mode != 'ai',
        onAdd:
            widget.mode == 'files' || widget.mode == 'ai' || !snapshot.hasData
            ? null
            : () => _edit(null, snapshot.data!),
        header: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(20, 12, 20, 0),
          child: Wrap(
            spacing: 10,
            runSpacing: 8,
            children: [
              SizedBox(
                width: 260,
                child: TextField(
                  key: const Key('adminContentSearch'),
                  controller: _search,
                  onSubmitted: (_) => _refresh(),
                  decoration: InputDecoration(
                    labelText: localizations.search,
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: IconButton(
                      onPressed: _refresh,
                      icon: const Icon(Icons.arrow_forward),
                    ),
                    border: const OutlineInputBorder(),
                  ),
                ),
              ),
              SizedBox(
                width: 180,
                child: DropdownButtonFormField<String?>(
                  isExpanded: true,
                  initialValue: _subjectId,
                  decoration: InputDecoration(labelText: localizations.subject),
                  items: [
                    DropdownMenuItem(
                      value: null,
                      child: Text(localizations.allSubjects),
                    ),
                    if (snapshot.hasData)
                      for (final subject in snapshot.requireData.subjects)
                        DropdownMenuItem(
                          value: subject.id,
                          child: Text(_preferredName(subject).name),
                        ),
                  ],
                  onChanged: (value) {
                    _subjectId = value;
                    _refresh();
                  },
                ),
              ),
              SizedBox(
                width: 150,
                child: DropdownButtonFormField<String?>(
                  isExpanded: true,
                  initialValue: _status,
                  decoration: InputDecoration(labelText: localizations.status),
                  items: [
                    DropdownMenuItem(
                      value: null,
                      child: Text(localizations.allStatuses),
                    ),
                    DropdownMenuItem(
                      value: 'draft',
                      child: Text(localizations.draft),
                    ),
                    DropdownMenuItem(
                      value: 'published',
                      child: Text(localizations.published),
                    ),
                    DropdownMenuItem(
                      value: 'archived',
                      child: Text(localizations.archived),
                    ),
                  ],
                  onChanged: (value) {
                    _status = value;
                    _refresh();
                  },
                ),
              ),
            ],
          ),
        ),
        child: _futureBody(
          context,
          snapshot,
          onRetry: _refresh,
          data: (data) {
            if (_items.isEmpty) return _empty(context);
            return ListView.separated(
              padding: const EdgeInsetsDirectional.all(20),
              itemCount: _items.length + (_cursor == null ? 0 : 1),
              separatorBuilder: (_, __) => const Divider(),
              itemBuilder: (_, index) {
                if (index == _items.length) {
                  return Center(
                    child: OutlinedButton(
                      onPressed: _loadingMore ? null : _loadMore,
                      child: Text(localizations.loadMore),
                    ),
                  );
                }
                final item = _items[index];
                final translation = _preferredContent(item);
                return ExpansionTile(
                  key: Key('admin-content-${item.id}'),
                  leading: Icon(_kindIcon(item.kind)),
                  title: Text(translation.title),
                  subtitle: Text(
                    '${_kindLabel(localizations, item.kind)} • '
                    '${_statusLabel(localizations, item.status)}',
                  ),
                  trailing: PopupMenuButton<String>(
                    key: Key('admin-content-actions-${item.id}'),
                    tooltip: localizations.actions,
                    onSelected: (action) => switch (action) {
                      'edit' => _edit(item, data),
                      'upload' => _upload(item),
                      'rag' => _manageRag(item),
                      _ => _archive(item),
                    },
                    itemBuilder: (_) => [
                      if (widget.mode != 'files' && widget.mode != 'ai')
                        PopupMenuItem(
                          value: 'edit',
                          child: Text(localizations.edit),
                        ),
                      if (widget.mode != 'ai')
                        PopupMenuItem(
                          value: 'upload',
                          child: Text(localizations.uploadPdf),
                        ),
                      if (widget.mode != 'files')
                        PopupMenuItem(
                          value: 'rag',
                          child: Text(localizations.manageAiSearch),
                        ),
                      if (widget.mode != 'files' &&
                          widget.mode != 'ai' &&
                          item.status != 'archived')
                        PopupMenuItem(
                          value: 'archive',
                          child: Text(localizations.archive),
                        ),
                    ],
                  ),
                  children: item.files.isEmpty
                      ? [ListTile(title: Text(localizations.empty))]
                      : item.files
                            .map(
                              (document) => ListTile(
                                leading: const Icon(Icons.picture_as_pdf),
                                title: Text(document.originalFilename),
                                subtitle: Text(
                                  localizations.documentPages(
                                    document.pageCount,
                                  ),
                                ),
                                trailing: widget.mode == 'ai'
                                    ? null
                                    : Wrap(
                                        children: [
                                          IconButton(
                                            tooltip: localizations.replacePdf,
                                            onPressed: () =>
                                                _replace(item, document),
                                            icon: const Icon(
                                              Icons.find_replace,
                                            ),
                                          ),
                                          IconButton(
                                            tooltip: localizations.deletePdf,
                                            onPressed: () =>
                                                _deletePdf(item, document),
                                            icon: const Icon(
                                              Icons.delete_outline,
                                            ),
                                          ),
                                        ],
                                      ),
                              ),
                            )
                            .toList(growable: false),
                );
              },
            );
          },
        ),
      ),
    );
  }
}

final class _RagManagementDialog extends StatefulWidget {
  const _RagManagementDialog({required this.item, required this.repository});

  final AdminEducationalContent item;
  final AdminContentRepository repository;

  @override
  State<_RagManagementDialog> createState() => _RagManagementDialogState();
}

final class _RagManagementDialogState extends State<_RagManagementDialog> {
  late Future<RAGContentStatusDto> _status;
  bool _busy = false;
  String? _operationError;

  @override
  void initState() {
    super.initState();
    _status = widget.repository.ragStatus(widget.item.id);
  }

  Future<void> _process({required bool force}) async {
    setState(() {
      _busy = true;
      _operationError = null;
    });
    try {
      final result = await widget.repository.processRag(
        widget.item.id,
        force: force,
      );
      if (mounted) setState(() => _status = Future.value(result));
    } on Object {
      if (mounted) {
        setState(
          () =>
              _operationError = AppLocalizations.of(context).ragOperationFailed,
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _remove() async {
    if (!await _confirm(
      context,
      AppLocalizations.of(context).confirmRemoveAiSource,
    )) {
      return;
    }
    setState(() {
      _busy = true;
      _operationError = null;
    });
    try {
      await widget.repository.removeRag(widget.item.id);
      if (mounted) {
        setState(
          () => _status = Future.value(
            RAGContentStatusDto(contentId: widget.item.id, items: const []),
          ),
        );
      }
    } on Object {
      if (mounted) {
        setState(
          () =>
              _operationError = AppLocalizations.of(context).ragOperationFailed,
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(localizations.aiSearchStatus),
      content: SizedBox(
        width: 640,
        height: 360,
        child: Column(
          children: [
            if (_busy) const LinearProgressIndicator(),
            if (_operationError != null)
              Padding(
                padding: const EdgeInsetsDirectional.all(8),
                child: Text(
                  _operationError!,
                  key: const Key('ragOperationError'),
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
            Expanded(
              child: FutureBuilder<RAGContentStatusDto>(
                future: _status,
                builder: (context, snapshot) {
                  if (snapshot.connectionState != ConnectionState.done) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snapshot.hasError) {
                    return Center(
                      child: Text(localizations.ragStatusLoadFailed),
                    );
                  }
                  final items = snapshot.data!.items;
                  if (items.isEmpty) {
                    return Center(
                      key: const Key('ragEmptyStatus'),
                      child: Text(localizations.ragNotProcessed),
                    );
                  }
                  return ListView.separated(
                    itemCount: items.length,
                    separatorBuilder: (_, __) => const Divider(),
                    itemBuilder: (_, index) {
                      final item = items[index];
                      return ListTile(
                        key: Key('rag-ingestion-${item.id}'),
                        leading: Icon(
                          item.status == 'completed'
                              ? Icons.check_circle_outline
                              : item.status == 'failed'
                              ? Icons.error_outline
                              : Icons.hourglass_top,
                        ),
                        title: Text(
                          '${_ragSourceLabel(localizations, item.sourceKind)} • '
                          '${item.locale.toUpperCase()} • '
                          '${_ragStatusLabel(localizations, item.status)}',
                        ),
                        subtitle: Text(
                          item.errorDetail ??
                              localizations.ragChunkCount(item.chunkCount),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          key: const Key('removeRagAction'),
          onPressed: _busy ? null : _remove,
          child: Text(localizations.removeAiSearch),
        ),
        OutlinedButton(
          key: const Key('reprocessRagAction'),
          onPressed: _busy
              ? null
              : () async {
                  if (await _confirm(
                    context,
                    localizations.confirmReprocessAiSource,
                  )) {
                    await _process(force: true);
                  }
                },
          child: Text(localizations.reprocessAiSearch),
        ),
        FilledButton(
          key: const Key('processRagAction'),
          onPressed: _busy ? null : () => _process(force: false),
          child: Text(localizations.processAiSearch),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(localizations.cancel),
        ),
      ],
    );
  }
}

final class NamedEditorDialog extends StatefulWidget {
  const NamedEditorDialog({
    super.key,
    required this.resource,
    required this.subjects,
    this.existing,
  });

  final String resource;
  final List<AdminNamedItem> subjects;
  final AdminNamedItem? existing;

  @override
  State<NamedEditorDialog> createState() => _NamedEditorDialogState();
}

final class _NamedEditorDialogState extends State<NamedEditorDialog> {
  final _key = GlobalKey<FormState>();
  late final TextEditingController _englishName;
  late final TextEditingController _arabicName;
  late final TextEditingController _englishDescription;
  late final TextEditingController _arabicDescription;
  late final TextEditingController _sortOrder;
  late String _status;
  String? _subjectId;

  @override
  void initState() {
    super.initState();
    final english = _translation(widget.existing, 'en');
    final arabic = _translation(widget.existing, 'ar');
    _englishName = TextEditingController(text: english?.name);
    _arabicName = TextEditingController(text: arabic?.name);
    _englishDescription = TextEditingController(text: english?.description);
    _arabicDescription = TextEditingController(text: arabic?.description);
    _sortOrder = TextEditingController(
      text: '${widget.existing?.sortOrder ?? 0}',
    );
    _status = widget.existing?.status ?? 'draft';
    _subjectId =
        widget.existing?.subjectId ??
        (widget.subjects.isEmpty ? null : widget.subjects.first.id);
  }

  @override
  void dispose() {
    _englishName.dispose();
    _arabicName.dispose();
    _englishDescription.dispose();
    _arabicDescription.dispose();
    _sortOrder.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_key.currentState!.validate()) return;
    Navigator.of(context).pop(
      _NamedForm(
        subjectId: _subjectId,
        translations: [
          NamedTranslationInput(
            locale: 'en',
            name: _englishName.text,
            description: _emptyToNull(_englishDescription.text),
          ),
          NamedTranslationInput(
            locale: 'ar',
            name: _arabicName.text,
            description: _emptyToNull(_arabicDescription.text),
          ),
        ],
        status: _status,
        sortOrder: int.parse(_sortOrder.text),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(_resourceLabel(localizations, widget.resource)),
      content: SizedBox(
        width: 620,
        child: Form(
          key: _key,
          child: SingleChildScrollView(
            child: Column(
              children: [
                if (widget.resource == 'chapters')
                  DropdownButtonFormField<String>(
                    initialValue: _subjectId,
                    decoration: InputDecoration(
                      labelText: localizations.subject,
                    ),
                    items: widget.subjects
                        .map(
                          (item) => DropdownMenuItem(
                            value: item.id,
                            child: Text(_preferredName(item).name),
                          ),
                        )
                        .toList(growable: false),
                    validator: (value) =>
                        value == null ? localizations.requiredField : null,
                    onChanged: (value) => setState(() => _subjectId = value),
                  ),
                _requiredText(
                  _englishName,
                  localizations.englishName,
                  localizations,
                ),
                _requiredText(
                  _arabicName,
                  localizations.arabicName,
                  localizations,
                ),
                _optionalText(
                  _englishDescription,
                  localizations.englishDescription,
                ),
                _optionalText(
                  _arabicDescription,
                  localizations.arabicDescription,
                ),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _status,
                        decoration: InputDecoration(
                          labelText: localizations.status,
                        ),
                        items: _statusItems(localizations),
                        onChanged: (value) => setState(() => _status = value!),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _sortOrder,
                        decoration: InputDecoration(
                          labelText: localizations.sortOrder,
                        ),
                        keyboardType: TextInputType.number,
                        validator: (value) => int.tryParse(value ?? '') == null
                            ? localizations.requiredField
                            : null,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(localizations.cancel),
        ),
        FilledButton(onPressed: _submit, child: Text(localizations.save)),
      ],
    );
  }
}

final class _ContentEditorDialog extends StatefulWidget {
  const _ContentEditorDialog({
    required this.data,
    required this.defaultKind,
    this.existing,
  });

  final _ContentData data;
  final String defaultKind;
  final AdminEducationalContent? existing;

  @override
  State<_ContentEditorDialog> createState() => _ContentEditorDialogState();
}

final class _ContentEditorDialogState extends State<_ContentEditorDialog> {
  final _key = GlobalKey<FormState>();
  late final TextEditingController _englishTitle;
  late final TextEditingController _arabicTitle;
  late final TextEditingController _englishBody;
  late final TextEditingController _arabicBody;
  late final TextEditingController _sortOrder;
  late String _kind;
  late String _status;
  String? _subjectId;
  String? _chapterId;
  String? _categoryId;

  @override
  void initState() {
    super.initState();
    final english = _contentTranslation(widget.existing, 'en');
    final arabic = _contentTranslation(widget.existing, 'ar');
    _englishTitle = TextEditingController(text: english?.title);
    _arabicTitle = TextEditingController(text: arabic?.title);
    _englishBody = TextEditingController(text: english?.body);
    _arabicBody = TextEditingController(text: arabic?.body);
    _sortOrder = TextEditingController(
      text: '${widget.existing?.sortOrder ?? 0}',
    );
    _kind =
        widget.existing?.kind ??
        (widget.defaultKind == 'all' ? 'lesson' : widget.defaultKind);
    _status = widget.existing?.status ?? 'draft';
    _subjectId =
        widget.existing?.subjectId ??
        (widget.data.subjects.isEmpty ? null : widget.data.subjects.first.id);
    _chapterId = widget.existing?.chapterId;
    _categoryId = widget.existing?.categoryId;
  }

  @override
  void dispose() {
    _englishTitle.dispose();
    _arabicTitle.dispose();
    _englishBody.dispose();
    _arabicBody.dispose();
    _sortOrder.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_key.currentState!.validate()) return;
    Navigator.of(context).pop(
      _ContentForm(
        kind: _kind,
        subjectId: _subjectId!,
        chapterId: _chapterId,
        categoryId: _categoryId,
        translations: [
          ContentTranslationInput(
            locale: 'en',
            title: _englishTitle.text,
            body: _emptyToNull(_englishBody.text),
          ),
          ContentTranslationInput(
            locale: 'ar',
            title: _arabicTitle.text,
            body: _emptyToNull(_arabicBody.text),
          ),
        ],
        status: _status,
        sortOrder: int.parse(_sortOrder.text),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context);
    final chapters = widget.data.chapters
        .where((item) => item.subjectId == _subjectId)
        .toList(growable: false);
    return AlertDialog(
      title: Text(localizations.content),
      content: SizedBox(
        width: 720,
        child: Form(
          key: _key,
          child: SingleChildScrollView(
            child: Column(
              children: [
                DropdownButtonFormField<String>(
                  initialValue: _kind,
                  decoration: InputDecoration(labelText: localizations.kind),
                  items: [
                    DropdownMenuItem(
                      value: 'lesson',
                      child: Text(localizations.lesson),
                    ),
                    DropdownMenuItem(
                      value: 'book',
                      child: Text(localizations.book),
                    ),
                    DropdownMenuItem(
                      value: 'summary',
                      child: Text(localizations.summary),
                    ),
                  ],
                  onChanged: widget.existing == null
                      ? (value) => setState(() => _kind = value!)
                      : null,
                ),
                DropdownButtonFormField<String>(
                  initialValue: _subjectId,
                  decoration: InputDecoration(labelText: localizations.subject),
                  items: widget.data.subjects
                      .map(
                        (item) => DropdownMenuItem(
                          value: item.id,
                          child: Text(_preferredName(item).name),
                        ),
                      )
                      .toList(growable: false),
                  validator: (value) =>
                      value == null ? localizations.requiredField : null,
                  onChanged: (value) => setState(() {
                    _subjectId = value;
                    _chapterId = null;
                  }),
                ),
                DropdownButtonFormField<String?>(
                  initialValue: _chapterId,
                  decoration: InputDecoration(labelText: localizations.chapter),
                  items: [
                    DropdownMenuItem<String?>(
                      value: null,
                      child: Text(localizations.optional),
                    ),
                    ...chapters.map(
                      (item) => DropdownMenuItem<String?>(
                        value: item.id,
                        child: Text(_preferredName(item).name),
                      ),
                    ),
                  ],
                  onChanged: (value) => setState(() => _chapterId = value),
                ),
                DropdownButtonFormField<String?>(
                  initialValue: _categoryId,
                  decoration: InputDecoration(
                    labelText: localizations.category,
                  ),
                  items: [
                    DropdownMenuItem<String?>(
                      value: null,
                      child: Text(localizations.optional),
                    ),
                    ...widget.data.categories.map(
                      (item) => DropdownMenuItem<String?>(
                        value: item.id,
                        child: Text(_preferredName(item).name),
                      ),
                    ),
                  ],
                  onChanged: (value) => setState(() => _categoryId = value),
                ),
                _requiredText(
                  _englishTitle,
                  localizations.englishTitle,
                  localizations,
                ),
                _requiredText(
                  _arabicTitle,
                  localizations.arabicTitle,
                  localizations,
                ),
                _optionalText(
                  _englishBody,
                  localizations.englishBody,
                  maxLines: 5,
                ),
                _optionalText(
                  _arabicBody,
                  localizations.arabicBody,
                  maxLines: 5,
                ),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _status,
                        decoration: InputDecoration(
                          labelText: localizations.status,
                        ),
                        items: _statusItems(localizations),
                        onChanged: (value) => setState(() => _status = value!),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _sortOrder,
                        decoration: InputDecoration(
                          labelText: localizations.sortOrder,
                        ),
                        validator: (value) => int.tryParse(value ?? '') == null
                            ? localizations.requiredField
                            : null,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(localizations.cancel),
        ),
        FilledButton(onPressed: _submit, child: Text(localizations.save)),
      ],
    );
  }
}

final class _ManagementScaffold extends StatelessWidget {
  const _ManagementScaffold({
    required this.title,
    required this.onAdd,
    required this.child,
    this.header,
    this.showAdd = true,
  });

  final String title;
  final VoidCallback? onAdd;
  final Widget child;
  final Widget? header;
  final bool showAdd;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(20, 20, 20, 8),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
              ),
              if (showAdd)
                FilledButton.icon(
                  onPressed: onAdd,
                  icon: const Icon(Icons.add),
                  label: Text(AppLocalizations.of(context).add),
                ),
            ],
          ),
        ),
        if (header != null) header!,
        Expanded(child: child),
      ],
    );
  }
}

Widget _futureBody<T>(
  BuildContext context,
  AsyncSnapshot<T> snapshot, {
  required VoidCallback onRetry,
  required Widget Function(T data) data,
}) {
  final localizations = AppLocalizations.of(context);
  if (snapshot.connectionState != ConnectionState.done) {
    return Center(
      child: Semantics(
        label: localizations.loading,
        child: const CircularProgressIndicator(),
      ),
    );
  }
  if (snapshot.hasError) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(localizations.loadFailed),
          const SizedBox(height: 12),
          OutlinedButton(onPressed: onRetry, child: Text(localizations.retry)),
        ],
      ),
    );
  }
  return data(snapshot.data as T);
}

Widget _empty(BuildContext context) {
  return Center(child: Text(AppLocalizations.of(context).empty));
}

TextFormField _requiredText(
  TextEditingController controller,
  String label,
  AppLocalizations localizations,
) {
  return TextFormField(
    controller: controller,
    decoration: InputDecoration(labelText: label),
    validator: (value) => value == null || value.trim().isEmpty
        ? localizations.requiredField
        : null,
  );
}

TextFormField _optionalText(
  TextEditingController controller,
  String label, {
  int maxLines = 2,
}) {
  return TextFormField(
    controller: controller,
    decoration: InputDecoration(labelText: label),
    maxLines: maxLines,
  );
}

List<DropdownMenuItem<String>> _statusItems(AppLocalizations localizations) {
  return [
    DropdownMenuItem(value: 'draft', child: Text(localizations.draft)),
    DropdownMenuItem(value: 'published', child: Text(localizations.published)),
    DropdownMenuItem(value: 'archived', child: Text(localizations.archived)),
  ];
}

String _statusLabel(AppLocalizations localizations, String status) {
  return switch (status) {
    'published' => localizations.published,
    'archived' => localizations.archived,
    _ => localizations.draft,
  };
}

String _resourceLabel(AppLocalizations localizations, String resource) {
  return switch (resource) {
    'categories' => localizations.categories,
    'chapters' => localizations.chapters,
    _ => localizations.subjects,
  };
}

String _kindLabel(AppLocalizations localizations, String kind) {
  return switch (kind) {
    'book' => localizations.book,
    'summary' => localizations.summary,
    _ => localizations.lesson,
  };
}

String _ragSourceLabel(AppLocalizations localizations, String sourceKind) {
  return sourceKind == 'pdf'
      ? localizations.ragPdfSource
      : localizations.ragBodySource;
}

String _ragStatusLabel(AppLocalizations localizations, String status) {
  return switch (status) {
    'queued' => localizations.ragQueued,
    'processing' => localizations.ragProcessing,
    'completed' => localizations.ragCompleted,
    'failed' => localizations.ragFailed,
    'superseded' => localizations.ragSuperseded,
    _ => status,
  };
}

IconData _kindIcon(String kind) {
  return switch (kind) {
    'book' => Icons.menu_book,
    'summary' => Icons.summarize,
    _ => Icons.play_lesson,
  };
}

AdminNamedTranslation _preferredName(AdminNamedItem item) {
  return item.translations.firstWhere(
    (translation) => translation.locale == 'en',
    orElse: () => item.translations.first,
  );
}

AdminNamedTranslation? _translation(AdminNamedItem? item, String locale) {
  if (item == null) return null;
  for (final translation in item.translations) {
    if (translation.locale == locale) return translation;
  }
  return null;
}

AdminContentTranslation _preferredContent(AdminEducationalContent item) {
  return item.translations.firstWhere(
    (translation) => translation.locale == 'en',
    orElse: () => item.translations.first,
  );
}

AdminContentTranslation? _contentTranslation(
  AdminEducationalContent? item,
  String locale,
) {
  if (item == null) return null;
  for (final translation in item.translations) {
    if (translation.locale == locale) return translation;
  }
  return null;
}

String? _emptyToNull(String value) {
  final trimmed = value.trim();
  return trimmed.isEmpty ? null : trimmed;
}

Future<bool> _confirm(BuildContext context, String message) async {
  final localizations = AppLocalizations.of(context);
  return await showDialog<bool>(
        context: context,
        builder: (_) => AlertDialog(
          content: Text(message),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(localizations.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(localizations.confirm),
            ),
          ],
        ),
      ) ??
      false;
}

void _showFailure(BuildContext context) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(AppLocalizations.of(context).operationFailed)),
  );
}

final class _NamedData {
  const _NamedData({required this.items, required this.subjects});

  final List<AdminNamedItem> items;
  final List<AdminNamedItem> subjects;
}

final class _ContentData {
  const _ContentData({
    required this.items,
    required this.subjects,
    required this.categories,
    required this.chapters,
  });

  final List<AdminEducationalContent> items;
  final List<AdminNamedItem> subjects;
  final List<AdminNamedItem> categories;
  final List<AdminNamedItem> chapters;
}

final class _NamedForm {
  const _NamedForm({
    required this.subjectId,
    required this.translations,
    required this.status,
    required this.sortOrder,
  });

  final String? subjectId;
  final List<NamedTranslationInput> translations;
  final String status;
  final int sortOrder;
}

final class _ContentForm {
  const _ContentForm({
    required this.kind,
    required this.subjectId,
    required this.chapterId,
    required this.categoryId,
    required this.translations,
    required this.status,
    required this.sortOrder,
  });

  final String kind;
  final String subjectId;
  final String? chapterId;
  final String? categoryId;
  final List<ContentTranslationInput> translations;
  final String status;
  final int sortOrder;
}
