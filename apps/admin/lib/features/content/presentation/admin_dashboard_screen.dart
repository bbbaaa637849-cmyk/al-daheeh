import 'package:api_client/api_client.dart';
import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:student_admin/core/academic_structure.dart';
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
    Icons.layers_outlined,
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
    3 => const GradeLevelsManagementPanel(),
    4 => const NamedManagementPanel(resource: 'subjects'),
    5 => const NamedManagementPanel(resource: 'categories'),
    6 => const NamedManagementPanel(resource: 'chapters'),
    7 => const ContentManagementPanel(mode: 'lesson'),
    8 => const ContentManagementPanel(mode: 'book'),
    9 => const ContentManagementPanel(mode: 'summary'),
    10 => const AdminCurriculumFilesPanel(),
    11 => const AdminQuestionsScreen(),
    12 => const AdminQuizzesScreen(),
    14 => const AdminNotificationsScreen(),
    15 => AdminSettingsPanel(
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
      l.gradeLevels,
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

final class GradeLevelsManagementPanel extends ConsumerStatefulWidget {
  const GradeLevelsManagementPanel({super.key});

  @override
  ConsumerState<GradeLevelsManagementPanel> createState() =>
      _GradeLevelsManagementPanelState();
}

final class _GradeLevelsManagementPanelState
    extends ConsumerState<GradeLevelsManagementPanel> {
  final _search = TextEditingController();
  late Future<AdminGradeLevelPageDto> _future;
  final _items = <AdminGradeLevelDto>[];
  String? _cursor;
  String? _stage;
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

  Future<AdminGradeLevelPageDto> _load() async {
    final page = await _repository.gradeLevels(
      stage: _stage,
      query: _search.text,
      status: _status,
      limit: 100,
    );
    _items
      ..clear()
      ..addAll(page.items);
    _cursor = page.nextCursor;
    return page;
  }

  void _refresh() => setState(() => _future = _load());

  Future<void> _loadMore() async {
    if (_cursor == null || _loadingMore) return;
    setState(() => _loadingMore = true);
    try {
      final page = await _repository.gradeLevels(
        stage: _stage,
        query: _search.text,
        status: _status,
        cursor: _cursor,
        limit: 100,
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

  Future<void> _edit(AdminGradeLevelDto? existing) async {
    final form = await showDialog<_GradeLevelForm>(
      context: context,
      builder: (_) => _GradeLevelEditorDialog(existing: existing),
    );
    if (form == null || !mounted) return;
    try {
      if (existing == null) {
        await _repository.createGradeLevel(
          code: form.code,
          stage: form.stage,
          gradeNumber: form.gradeNumber,
          nameEn: form.nameEn,
          nameAr: form.nameAr,
          status: form.status,
          sortOrder: form.sortOrder,
        );
      } else {
        await _repository.updateGradeLevel(
          existing.id,
          code: form.code,
          stage: form.stage,
          gradeNumber: form.gradeNumber,
          nameEn: form.nameEn,
          nameAr: form.nameAr,
          status: form.status,
          sortOrder: form.sortOrder,
        );
      }
      if (mounted) _refresh();
    } on Object {
      if (mounted) _showFailure(context);
    }
  }

  Future<void> _delete(AdminGradeLevelDto item) async {
    if (!await _confirm(
      context,
      AppLocalizations.of(context).confirmDeleteGradeLevel,
    )) {
      return;
    }
    try {
      await _repository.deleteGradeLevel(item.id);
      if (mounted) _refresh();
    } on Object {
      if (mounted) _showFailure(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context);
    final languageCode = Localizations.localeOf(context).languageCode;
    return FutureBuilder<AdminGradeLevelPageDto>(
      future: _future,
      builder: (context, snapshot) => _ManagementScaffold(
        title: localizations.gradeLevels,
        onAdd: snapshot.hasData ? () => _edit(null) : null,
        header: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(20, 8, 20, 8),
          child: Wrap(
            spacing: 10,
            runSpacing: 8,
            children: [
              SizedBox(
                width: 240,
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
                width: 180,
                child: DropdownButtonFormField<String?>(
                  isExpanded: true,
                  initialValue: _stage,
                  decoration: InputDecoration(labelText: localizations.stage),
                  items: [
                    DropdownMenuItem(
                      value: null,
                      child: Text(localizations.allStages),
                    ),
                    for (final stage in kEgyptianStages)
                      DropdownMenuItem(
                        value: stage,
                        child: Text(stageLabel(localizations, stage)),
                      ),
                  ],
                  onChanged: (value) {
                    _stage = value;
                    _refresh();
                  },
                ),
              ),
              SizedBox(
                width: 160,
                child: DropdownButtonFormField<String?>(
                  isExpanded: true,
                  initialValue: _status,
                  decoration: InputDecoration(labelText: localizations.status),
                  items: [
                    DropdownMenuItem(
                      value: null,
                      child: Text(localizations.allStatuses),
                    ),
                    ..._statusItems(localizations),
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
          data: (_) {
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
                return ListTile(
                  key: Key('grade-level-${item.id}'),
                  leading: CircleAvatar(child: Text('${item.gradeNumber}')),
                  title: Text(gradeLevelLabel(item, languageCode)),
                  subtitle: Text(
                    '${stageLabel(localizations, item.stage)} • '
                    '${item.code} • ${_statusLabel(localizations, item.status)}',
                  ),
                  trailing: Wrap(
                    children: [
                      IconButton(
                        tooltip: localizations.edit,
                        onPressed: () => _edit(item),
                        icon: const Icon(Icons.edit_outlined),
                      ),
                      IconButton(
                        tooltip: localizations.archive,
                        onPressed: () => _delete(item),
                        icon: const Icon(Icons.delete_outline),
                      ),
                    ],
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}

final class _GradeLevelForm {
  const _GradeLevelForm({
    required this.code,
    required this.stage,
    required this.gradeNumber,
    required this.nameEn,
    required this.nameAr,
    required this.status,
    required this.sortOrder,
  });

  final String code;
  final String stage;
  final int gradeNumber;
  final String nameEn;
  final String nameAr;
  final String status;
  final int sortOrder;
}

final class _GradeLevelEditorDialog extends StatefulWidget {
  const _GradeLevelEditorDialog({this.existing});

  final AdminGradeLevelDto? existing;

  @override
  State<_GradeLevelEditorDialog> createState() =>
      _GradeLevelEditorDialogState();
}

final class _GradeLevelEditorDialogState
    extends State<_GradeLevelEditorDialog> {
  final _key = GlobalKey<FormState>();
  late final _code = TextEditingController(text: widget.existing?.code ?? '');
  late final _nameEn = TextEditingController(
    text: widget.existing?.nameEn ?? '',
  );
  late final _nameAr = TextEditingController(
    text: widget.existing?.nameAr ?? '',
  );
  late final _gradeNumber = TextEditingController(
    text: '${widget.existing?.gradeNumber ?? 1}',
  );
  late final _sortOrder = TextEditingController(
    text: '${widget.existing?.sortOrder ?? 0}',
  );
  late String _stage = widget.existing?.stage ?? 'primary';
  late String _status = widget.existing?.status ?? 'published';

  @override
  void dispose() {
    _code.dispose();
    _nameEn.dispose();
    _nameAr.dispose();
    _gradeNumber.dispose();
    _sortOrder.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_key.currentState!.validate()) return;
    Navigator.of(context).pop(
      _GradeLevelForm(
        code: _code.text.trim(),
        stage: _stage,
        gradeNumber: int.parse(_gradeNumber.text.trim()),
        nameEn: _nameEn.text.trim(),
        nameAr: _nameAr.text.trim(),
        status: _status,
        sortOrder: int.parse(_sortOrder.text.trim()),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(
        widget.existing == null
            ? localizations.addGradeLevel
            : localizations.editGradeLevel,
      ),
      content: SizedBox(
        width: 520,
        child: Form(
          key: _key,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _requiredText(_code, localizations.gradeCode, localizations),
                DropdownButtonFormField<String>(
                  initialValue: _stage,
                  decoration: InputDecoration(labelText: localizations.stage),
                  items: [
                    for (final stage in kEgyptianStages)
                      DropdownMenuItem(
                        value: stage,
                        child: Text(stageLabel(localizations, stage)),
                      ),
                  ],
                  onChanged: (value) => setState(() => _stage = value!),
                ),
                TextFormField(
                  controller: _gradeNumber,
                  decoration: InputDecoration(
                    labelText: localizations.gradeNumber,
                  ),
                  keyboardType: TextInputType.number,
                  validator: (value) {
                    final number = int.tryParse(value ?? '');
                    return number == null || number < 1 || number > 12
                        ? localizations.invalidNumber
                        : null;
                  },
                ),
                _requiredText(
                  _nameEn,
                  localizations.englishName,
                  localizations,
                ),
                _requiredText(
                  _nameAr,
                  localizations.arabicName,
                  localizations,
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
  final _academicYear = TextEditingController();
  late Future<_NamedData> _future;
  Future<AdminNamedItemPage>? _subjectOptions;
  Future<AdminGradeLevelPageDto>? _gradeLevelOptions;
  final _items = <AdminNamedItem>[];
  String? _cursor;
  String? _status;
  String? _subjectId;
  String? _stage;
  String? _gradeLevelId;
  String? _educationTrack;
  String? _stream;
  String? _term;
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
    _academicYear.dispose();
    super.dispose();
  }

  Future<_NamedData> _load() async {
    try {
      final pageFuture = _repository.namedPage(
        resource: widget.resource,
        query: _search.text,
        status: _status,
        subjectId: _subjectId,
        stage: widget.resource == 'subjects' ? _stage : null,
        gradeLevelId: widget.resource == 'subjects' ? _gradeLevelId : null,
        educationTrack: widget.resource == 'subjects' ? _educationTrack : null,
        stream: widget.resource == 'subjects' ? _stream : null,
        term: widget.resource == 'subjects' || widget.resource == 'chapters'
            ? _term
            : null,
        academicYear: widget.resource == 'subjects'
            ? normalizeAcademicYear(_academicYear.text)
            : null,
      );
      final subjectFuture = widget.resource == 'chapters'
          ? (_subjectOptions ??= _repository.subjects())
          : null;
      final gradeFuture = widget.resource == 'subjects'
          ? (_gradeLevelOptions ??= _repository.gradeLevels(limit: 100))
          : null;
      final page = await pageFuture;
      final subjects = subjectFuture == null
          ? <AdminNamedItem>[]
          : (await subjectFuture).items;
      final gradeLevels = gradeFuture == null
          ? <AdminGradeLevelDto>[]
          : (await gradeFuture).items;
      _items
        ..clear()
        ..addAll(page.items);
      _cursor = page.nextCursor;
      return _NamedData(
        items: page.items,
        subjects: subjects,
        gradeLevels: gradeLevels,
      );
    } on Object {
      _subjectOptions = null;
      _gradeLevelOptions = null;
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
        stage: widget.resource == 'subjects' ? _stage : null,
        gradeLevelId: widget.resource == 'subjects' ? _gradeLevelId : null,
        educationTrack: widget.resource == 'subjects' ? _educationTrack : null,
        stream: widget.resource == 'subjects' ? _stream : null,
        term: widget.resource == 'subjects' || widget.resource == 'chapters'
            ? _term
            : null,
        academicYear: widget.resource == 'subjects'
            ? normalizeAcademicYear(_academicYear.text)
            : null,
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
    List<AdminGradeLevelDto> gradeLevels,
  ) async {
    final result = await showDialog<_NamedForm>(
      context: context,
      builder: (_) => NamedEditorDialog(
        resource: widget.resource,
        existing: existing,
        subjects: subjects,
        gradeLevels: gradeLevels,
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
          academicMappings: result.academicMappings,
          term: result.term,
        );
      } else {
        await _repository.updateNamed(
          resource: widget.resource,
          id: existing.id,
          subjectId: result.subjectId,
          translations: result.translations,
          status: result.status,
          sortOrder: result.sortOrder,
          academicMappings: result.academicMappings,
          term: result.term,
          clearTerm: result.clearTerm,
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
    final languageCode = Localizations.localeOf(context).languageCode;
    return FutureBuilder<_NamedData>(
      future: _future,
      builder: (context, snapshot) {
        final title = _resourceLabel(localizations, widget.resource);
        final allGradeLevels = snapshot.data?.gradeLevels ?? const [];
        final filteredGrades = _stage == null
            ? allGradeLevels
            : allGradeLevels.where((item) => item.stage == _stage).toList();
        return _ManagementScaffold(
          title: title,
          onAdd: snapshot.hasData
              ? () => _edit(
                  null,
                  snapshot.data!.subjects,
                  snapshot.data!.gradeLevels,
                )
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
                if (widget.resource == 'subjects') ...[
                  SizedBox(
                    width: 170,
                    child: DropdownButtonFormField<String?>(
                      isExpanded: true,
                      initialValue: _stage,
                      decoration: InputDecoration(
                        labelText: localizations.stage,
                      ),
                      items: [
                        DropdownMenuItem(
                          value: null,
                          child: Text(localizations.allStages),
                        ),
                        for (final stage in kEgyptianStages)
                          DropdownMenuItem(
                            value: stage,
                            child: Text(stageLabel(localizations, stage)),
                          ),
                      ],
                      onChanged: (value) {
                        setState(() {
                          _stage = value;
                          if (_gradeLevelId != null &&
                              value != null &&
                              !allGradeLevels.any(
                                (g) => g.id == _gradeLevelId && g.stage == value,
                              )) {
                            _gradeLevelId = null;
                          }
                        });
                        _refresh();
                      },
                    ),
                  ),
                  SizedBox(
                    width: 210,
                    child: DropdownButtonFormField<String?>(
                      key: ValueKey('subject-grade-filter-$_stage'),
                      isExpanded: true,
                      initialValue:
                          filteredGrades.any((g) => g.id == _gradeLevelId)
                          ? _gradeLevelId
                          : null,
                      decoration: InputDecoration(
                        labelText: localizations.gradeLevel,
                      ),
                      items: [
                        DropdownMenuItem(
                          value: null,
                          child: Text(localizations.allGrades),
                        ),
                        for (final grade in filteredGrades)
                          DropdownMenuItem(
                            value: grade.id,
                            child: Text(gradeLevelLabel(grade, languageCode)),
                          ),
                      ],
                      onChanged: (value) {
                        _gradeLevelId = value;
                        _refresh();
                      },
                    ),
                  ),
                  SizedBox(
                    width: 170,
                    child: DropdownButtonFormField<String?>(
                      isExpanded: true,
                      initialValue: _educationTrack,
                      decoration: InputDecoration(
                        labelText: localizations.educationTrack,
                      ),
                      items: [
                        DropdownMenuItem(
                          value: null,
                          child: Text(localizations.allTracks),
                        ),
                        for (final track in kEgyptianTracks)
                          DropdownMenuItem(
                            value: track,
                            child: Text(trackLabel(localizations, track)),
                          ),
                      ],
                      onChanged: (value) {
                        _educationTrack = value;
                        _refresh();
                      },
                    ),
                  ),
                  SizedBox(
                    width: 180,
                    child: DropdownButtonFormField<String?>(
                      isExpanded: true,
                      initialValue: _stream,
                      decoration: InputDecoration(
                        labelText: localizations.stream,
                      ),
                      items: [
                        DropdownMenuItem(
                          value: null,
                          child: Text(localizations.allStreams),
                        ),
                        for (final stream in kEgyptianStreams)
                          DropdownMenuItem(
                            value: stream,
                            child: Text(streamLabel(localizations, stream)),
                          ),
                      ],
                      onChanged: (value) {
                        _stream = value;
                        _refresh();
                      },
                    ),
                  ),
                  SizedBox(
                    width: 160,
                    child: DropdownButtonFormField<String?>(
                      isExpanded: true,
                      initialValue: _term,
                      decoration: InputDecoration(
                        labelText: localizations.term,
                      ),
                      items: [
                        DropdownMenuItem(
                          value: null,
                          child: Text(localizations.allTerms),
                        ),
                        for (final term in kEgyptianTerms)
                          DropdownMenuItem(
                            value: term,
                            child: Text(termLabel(localizations, term)),
                          ),
                      ],
                      onChanged: (value) {
                        _term = value;
                        _refresh();
                      },
                    ),
                  ),
                  SizedBox(
                    width: 160,
                    child: TextField(
                      controller: _academicYear,
                      onSubmitted: (_) => _refresh(),
                      decoration: InputDecoration(
                        labelText: localizations.academicYear,
                        hintText: localizations.academicYearHint,
                        border: const OutlineInputBorder(),
                        suffixIcon: IconButton(
                          onPressed: _refresh,
                          icon: const Icon(Icons.arrow_forward),
                        ),
                      ),
                    ),
                  ),
                ],
                if (widget.resource == 'chapters') ...[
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
                              child: Text(
                                preferredNamedTitle(subject, languageCode),
                              ),
                            ),
                      ],
                      onChanged: (value) {
                        _subjectId = value;
                        _refresh();
                      },
                    ),
                  ),
                  SizedBox(
                    width: 160,
                    child: DropdownButtonFormField<String?>(
                      isExpanded: true,
                      initialValue: _term,
                      decoration: InputDecoration(
                        labelText: localizations.term,
                      ),
                      items: [
                        DropdownMenuItem(
                          value: null,
                          child: Text(localizations.allTerms),
                        ),
                        for (final term in kEgyptianTerms)
                          DropdownMenuItem(
                            value: term,
                            child: Text(termLabel(localizations, term)),
                          ),
                      ],
                      onChanged: (value) {
                        _term = value;
                        _refresh();
                      },
                    ),
                  ),
                ],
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
                  final itemTitle = preferredNamedTitle(item, languageCode);
                  final statusLine =
                      widget.resource == 'chapters' && item.term != null
                      ? '${_statusLabel(localizations, item.status)} • '
                        '${termLabel(localizations, item.term!)}'
                      : _statusLabel(localizations, item.status);
                  return ListTile(
                    key: Key('${widget.resource}-${item.id}'),
                    title: Text(itemTitle),
                    subtitle:
                        widget.resource == 'subjects' &&
                            item.academicMappings.isNotEmpty
                        ? Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(statusLine),
                              const SizedBox(height: 6),
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: [
                                  for (final mapping
                                      in item.academicMappings.take(4))
                                    Chip(
                                      visualDensity: VisualDensity.compact,
                                      label: Text(
                                        formatAcademicMappingSummary(
                                          localizations,
                                          mapping,
                                          languageCode,
                                        ),
                                      ),
                                    ),
                                  if (item.academicMappings.length > 4)
                                    Chip(
                                      visualDensity: VisualDensity.compact,
                                      label: Text(
                                        '+${item.academicMappings.length - 4}',
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          )
                        : Text(statusLine),
                    trailing: Wrap(
                      children: [
                        IconButton(
                          tooltip: localizations.edit,
                          onPressed: () =>
                              _edit(item, data.subjects, data.gradeLevels),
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
  final _academicYear = TextEditingController();
  late Future<_ContentData> _future;
  Future<List<Object>>? _lookups;
  final _items = <AdminEducationalContent>[];
  String? _cursor;
  String? _subjectId;
  String? _resourceType;
  String? _status;
  String? _stage;
  String? _gradeLevelId;
  String? _educationTrack;
  String? _stream;
  String? _term;
  bool? _ragIndexed;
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
    _academicYear.dispose();
    super.dispose();
  }

  Future<_ContentData> _load() async {
    try {
      final pageFuture = _repository.contentPage(
        query: _search.text,
        kind: const {'lesson', 'book', 'summary'}.contains(widget.mode)
            ? widget.mode
            : null,
        resourceType: _resourceType,
        subjectId: _subjectId,
        status: _status,
        stage: _stage,
        gradeLevelId: _gradeLevelId,
        educationTrack: _educationTrack,
        stream: _stream,
        term: _term,
        academicYear: normalizeAcademicYear(_academicYear.text),
        ragIndexed: widget.mode == 'ai' ? _ragIndexed : null,
      );
      final lookupsFuture = _lookups ??= Future.wait<Object>([
        _repository.subjects(),
        _repository.categories(),
        _repository.chapters(),
        _repository.gradeLevels(limit: 100),
      ]);
      final results = await Future.wait<Object>([pageFuture, lookupsFuture]);
      final page = results[0] as AdminContentPage;
      final lookups = results[1] as List<Object>;
      _items
        ..clear()
        ..addAll(page.items);
      _cursor = page.nextCursor;
      return _ContentData(
        items: page.items,
        subjects: (lookups[0] as AdminNamedItemPage).items,
        categories: (lookups[1] as AdminNamedItemPage).items,
        chapters: (lookups[2] as AdminNamedItemPage).items,
        gradeLevels: (lookups[3] as AdminGradeLevelPageDto).items,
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
        resourceType: _resourceType,
        subjectId: _subjectId,
        status: _status,
        stage: _stage,
        gradeLevelId: _gradeLevelId,
        educationTrack: _educationTrack,
        stream: _stream,
        term: _term,
        academicYear: normalizeAcademicYear(_academicYear.text),
        ragIndexed: widget.mode == 'ai' ? _ragIndexed : null,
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
          resourceType: form.resourceType,
          term: form.term,
          academicYear: form.academicYear,
          authorOrSource: form.authorOrSource,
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
          resourceType: form.resourceType,
          term: form.term,
          academicYear: form.academicYear,
          authorOrSource: form.authorOrSource,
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
    if (mounted) _refresh();
  }

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context);
    final languageCode = Localizations.localeOf(context).languageCode;
    return FutureBuilder<_ContentData>(
      future: _future,
      builder: (context, snapshot) {
        final allGrades = snapshot.data?.gradeLevels ?? const [];
        final filteredGrades = _stage == null
            ? allGrades
            : allGrades.where((item) => item.stage == _stage).toList();
        return _ManagementScaffold(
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
                width: 170,
                child: DropdownButtonFormField<String?>(
                  isExpanded: true,
                  initialValue: _stage,
                  decoration: InputDecoration(labelText: localizations.stage),
                  items: [
                    DropdownMenuItem(
                      value: null,
                      child: Text(localizations.allStages),
                    ),
                    for (final stage in kEgyptianStages)
                      DropdownMenuItem(
                        value: stage,
                        child: Text(stageLabel(localizations, stage)),
                      ),
                  ],
                  onChanged: (value) {
                    setState(() {
                      _stage = value;
                      if (_gradeLevelId != null &&
                          value != null &&
                          !allGrades.any(
                            (g) => g.id == _gradeLevelId && g.stage == value,
                          )) {
                        _gradeLevelId = null;
                      }
                    });
                    _refresh();
                  },
                ),
              ),
              SizedBox(
                width: 200,
                child: DropdownButtonFormField<String?>(
                  key: ValueKey('content-grade-filter-$_stage'),
                  isExpanded: true,
                  initialValue: filteredGrades.any((g) => g.id == _gradeLevelId)
                      ? _gradeLevelId
                      : null,
                  decoration: InputDecoration(
                    labelText: localizations.gradeLevel,
                  ),
                  items: [
                    DropdownMenuItem(
                      value: null,
                      child: Text(localizations.allGrades),
                    ),
                    for (final grade in filteredGrades)
                      DropdownMenuItem(
                        value: grade.id,
                        child: Text(gradeLevelLabel(grade, languageCode)),
                      ),
                  ],
                  onChanged: (value) {
                    _gradeLevelId = value;
                    _refresh();
                  },
                ),
              ),
              SizedBox(
                width: 165,
                child: DropdownButtonFormField<String?>(
                  isExpanded: true,
                  initialValue: _educationTrack,
                  decoration: InputDecoration(
                    labelText: localizations.educationTrack,
                  ),
                  items: [
                    DropdownMenuItem(
                      value: null,
                      child: Text(localizations.allTracks),
                    ),
                    for (final track in kEgyptianTracks)
                      DropdownMenuItem(
                        value: track,
                        child: Text(trackLabel(localizations, track)),
                      ),
                  ],
                  onChanged: (value) {
                    _educationTrack = value;
                    _refresh();
                  },
                ),
              ),
              SizedBox(
                width: 175,
                child: DropdownButtonFormField<String?>(
                  isExpanded: true,
                  initialValue: _stream,
                  decoration: InputDecoration(labelText: localizations.stream),
                  items: [
                    DropdownMenuItem(
                      value: null,
                      child: Text(localizations.allStreams),
                    ),
                    for (final stream in kEgyptianStreams)
                      DropdownMenuItem(
                        value: stream,
                        child: Text(streamLabel(localizations, stream)),
                      ),
                  ],
                  onChanged: (value) {
                    _stream = value;
                    _refresh();
                  },
                ),
              ),
              SizedBox(
                width: 155,
                child: DropdownButtonFormField<String?>(
                  isExpanded: true,
                  initialValue: _term,
                  decoration: InputDecoration(labelText: localizations.term),
                  items: [
                    DropdownMenuItem(
                      value: null,
                      child: Text(localizations.allTerms),
                    ),
                    for (final term in kEgyptianTerms)
                      DropdownMenuItem(
                        value: term,
                        child: Text(termLabel(localizations, term)),
                      ),
                  ],
                  onChanged: (value) {
                    _term = value;
                    _refresh();
                  },
                ),
              ),
              SizedBox(
                width: 155,
                child: TextField(
                  controller: _academicYear,
                  onSubmitted: (_) => _refresh(),
                  decoration: InputDecoration(
                    labelText: localizations.academicYear,
                    hintText: localizations.academicYearHint,
                    border: const OutlineInputBorder(),
                    suffixIcon: IconButton(
                      onPressed: _refresh,
                      icon: const Icon(Icons.arrow_forward),
                    ),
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
                          child: Text(
                            preferredNamedTitle(subject, languageCode),
                          ),
                        ),
                  ],
                  onChanged: (value) {
                    _subjectId = value;
                    _refresh();
                  },
                ),
              ),
              SizedBox(
                width: 190,
                child: DropdownButtonFormField<String?>(
                  isExpanded: true,
                  initialValue: _resourceType,
                  decoration: InputDecoration(
                    labelText: localizations.resourceType,
                  ),
                  items: [
                    DropdownMenuItem(
                      value: null,
                      child: Text(localizations.allResourceTypes),
                    ),
                    for (final type in kEgyptianResourceTypes)
                      DropdownMenuItem(
                        value: type,
                        child: Text(resourceTypeLabel(localizations, type)),
                      ),
                  ],
                  onChanged: (value) {
                    _resourceType = value;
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
              if (widget.mode == 'ai')
                SizedBox(
                  width: 175,
                  child: DropdownButtonFormField<bool?>(
                    key: const Key('adminAiIndexingStatusFilter'),
                    isExpanded: true,
                    initialValue: _ragIndexed,
                    decoration: InputDecoration(
                      labelText: localizations.aiIndexingStatus,
                    ),
                    items: [
                      DropdownMenuItem<bool?>(
                        value: null,
                        child: Text(localizations.allIndexingStatuses),
                      ),
                      DropdownMenuItem<bool?>(
                        value: true,
                        child: Text(localizations.aiStatusIndexed),
                      ),
                      DropdownMenuItem<bool?>(
                        value: false,
                        child: Text(localizations.aiStatusNotIndexed),
                      ),
                    ],
                    onChanged: (value) {
                      _ragIndexed = value;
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
                final itemTitle = preferredContentTitle(item, languageCode);
                final metadataSummary = formatResourceMetadataSummary(
                  localizations,
                  item,
                );
                final subtitleText = [
                  _kindLabel(localizations, item.kind),
                  _statusLabel(localizations, item.status),
                  if (metadataSummary.isNotEmpty) metadataSummary,
                ].join(' • ');
                return ExpansionTile(
                  key: Key('admin-content-${item.id}'),
                  leading: Icon(_kindIcon(item.kind)),
                  title: Text(itemTitle),
                  subtitle: widget.mode == 'ai'
                      ? Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(subtitleText),
                            const SizedBox(height: 6),
                            _RagIndexingStatusBadge(
                              item: item,
                              localizations: localizations,
                            ),
                          ],
                        )
                      : Text(subtitleText),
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
                                title: Text(
                                  document.label != null &&
                                          document.label!.trim().isNotEmpty
                                      ? '${document.label} (${document.originalFilename})'
                                      : document.originalFilename,
                                ),
                                subtitle: Text(
                                  [
                                    filePurposeLabel(
                                      localizations,
                                      document.purpose,
                                    ),
                                    document.locale.toUpperCase(),
                                    localizations.documentPages(
                                      document.pageCount,
                                    ),
                                    if (formatPageRange(
                                          localizations,
                                          document.startPage,
                                          document.endPage,
                                        )
                                        case final range?)
                                      range,
                                  ].join(' • '),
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
        );
      },
    );
  }
}

final class _RagIndexingStatusBadge extends StatelessWidget {
  const _RagIndexingStatusBadge({
    required this.item,
    required this.localizations,
  });

  final AdminEducationalContent item;
  final AppLocalizations localizations;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final status = item.ragIndexed ? 'indexed' : item.ragStatus;
    final (Color bg, Color fg, IconData icon, String label) = switch (status) {
      'indexed' => (
        Colors.green.withValues(alpha: 0.14),
        Colors.green.shade800,
        Icons.check_circle_outline,
        item.ragChunkCount > 0
            ? localizations.aiStatusIndexedChunks(item.ragChunkCount)
            : localizations.aiStatusIndexed,
      ),
      'processing' => (
        scheme.primaryContainer,
        scheme.onPrimaryContainer,
        Icons.sync,
        localizations.aiStatusProcessing,
      ),
      'queued' => (
        scheme.secondaryContainer,
        scheme.onSecondaryContainer,
        Icons.schedule,
        localizations.aiStatusQueued,
      ),
      'failed' => (
        scheme.errorContainer,
        scheme.onErrorContainer,
        Icons.error_outline,
        localizations.aiStatusFailed,
      ),
      _ => (
        scheme.surfaceContainerHighest,
        scheme.onSurfaceVariant,
        Icons.radio_button_unchecked,
        localizations.aiStatusNotIndexed,
      ),
    };
    return Container(
      key: Key('admin-rag-status-${item.id}'),
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: 10,
        vertical: 4,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: fg.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: fg),
          const SizedBox(width: 6),
          Text(
            label,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: fg,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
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
    this.gradeLevels = const [],
    this.existing,
  });

  final String resource;
  final List<AdminNamedItem> subjects;
  final List<AdminGradeLevelDto> gradeLevels;
  final AdminNamedItem? existing;

  @override
  State<NamedEditorDialog> createState() => _NamedEditorDialogState();
}

final class _EditableSubjectMapping {
  _EditableSubjectMapping({
    required this.gradeLevelId,
    this.educationTrack = 'general',
    this.stream = 'none',
    this.term = 'full_year',
    String? academicYear,
  }) : academicYearController = TextEditingController(text: academicYear ?? '');

  String? gradeLevelId;
  String educationTrack;
  String stream;
  String term;
  final TextEditingController academicYearController;

  void dispose() => academicYearController.dispose();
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
  String? _term;
  late final List<_EditableSubjectMapping> _mappings;

  @override
  void initState() {
    super.initState();
    final english = findNamedTranslation(widget.existing, 'en');
    final arabic = findNamedTranslation(widget.existing, 'ar');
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
    _term = widget.existing?.term;
    _mappings =
        widget.existing?.academicMappings
            .map(
              (item) => _EditableSubjectMapping(
                gradeLevelId: item.gradeLevelId,
                educationTrack: item.educationTrack,
                stream: item.stream,
                term: item.term,
                academicYear: item.academicYear,
              ),
            )
            .toList(growable: true) ??
        <_EditableSubjectMapping>[];
  }

  @override
  void dispose() {
    _englishName.dispose();
    _arabicName.dispose();
    _englishDescription.dispose();
    _arabicDescription.dispose();
    _sortOrder.dispose();
    for (final mapping in _mappings) {
      mapping.dispose();
    }
    super.dispose();
  }

  void _addMapping() {
    setState(() {
      _mappings.add(
        _EditableSubjectMapping(
          gradeLevelId: widget.gradeLevels.firstOrNull?.id,
        ),
      );
    });
  }

  void _removeMapping(int index) {
    setState(() {
      _mappings.removeAt(index).dispose();
    });
  }

  void _showValidation(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  void _submit() {
    final localizations = AppLocalizations.of(context);
    if (!_key.currentState!.validate()) return;
    final enName = _englishName.text.trim();
    final enDescription = _emptyToNull(_englishDescription.text);
    final arName = _arabicName.text.trim();
    final arDescription = _emptyToNull(_arabicDescription.text);
    if ((enName.isEmpty && enDescription != null) ||
        (arName.isEmpty && arDescription != null)) {
      _showValidation(localizations.completeLanguagePairRequired);
      return;
    }
    if (enName.isEmpty && arName.isEmpty) {
      _showValidation(localizations.atLeastOneLanguageRequired);
      return;
    }
    List<SubjectAcademicMappingInput>? academicMappings;
    if (widget.resource == 'subjects') {
      academicMappings = [
        for (var index = 0; index < _mappings.length; index++)
          if (_mappings[index].gradeLevelId != null)
            SubjectAcademicMappingInput(
              gradeLevelId: _mappings[index].gradeLevelId!,
              educationTrack: _mappings[index].educationTrack,
              stream: _mappings[index].stream,
              term: _mappings[index].term,
              academicYear: normalizeAcademicYear(
                _mappings[index].academicYearController.text,
              ),
              sortOrder: index,
            ),
      ];
    }
    Navigator.of(context).pop(
      _NamedForm(
        subjectId: _subjectId,
        translations: [
          if (enName.isNotEmpty)
            NamedTranslationInput(
              locale: 'en',
              name: enName,
              description: enDescription,
            ),
          if (arName.isNotEmpty)
            NamedTranslationInput(
              locale: 'ar',
              name: arName,
              description: arDescription,
            ),
        ],
        status: _status,
        sortOrder: int.parse(_sortOrder.text),
        academicMappings: academicMappings,
        term: widget.resource == 'chapters' ? _term : null,
        clearTerm:
            widget.resource == 'chapters' &&
            widget.existing?.term != null &&
            _term == null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context);
    final languageCode = Localizations.localeOf(context).languageCode;
    return AlertDialog(
      title: Text(_resourceLabel(localizations, widget.resource)),
      content: SizedBox(
        width: 660,
        child: Form(
          key: _key,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (widget.resource == 'chapters') ...[
                  DropdownButtonFormField<String>(
                    initialValue: _subjectId,
                    decoration: InputDecoration(
                      labelText: localizations.subject,
                    ),
                    items: widget.subjects
                        .map(
                          (item) => DropdownMenuItem(
                            value: item.id,
                            child: Text(
                              preferredNamedTitle(item, languageCode),
                            ),
                          ),
                        )
                        .toList(growable: false),
                    validator: (value) =>
                        value == null ? localizations.requiredField : null,
                    onChanged: (value) => setState(() => _subjectId = value),
                  ),
                  DropdownButtonFormField<String?>(
                    initialValue: _term,
                    decoration: InputDecoration(labelText: localizations.term),
                    items: [
                      DropdownMenuItem(
                        value: null,
                        child: Text(localizations.notSpecified),
                      ),
                      for (final term in kEgyptianTerms)
                        DropdownMenuItem(
                          value: term,
                          child: Text(termLabel(localizations, term)),
                        ),
                    ],
                    onChanged: (value) => setState(() => _term = value),
                  ),
                ],
                _optionalText(_englishName, localizations.englishName, maxLines: 1),
                _optionalText(_arabicName, localizations.arabicName, maxLines: 1),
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
                if (widget.resource == 'subjects') ...[
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          localizations.subjectMappings,
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                      ),
                      TextButton.icon(
                        onPressed: widget.gradeLevels.isEmpty
                            ? null
                            : _addMapping,
                        icon: const Icon(Icons.add),
                        label: Text(localizations.addSubjectMapping),
                      ),
                    ],
                  ),
                  if (_mappings.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Text(
                        localizations.noSubjectMappings,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    )
                  else
                    for (var index = 0; index < _mappings.length; index++)
                      Card(
                        margin: const EdgeInsets.only(top: 8),
                        child: Padding(
                          padding: const EdgeInsets.all(10),
                          child: Column(
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: DropdownButtonFormField<String>(
                                      isExpanded: true,
                                      initialValue:
                                          widget.gradeLevels.any(
                                            (g) =>
                                                g.id ==
                                                _mappings[index].gradeLevelId,
                                          )
                                          ? _mappings[index].gradeLevelId
                                          : null,
                                      decoration: InputDecoration(
                                        labelText: localizations.gradeLevel,
                                      ),
                                      items: [
                                        for (final grade in widget.gradeLevels)
                                          DropdownMenuItem(
                                            value: grade.id,
                                            child: Text(
                                              gradeLevelLabel(
                                                grade,
                                                languageCode,
                                              ),
                                            ),
                                          ),
                                      ],
                                      validator: (value) => value == null
                                          ? localizations.requiredField
                                          : null,
                                      onChanged: (value) => setState(
                                        () => _mappings[index].gradeLevelId =
                                            value,
                                      ),
                                    ),
                                  ),
                                  IconButton(
                                    tooltip:
                                        localizations.removeSubjectMapping,
                                    onPressed: () => _removeMapping(index),
                                    icon: const Icon(Icons.delete_outline),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  Expanded(
                                    child: DropdownButtonFormField<String>(
                                      isExpanded: true,
                                      initialValue:
                                          _mappings[index].educationTrack,
                                      decoration: InputDecoration(
                                        labelText: localizations.educationTrack,
                                      ),
                                      items: [
                                        for (final track in kEgyptianTracks)
                                          DropdownMenuItem(
                                            value: track,
                                            child: Text(
                                              trackLabel(localizations, track),
                                            ),
                                          ),
                                      ],
                                      onChanged: (value) => setState(
                                        () => _mappings[index].educationTrack =
                                            value!,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: DropdownButtonFormField<String>(
                                      isExpanded: true,
                                      initialValue: _mappings[index].stream,
                                      decoration: InputDecoration(
                                        labelText: localizations.stream,
                                      ),
                                      items: [
                                        for (final stream in kEgyptianStreams)
                                          DropdownMenuItem(
                                            value: stream,
                                            child: Text(
                                              streamLabel(
                                                localizations,
                                                stream,
                                              ),
                                            ),
                                          ),
                                      ],
                                      onChanged: (value) => setState(
                                        () => _mappings[index].stream = value!,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  Expanded(
                                    child: DropdownButtonFormField<String>(
                                      isExpanded: true,
                                      initialValue: _mappings[index].term,
                                      decoration: InputDecoration(
                                        labelText: localizations.term,
                                      ),
                                      items: [
                                        for (final term in kEgyptianTerms)
                                          DropdownMenuItem(
                                            value: term,
                                            child: Text(
                                              termLabel(localizations, term),
                                            ),
                                          ),
                                      ],
                                      onChanged: (value) => setState(
                                        () => _mappings[index].term = value!,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: TextFormField(
                                      controller:
                                          _mappings[index].academicYearController,
                                      decoration: InputDecoration(
                                        labelText: localizations.academicYear,
                                        hintText:
                                            localizations.academicYearHint,
                                      ),
                                      validator: (value) =>
                                          isValidAcademicYear(value)
                                          ? null
                                          : localizations.invalidAcademicYear,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                ],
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
  late final TextEditingController _academicYear;
  late final TextEditingController _authorOrSource;
  late final TextEditingController _sortOrder;
  late String _kind;
  late String _status;
  String? _subjectId;
  String? _chapterId;
  String? _categoryId;
  String? _resourceType;
  String? _term;

  @override
  void initState() {
    super.initState();
    final english = findContentTranslation(widget.existing, 'en');
    final arabic = findContentTranslation(widget.existing, 'ar');
    _englishTitle = TextEditingController(text: english?.title);
    _arabicTitle = TextEditingController(text: arabic?.title);
    _englishBody = TextEditingController(text: english?.body);
    _arabicBody = TextEditingController(text: arabic?.body);
    _academicYear = TextEditingController(
      text: widget.existing?.academicYear ?? '',
    );
    _authorOrSource = TextEditingController(
      text: widget.existing?.authorOrSource ?? '',
    );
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
    _resourceType = widget.existing?.resourceType;
    _term = widget.existing?.term;
  }

  @override
  void dispose() {
    _englishTitle.dispose();
    _arabicTitle.dispose();
    _englishBody.dispose();
    _arabicBody.dispose();
    _academicYear.dispose();
    _authorOrSource.dispose();
    _sortOrder.dispose();
    super.dispose();
  }

  void _submit() {
    final localizations = AppLocalizations.of(context);
    if (!_key.currentState!.validate()) return;
    final enTitle = _englishTitle.text.trim();
    final enBody = _emptyToNull(_englishBody.text);
    final arTitle = _arabicTitle.text.trim();
    final arBody = _emptyToNull(_arabicBody.text);
    if ((enTitle.isEmpty && enBody != null) ||
        (arTitle.isEmpty && arBody != null)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(localizations.completeLanguagePairRequired)),
      );
      return;
    }
    if (enTitle.isEmpty && arTitle.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(localizations.atLeastOneLanguageRequired)),
      );
      return;
    }
    Navigator.of(context).pop(
      _ContentForm(
        kind: _kind,
        subjectId: _subjectId!,
        chapterId: _chapterId,
        categoryId: _categoryId,
        resourceType: _resourceType,
        term: _term,
        academicYear: normalizeAcademicYear(_academicYear.text),
        authorOrSource: _emptyToNull(_authorOrSource.text),
        translations: [
          if (enTitle.isNotEmpty)
            ContentTranslationInput(
              locale: 'en',
              title: enTitle,
              body: enBody,
            ),
          if (arTitle.isNotEmpty)
            ContentTranslationInput(
              locale: 'ar',
              title: arTitle,
              body: arBody,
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
    final languageCode = Localizations.localeOf(context).languageCode;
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
                          child: Text(preferredNamedTitle(item, languageCode)),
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
                  key: ValueKey('content-chapter-$_subjectId'),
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
                        child: Text(preferredNamedTitle(item, languageCode)),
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
                        child: Text(preferredNamedTitle(item, languageCode)),
                      ),
                    ),
                  ],
                  onChanged: (value) => setState(() => _categoryId = value),
                ),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String?>(
                        isExpanded: true,
                        initialValue: _resourceType,
                        decoration: InputDecoration(
                          labelText: localizations.resourceType,
                        ),
                        items: [
                          DropdownMenuItem<String?>(
                            value: null,
                            child: Text(localizations.optional),
                          ),
                          for (final type in kEgyptianResourceTypes)
                            DropdownMenuItem<String?>(
                              value: type,
                              child: Text(
                                resourceTypeLabel(localizations, type),
                              ),
                            ),
                        ],
                        onChanged: (value) =>
                            setState(() => _resourceType = value),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: DropdownButtonFormField<String?>(
                        isExpanded: true,
                        initialValue: _term,
                        decoration: InputDecoration(
                          labelText: localizations.term,
                        ),
                        items: [
                          DropdownMenuItem<String?>(
                            value: null,
                            child: Text(localizations.optional),
                          ),
                          for (final term in kEgyptianTerms)
                            DropdownMenuItem<String?>(
                              value: term,
                              child: Text(termLabel(localizations, term)),
                            ),
                        ],
                        onChanged: (value) => setState(() => _term = value),
                      ),
                    ),
                  ],
                ),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _academicYear,
                        decoration: InputDecoration(
                          labelText: localizations.academicYear,
                          hintText: localizations.academicYearHint,
                        ),
                        validator: (value) => isValidAcademicYear(value)
                            ? null
                            : localizations.invalidAcademicYear,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _authorOrSource,
                        decoration: InputDecoration(
                          labelText: localizations.authorOrSource,
                          hintText: localizations.authorOrSourceHint,
                        ),
                      ),
                    ),
                  ],
                ),
                _optionalText(_englishTitle, localizations.englishTitle, maxLines: 1),
                _optionalText(_arabicTitle, localizations.arabicTitle, maxLines: 1),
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
  const _NamedData({
    required this.items,
    required this.subjects,
    this.gradeLevels = const [],
  });

  final List<AdminNamedItem> items;
  final List<AdminNamedItem> subjects;
  final List<AdminGradeLevelDto> gradeLevels;
}

final class _ContentData {
  const _ContentData({
    required this.items,
    required this.subjects,
    required this.categories,
    required this.chapters,
    this.gradeLevels = const [],
  });

  final List<AdminEducationalContent> items;
  final List<AdminNamedItem> subjects;
  final List<AdminNamedItem> categories;
  final List<AdminNamedItem> chapters;
  final List<AdminGradeLevelDto> gradeLevels;
}

final class _NamedForm {
  const _NamedForm({
    required this.subjectId,
    required this.translations,
    required this.status,
    required this.sortOrder,
    this.academicMappings,
    this.term,
    this.clearTerm = false,
  });

  final String? subjectId;
  final List<NamedTranslationInput> translations;
  final String status;
  final int sortOrder;
  final List<SubjectAcademicMappingInput>? academicMappings;
  final String? term;
  final bool clearTerm;
}

final class _ContentForm {
  const _ContentForm({
    required this.kind,
    required this.subjectId,
    required this.chapterId,
    required this.categoryId,
    this.resourceType,
    this.term,
    this.academicYear,
    this.authorOrSource,
    required this.translations,
    required this.status,
    required this.sortOrder,
  });

  final String kind;
  final String subjectId;
  final String? chapterId;
  final String? categoryId;
  final String? resourceType;
  final String? term;
  final String? academicYear;
  final String? authorOrSource;
  final List<ContentTranslationInput> translations;
  final String status;
  final int sortOrder;
}
