import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:student_mobile/core/network/api_providers.dart';
import 'package:student_mobile/features/catalog/domain/catalog_entities.dart';
import 'package:student_mobile/features/catalog/presentation/catalog_controller.dart';
import 'package:student_mobile/features/planner/data/api_planner_repository.dart';
import 'package:student_mobile/features/planner/domain/planner_entities.dart';
import 'package:student_mobile/features/planner/domain/planner_repository.dart';
import 'package:student_mobile/l10n/generated/app_localizations.dart';
import 'package:study_design_system/design_system.dart';

final plannerRepositoryProvider = Provider<PlannerRepository>((ref) {
  return ApiPlannerRepository(ref.watch(apiClientProvider));
});

enum _PlannerView { today, week, overdue, completed }

final class PlannerScreen extends ConsumerStatefulWidget {
  const PlannerScreen({super.key});

  @override
  ConsumerState<PlannerScreen> createState() => _PlannerScreenState();
}

final class _PlannerScreenState extends ConsumerState<PlannerScreen> {
  var _selectedDate = DateTime.now();
  var _view = _PlannerView.today;
  PlannerSummary? _summary;
  List<StudyTask> _tasks = [];
  var _total = 0;
  var _loading = true;
  var _moreLoading = false;
  var _error = false;
  var _loadRevision = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  (DateTime, DateTime, String) _range() {
    if (_view == _PlannerView.week) {
      final start =
          _selectedDate.subtract(Duration(days: _selectedDate.weekday - 1));
      return (start, start.add(const Duration(days: 6)), 'range');
    }
    return (
      _selectedDate,
      _selectedDate,
      switch (_view) {
        _PlannerView.overdue => 'overdue',
        _PlannerView.completed => 'completed',
        _ => 'range',
      },
    );
  }

  Future<void> _load() async {
    if (!mounted) return;
    final revision = ++_loadRevision;
    setState(() {
      _loading = true;
      _error = false;
    });
    try {
      final repository = ref.read(plannerRepositoryProvider);
      final today = DateTime.now();
      final (start, end, bucket) = _range();
      final summary = await repository.dashboard(today);
      final page = await repository.listTasks(
        today: today,
        fromDate: start,
        toDate: end,
        bucket: bucket,
        offset: 0,
      );
      if (!mounted || revision != _loadRevision) return;
      setState(() {
        _summary = summary;
        _tasks = page.items;
        _total = page.total;
      });
    } on Object {
      if (mounted && revision == _loadRevision) setState(() => _error = true);
    } finally {
      if (mounted && revision == _loadRevision) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _loadMore() async {
    if (_moreLoading) return;
    final revision = _loadRevision;
    setState(() => _moreLoading = true);
    try {
      final (start, end, bucket) = _range();
      final page = await ref.read(plannerRepositoryProvider).listTasks(
            today: DateTime.now(),
            fromDate: start,
            toDate: end,
            bucket: bucket,
            offset: _tasks.length,
          );
      if (mounted && revision == _loadRevision) {
        setState(() {
          _tasks = [..._tasks, ...page.items];
          _total = page.total;
        });
      }
    } on Object {
      if (revision == _loadRevision) _showError();
    } finally {
      if (mounted) setState(() => _moreLoading = false);
    }
  }

  void _showError([String? message]) {
    if (!mounted) return;
    final l10n = AppLocalizations.of(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message ?? l10n.plannerActionFailed)),
    );
  }

  Future<void> _edit([StudyTask? task]) async {
    final draft = await showDialog<TaskDraft>(
      context: context,
      builder: (_) => _TaskEditor(task: task, initialDate: _selectedDate),
    );
    if (draft == null || !mounted) return;
    try {
      final repository = ref.read(plannerRepositoryProvider);
      if (task == null) {
        await repository.create(draft);
      } else {
        await repository.update(task.id, draft);
      }
      await _load();
    } on Object {
      if (mounted) _showError(AppLocalizations.of(context).plannerSaveFailed);
    }
  }

  Future<void> _complete(StudyTask task) async {
    try {
      await ref
          .read(plannerRepositoryProvider)
          .setCompleted(task.id, !task.completed);
      await _load();
    } on Object {
      _showError();
    }
  }

  Future<void> _delete(StudyTask task) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.plannerDelete),
        content: Text(l10n.plannerDeleteConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.plannerCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(l10n.plannerDelete),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await ref.read(plannerRepositoryProvider).delete(task.id);
      await _load();
    } on Object {
      _showError();
    }
  }

  Future<void> _toggleSession(StudyTask task) async {
    final active = _summary?.activeSession;
    if (active == null) {
      final l10n = AppLocalizations.of(context);
      final planned = Duration(minutes: task.estimatedMinutes);
      final timerLabel = '${planned.inHours.toString().padLeft(2, '0')}:'
          '${(planned.inMinutes % 60).toString().padLeft(2, '0')}:00';
      final confirmed = await showModalBottomSheet<bool>(
        context: context,
        showDragHandle: true,
        builder: (sheetContext) => SafeArea(
          child: Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(24, 8, 24, 24),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text(l10n.plannerStartStudy,
                  style: Theme.of(sheetContext).textTheme.titleLarge),
              const SizedBox(height: 8),
              Text(task.title),
              const SizedBox(height: 12),
              Text(timerLabel,
                  key: const Key('plannerSessionDuration'),
                  style: Theme.of(sheetContext)
                      .textTheme
                      .displaySmall
                      ?.copyWith(
                          color: StudyColors.cyan,
                          fontWeight: FontWeight.w800)),
              const SizedBox(height: 16),
              SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    key: const Key('plannerBeginSession'),
                    onPressed: () => Navigator.of(sheetContext).pop(true),
                    icon: const Icon(Icons.play_arrow_rounded),
                    label: Text(l10n.plannerStartStudy),
                  )),
            ]),
          ),
        ),
      );
      if (confirmed != true || !mounted) return;
    }
    try {
      final repository = ref.read(plannerRepositoryProvider);
      if (active != null && active.taskId == task.id) {
        await repository.stopSession(active.id);
      } else {
        await repository.startSession(task.id);
      }
      await _load();
    } on Object {
      _showError();
    }
  }

  void _selectView(_PlannerView value) {
    setState(() => _view = value);
    _load();
  }

  void _moveDate(int direction) {
    setState(() => _selectedDate = _selectedDate.add(
          Duration(days: direction * (_view == _PlannerView.week ? 7 : 1)),
        ));
    _load();
  }

  void _selectDay(DateTime date) {
    setState(() => _selectedDate = date);
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final labels = [
      l10n.plannerToday,
      l10n.plannerWeek,
      l10n.plannerOverdue,
      l10n.plannerCompleted
    ];
    final (start, end, _) = _range();
    final dateLabel = _view == _PlannerView.week
        ? '${MaterialLocalizations.of(context).formatMediumDate(start)} – ${MaterialLocalizations.of(context).formatMediumDate(end)}'
        : MaterialLocalizations.of(context).formatMediumDate(_selectedDate);
    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _load,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsetsDirectional.fromSTEB(16, 16, 16, 100),
            children: [
              Container(
                padding: const EdgeInsetsDirectional.all(22),
                decoration: BoxDecoration(
                  color: dark ? colors.surfaceContainerLow : null,
                  border:
                      dark ? Border.all(color: colors.outlineVariant) : null,
                  gradient: dark
                      ? null
                      : LinearGradient(
                          colors: [colors.primary, colors.tertiary]),
                  borderRadius: BorderRadius.circular(28),
                ),
                child: Row(children: [
                  Icon(Icons.event_note_rounded,
                      size: 42,
                      color: dark ? StudyColors.cyan : colors.onPrimary),
                  const SizedBox(width: 16),
                  Expanded(
                      child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(l10n.plannerTitle,
                          style: Theme.of(context)
                              .textTheme
                              .headlineSmall
                              ?.copyWith(
                                  color: dark
                                      ? colors.onSurface
                                      : colors.onPrimary,
                                  fontWeight: FontWeight.bold)),
                      Text(l10n.plannerSubtitle,
                          style: TextStyle(
                              color: dark
                                  ? colors.onSurfaceVariant
                                  : colors.onPrimary)),
                    ],
                  )),
                ]),
              ),
              const SizedBox(height: 16),
              if (_summary case final summary?) ...[
                Wrap(spacing: 8, runSpacing: 8, children: [
                  _Metric(
                      label: l10n.plannerToday,
                      value: '${summary.todayCount}',
                      icon: Icons.today_outlined),
                  _Metric(
                      label: l10n.plannerOverdue,
                      value: '${summary.overdueCount}',
                      icon: Icons.warning_amber_rounded),
                  _Metric(
                      label: l10n.plannerCompleted,
                      value: '${summary.completedCount}',
                      icon: Icons.check_circle_outline),
                  _Metric(
                      label: l10n.plannerStudyTime,
                      value:
                          l10n.plannerMinutes(summary.weeklyStudySeconds ~/ 60),
                      icon: Icons.timer_outlined),
                ]),
                const SizedBox(height: 12),
                Card(
                  child: Padding(
                    padding: const EdgeInsetsDirectional.all(16),
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(l10n.plannerWeeklyProgress,
                              style: Theme.of(context).textTheme.titleMedium),
                          const SizedBox(height: 8),
                          StudyGradientBar(
                              value: summary.weeklyProgressPercent / 100),
                          const SizedBox(height: 8),
                          Text(
                              '${summary.weeklyProgressPercent}% · ${l10n.plannerTaskCount(summary.weeklyCompletedCount, summary.weeklyTotalCount)}'),
                        ]),
                  ),
                ),
                if (summary.activeSession != null)
                  Card(
                    color: colors.tertiaryContainer,
                    child: ListTile(
                      leading: const Icon(Icons.timer),
                      title: Text(l10n.plannerActiveSession),
                      trailing: TextButton(
                        key: const Key('plannerStopActive'),
                        onPressed: () async {
                          try {
                            await ref
                                .read(plannerRepositoryProvider)
                                .stopSession(summary.activeSession!.id);
                            await _load();
                          } on Object {
                            _showError();
                          }
                        },
                        child: Text(l10n.plannerStopStudy),
                      ),
                    ),
                  ),
              ],
              const SizedBox(height: 16),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(children: [
                  for (var index = 0;
                      index < _PlannerView.values.length;
                      index++)
                    Padding(
                      padding: const EdgeInsetsDirectional.only(end: 8),
                      child: ChoiceChip(
                        label: Text(labels[index]),
                        selected: _view.index == index,
                        onSelected: (_) =>
                            _selectView(_PlannerView.values[index]),
                      ),
                    ),
                ]),
              ),
              if (_view == _PlannerView.today || _view == _PlannerView.week)
                Row(children: [
                  IconButton(
                      tooltip: l10n.plannerPrevious,
                      onPressed: () => _moveDate(-1),
                      icon: const Icon(Icons.chevron_left)),
                  Expanded(child: Text(dateLabel, textAlign: TextAlign.center)),
                  IconButton(
                      tooltip: l10n.plannerNext,
                      onPressed: () => _moveDate(1),
                      icon: const Icon(Icons.chevron_right)),
                ]),
              if (_view == _PlannerView.today)
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(children: [
                    for (var offset = -3; offset <= 3; offset++)
                      Padding(
                        padding: const EdgeInsetsDirectional.only(end: 6),
                        child: Builder(builder: (context) {
                          final day = _selectedDate.add(Duration(days: offset));
                          return Tooltip(
                            message: MaterialLocalizations.of(context)
                                .formatMediumDate(day),
                            child: ChoiceChip(
                              key: Key(
                                  'plannerDay-${day.year}-${day.month}-${day.day}'),
                              selected: offset == 0,
                              onSelected: (_) => _selectDay(day),
                              label: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(MaterialLocalizations.of(context)
                                        .narrowWeekdays[day.weekday % 7]),
                                    Text('${day.day}'),
                                  ]),
                            ),
                          );
                        }),
                      ),
                  ]),
                ),
              const SizedBox(height: 8),
              if (_loading)
                const Center(
                    child: Padding(
                        padding: EdgeInsets.all(24),
                        child: CircularProgressIndicator()))
              else if (_error)
                Center(
                    child: Column(children: [
                  Text(l10n.plannerLoadFailed),
                  TextButton(onPressed: _load, child: Text(l10n.retry)),
                ]))
              else if (_tasks.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(32),
                  child: Column(children: [
                    Icon(Icons.event_available_outlined,
                        size: 48, color: colors.primary),
                    const SizedBox(height: 12),
                    Text(l10n.plannerNoTasks, textAlign: TextAlign.center),
                  ]),
                )
              else ...[
                for (final task in _tasks)
                  _TaskCard(
                    task: task,
                    active: _summary?.activeSession?.taskId == task.id,
                    anotherActive: _summary?.activeSession != null &&
                        _summary?.activeSession?.taskId != task.id,
                    onComplete: () => _complete(task),
                    onEdit: () => _edit(task),
                    onDelete: () => _delete(task),
                    onStudy: () => _toggleSession(task),
                  ),
                if (_tasks.length < _total)
                  Center(
                      child: TextButton(
                    onPressed: _moreLoading ? null : _loadMore,
                    child: Text(l10n.plannerLoadMore),
                  )),
              ],
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('plannerAddTask'),
        onPressed: () => _edit(),
        icon: const Icon(Icons.add),
        label: Text(l10n.plannerAddTask),
      ),
    );
  }
}

final class _Metric extends StatelessWidget {
  const _Metric({required this.label, required this.value, required this.icon});
  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: 160,
        child: Card(
          child: Padding(
            padding: const EdgeInsetsDirectional.all(12),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Icon(icon, color: Theme.of(context).colorScheme.primary),
              const SizedBox(height: 8),
              Text(value, style: Theme.of(context).textTheme.titleLarge),
              Text(label, maxLines: 2),
            ]),
          ),
        ),
      );
}

final class _TaskCard extends ConsumerWidget {
  const _TaskCard({
    required this.task,
    required this.active,
    required this.anotherActive,
    required this.onComplete,
    required this.onEdit,
    required this.onDelete,
    required this.onStudy,
  });
  final StudyTask task;
  final bool active;
  final bool anotherActive;
  final VoidCallback onComplete;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onStudy;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final subjects =
        ref.watch(subjectsProvider).value ?? const <CatalogNamedItem>[];
    final subjectName = [
      for (final subject in subjects)
        if (subject.id == task.subjectId) subject.name
    ].firstOrNull;
    final chapters = task.subjectId == null
        ? const <CatalogNamedItem>[]
        : ref.watch(chaptersProvider(task.subjectId!)).value ??
            const <CatalogNamedItem>[];
    final chapterName = [
      for (final chapter in chapters)
        if (chapter.id == task.chapterId) chapter.name
    ].firstOrNull;
    final priorityLabel = switch (task.priority) {
      'high' => l10n.plannerHigh,
      'low' => l10n.plannerLow,
      _ => l10n.plannerNormal,
    };
    final priorityColor = switch (task.priority) {
      'high' => Theme.of(context).colorScheme.error,
      'low' => StudyColors.turquoise,
      _ => StudyColors.warning,
    };
    return Card(
      margin: const EdgeInsetsDirectional.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsetsDirectional.all(12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Checkbox(
                key: Key('plannerComplete${task.id}'),
                value: task.completed,
                onChanged: (_) => onComplete()),
            Expanded(
                child: Text(task.title,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          decoration: task.completed
                              ? TextDecoration.lineThrough
                              : null,
                        ))),
            IconButton(
                key: Key('plannerEdit${task.id}'),
                tooltip: l10n.plannerEditTask,
                onPressed: onEdit,
                icon: const Icon(Icons.edit_outlined)),
            IconButton(
                key: Key('plannerDelete${task.id}'),
                tooltip: l10n.plannerDelete,
                onPressed: onDelete,
                icon: const Icon(Icons.delete_outline)),
          ]),
          if (task.notes != null && task.notes!.isNotEmpty) Text(task.notes!),
          const SizedBox(height: 8),
          Wrap(spacing: 8, runSpacing: 6, children: [
            Chip(
                label: Text(MaterialLocalizations.of(context)
                    .formatMediumDate(DateTime.parse(task.dueDate)))),
            Chip(
              label:
                  Text(priorityLabel, style: TextStyle(color: priorityColor)),
              backgroundColor: priorityColor.withValues(alpha: .14),
              side: BorderSide(color: priorityColor.withValues(alpha: .55)),
            ),
            Chip(label: Text(l10n.plannerMinutes(task.estimatedMinutes))),
            if (subjectName != null) Chip(label: Text(subjectName)),
            if (chapterName != null) Chip(label: Text(chapterName)),
          ]),
          if (!task.completed)
            TextButton.icon(
              key: Key('plannerStudy${task.id}'),
              onPressed: anotherActive ? null : onStudy,
              icon: Icon(active
                  ? Icons.stop_circle_outlined
                  : Icons.play_circle_outline),
              label:
                  Text(active ? l10n.plannerStopStudy : l10n.plannerStartStudy),
            ),
        ]),
      ),
    );
  }
}

final class _TaskEditor extends ConsumerStatefulWidget {
  const _TaskEditor({required this.task, required this.initialDate});
  final StudyTask? task;
  final DateTime initialDate;

  @override
  ConsumerState<_TaskEditor> createState() => _TaskEditorState();
}

final class _TaskEditorState extends ConsumerState<_TaskEditor> {
  final _key = GlobalKey<FormState>();
  late final _title = TextEditingController(text: widget.task?.title);
  late final _notes = TextEditingController(text: widget.task?.notes);
  late final _minutes =
      TextEditingController(text: '${widget.task?.estimatedMinutes ?? 45}');
  late DateTime _due = widget.task == null
      ? widget.initialDate
      : DateTime.parse(widget.task!.dueDate);
  late String _priority = widget.task?.priority ?? 'normal';
  late String? _subjectId = widget.task?.subjectId;
  late String? _chapterId = widget.task?.chapterId;

  @override
  void dispose() {
    _title.dispose();
    _notes.dispose();
    _minutes.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final selected = await showDatePicker(
      context: context,
      initialDate: _due,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (selected != null) setState(() => _due = selected);
  }

  void _save() {
    if (!_key.currentState!.validate()) return;
    final draft = TaskDraft(
      title: _title.text.trim(),
      notes: _notes.text.trim().isEmpty ? null : _notes.text.trim(),
      subjectId: _subjectId,
      chapterId: _chapterId,
      priority: _priority,
      estimatedMinutes: int.parse(_normalizeDigits(_minutes.text)),
      dueDate:
          '${_due.year.toString().padLeft(4, '0')}-${_due.month.toString().padLeft(2, '0')}-${_due.day.toString().padLeft(2, '0')}',
    );
    Navigator.of(context).pop(draft);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final subjectsState = ref.watch(subjectsProvider);
    final subjects = subjectsState.value ?? const <CatalogNamedItem>[];
    final chaptersState =
        _subjectId == null ? null : ref.watch(chaptersProvider(_subjectId!));
    final chapters = chaptersState?.value ?? const <CatalogNamedItem>[];
    return AlertDialog(
      title: Text(
          widget.task == null ? l10n.plannerAddTask : l10n.plannerEditTask),
      content: SizedBox(
        width: 480,
        child: SingleChildScrollView(
          child: Form(
              key: _key,
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                TextFormField(
                  key: const Key('plannerTaskTitle'),
                  controller: _title,
                  decoration: InputDecoration(labelText: l10n.plannerTaskTitle),
                  maxLength: 160,
                  validator: (value) => value == null || value.trim().isEmpty
                      ? l10n.requiredField
                      : null,
                ),
                TextFormField(
                  controller: _notes,
                  decoration: InputDecoration(labelText: l10n.plannerTaskNotes),
                  maxLength: 2000,
                  maxLines: 2,
                ),
                if (subjectsState.hasError) Text(l10n.plannerSubjectLoadFailed),
                KeyedSubtree(
                  key: ValueKey(
                      'subjects-${subjects.length}-${_subjectId ?? ''}'),
                  child: DropdownButtonFormField<String>(
                    key: const Key('plannerSubject'),
                    initialValue: subjects.any((item) => item.id == _subjectId)
                        ? _subjectId
                        : '',
                    decoration: InputDecoration(labelText: l10n.plannerSubject),
                    items: [
                      DropdownMenuItem(
                          value: '', child: Text(l10n.plannerNoSubject)),
                      for (final item in subjects)
                        DropdownMenuItem(
                            value: item.id, child: Text(item.name)),
                    ],
                    onChanged: subjectsState.isLoading
                        ? null
                        : (value) => setState(() {
                              _subjectId = value == '' ? null : value;
                              _chapterId = null;
                            }),
                  ),
                ),
                if (_subjectId != null) ...[
                  if (chaptersState?.hasError ?? false)
                    Text(l10n.plannerChapterLoadFailed),
                  KeyedSubtree(
                    key: ValueKey(
                        'chapters-$_subjectId-${chapters.length}-${_chapterId ?? ''}'),
                    child: DropdownButtonFormField<String>(
                      key: const Key('plannerChapter'),
                      initialValue:
                          chapters.any((item) => item.id == _chapterId)
                              ? _chapterId
                              : '',
                      decoration:
                          InputDecoration(labelText: l10n.plannerChapter),
                      items: [
                        DropdownMenuItem(
                            value: '', child: Text(l10n.plannerNoChapter)),
                        for (final item in chapters)
                          DropdownMenuItem(
                              value: item.id, child: Text(item.name)),
                      ],
                      onChanged: chaptersState?.isLoading ?? false
                          ? null
                          : (value) => setState(
                              () => _chapterId = value == '' ? null : value),
                    ),
                  ),
                ],
                DropdownButtonFormField<String>(
                  key: const Key('plannerPriority'),
                  initialValue: _priority,
                  decoration: InputDecoration(labelText: l10n.plannerPriority),
                  items: [
                    DropdownMenuItem(
                        value: 'low', child: Text(l10n.plannerLow)),
                    DropdownMenuItem(
                        value: 'normal', child: Text(l10n.plannerNormal)),
                    DropdownMenuItem(
                        value: 'high', child: Text(l10n.plannerHigh)),
                  ],
                  onChanged: (value) {
                    if (value != null) setState(() => _priority = value);
                  },
                ),
                TextFormField(
                  key: const Key('plannerMinutes'),
                  controller: _minutes,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(labelText: l10n.plannerEstimate),
                  validator: (value) {
                    final parsed = int.tryParse(_normalizeDigits(value ?? ''));
                    return parsed == null || parsed < 5 || parsed > 480
                        ? l10n.plannerEstimate
                        : null;
                  },
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(l10n.plannerDueDate),
                  subtitle: Text(
                      MaterialLocalizations.of(context).formatMediumDate(_due)),
                  trailing: const Icon(Icons.calendar_today_outlined),
                  onTap: _pickDate,
                ),
              ])),
        ),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(l10n.plannerCancel)),
        FilledButton(
            key: const Key('plannerSaveTask'),
            onPressed: _save,
            child: Text(l10n.plannerSave)),
      ],
    );
  }
}

String _normalizeDigits(String value) => value.replaceAllMapped(
      RegExp(r'[٠-٩۰-۹]'),
      (match) {
        final code = match.group(0)!.codeUnitAt(0);
        final digit = code >= 0x06F0 ? code - 0x06F0 : code - 0x0660;
        return '$digit';
      },
    );
