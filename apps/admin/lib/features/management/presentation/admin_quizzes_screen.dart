import 'dart:convert';

import 'package:api_client/api_client.dart';
import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:student_admin/features/content/presentation/admin_content_controller.dart';
import 'package:student_admin/features/management/presentation/admin_operations_controller.dart';
import 'package:student_admin/l10n/generated/app_localizations.dart';

final class AdminQuizzesScreen extends ConsumerStatefulWidget {
  const AdminQuizzesScreen({super.key});

  @override
  ConsumerState<AdminQuizzesScreen> createState() => _AdminQuizzesScreenState();
}

final class _AdminQuizzesScreenState extends ConsumerState<AdminQuizzesScreen> {
  final _search = TextEditingController();
  late Future<_QuizData> _future;
  final _items = <AdminQuizDto>[];
  String? _cursor;
  String? _subjectId;
  String? _chapterId;
  String? _status;
  bool _loadingMore = false;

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

  Future<_QuizData> _load() async {
    final catalog = ref.read(adminContentRepositoryProvider);
    final results = await Future.wait<Object>([
      ref
          .read(adminOperationsRepositoryProvider)
          .quizzes(
            query: _search.text,
            subjectId: _subjectId,
            chapterId: _chapterId,
            status: _status,
          ),
      catalog.subjects(),
      catalog.chapters(),
      ref
          .read(adminOperationsRepositoryProvider)
          .questions(subjectId: _subjectId, limit: 100),
    ]);
    final page = results[0] as AdminQuizPageDto;
    _items
      ..clear()
      ..addAll(page.items);
    _cursor = page.nextCursor;
    return _QuizData(
      subjects: (results[1] as AdminNamedItemPage).items,
      chapters: (results[2] as AdminNamedItemPage).items,
      questions: (results[3] as AdminQuestionPageDto).items,
    );
  }

  void _refresh() => setState(() => _future = _load());

  Future<void> _loadMore() async {
    if (_cursor == null || _loadingMore) return;
    setState(() => _loadingMore = true);
    try {
      final page = await ref
          .read(adminOperationsRepositoryProvider)
          .quizzes(
            query: _search.text,
            subjectId: _subjectId,
            chapterId: _chapterId,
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
      if (mounted) _failure();
    } finally {
      if (mounted) setState(() => _loadingMore = false);
    }
  }

  Future<void> _edit(AdminQuizDto? existing, _QuizData data) async {
    final input = await showDialog<QuizMutationInputDto>(
      context: context,
      builder: (_) => _QuizEditor(existing: existing, data: data),
    );
    if (input == null || !mounted) return;
    if (existing?.status == 'published' &&
        input.status != 'published' &&
        !await _confirm(
          context,
          AppLocalizations.of(context).confirmUnpublishQuiz,
        )) {
      return;
    }
    try {
      final repository = ref.read(adminOperationsRepositoryProvider);
      if (existing == null) {
        await repository.createQuiz(input);
      } else {
        await repository.updateQuiz(existing.id, input);
      }
      _refresh();
    } on Object {
      if (mounted) _failure();
    }
  }

  Future<void> _publish(AdminQuizDto item) async {
    final l = AppLocalizations.of(context);
    final published = item.status != 'published';
    if (!await _confirm(
      context,
      published ? l.confirmPublishQuiz : l.confirmUnpublishQuiz,
    )) {
      return;
    }
    try {
      await ref
          .read(adminOperationsRepositoryProvider)
          .publishQuiz(item.id, published: published);
      _refresh();
    } on Object {
      if (mounted) _failure();
    }
  }

  Future<void> _delete(AdminQuizDto item) async {
    if (!await _confirm(
      context,
      AppLocalizations.of(context).confirmDeleteQuiz,
    )) {
      return;
    }
    try {
      await ref.read(adminOperationsRepositoryProvider).deleteQuiz(item.id);
      _refresh();
    } on Object {
      if (mounted) _failure();
    }
  }

  Future<void> _importQuestions() async {
    final l = AppLocalizations.of(context);
    try {
      final file = await openFile(
        acceptedTypeGroups: const [
          XTypeGroup(
            label: 'CSV / JSON',
            extensions: ['csv', 'json'],
            mimeTypes: ['text/csv', 'application/json'],
          ),
        ],
      );
      if (file == null || !mounted) return;
      final extension = file.name.split('.').last.toLowerCase();
      if (extension != 'csv' && extension != 'json') {
        _message(l.importQuestionsInvalid);
        return;
      }
      final content = utf8.decode(
        await file.readAsBytes(),
        allowMalformed: false,
      );
      if (!mounted) return;
      var locale = Localizations.localeOf(context).languageCode == 'ar'
          ? 'ar'
          : 'en';
      final confirmedLocale = await showDialog<String>(
        context: context,
        builder: (dialogContext) => StatefulBuilder(
          builder: (context, setDialogState) => AlertDialog(
            title: Text(l.importQuestions),
            content: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    file.name,
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  const SizedBox(height: 8),
                  Text(l.importQuestionsHint),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    initialValue: locale,
                    decoration: InputDecoration(labelText: l.fileLocale),
                    items: [
                      DropdownMenuItem(
                        value: 'ar',
                        child: Text(l.arabicLanguage),
                      ),
                      DropdownMenuItem(
                        value: 'en',
                        child: Text(l.englishLanguage),
                      ),
                    ],
                    onChanged: (value) =>
                        setDialogState(() => locale = value ?? locale),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: Text(l.cancel),
              ),
              FilledButton.icon(
                onPressed: () => Navigator.pop(dialogContext, locale),
                icon: const Icon(Icons.upload_file_outlined),
                label: Text(l.importQuestions),
              ),
            ],
          ),
        ),
      );
      if (confirmedLocale == null || !mounted) return;
      final result = await ref
          .read(adminOperationsRepositoryProvider)
          .importQuestions(
            format: extension,
            locale: confirmedLocale,
            content: content,
          );
      if (!mounted) return;
      _message(l.importQuestionsComplete(result.createdCount));
      _refresh();
    } on FormatException {
      if (mounted) _message(l.importQuestionsInvalid);
    } on Object {
      if (mounted) _failure();
    }
  }

  void _failure() => ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(AppLocalizations.of(context).operationFailed)),
  );

  void _message(String message) => ScaffoldMessenger.of(
    context,
  ).showSnackBar(SnackBar(content: Text(message)));

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    final languageCode = Localizations.localeOf(context).languageCode;
    return FutureBuilder<_QuizData>(
      future: _future,
      builder: (context, snapshot) {
        final data = snapshot.data;
        final chapters =
            data?.chapters
                .where(
                  (chapter) =>
                      _subjectId == null || chapter.subjectId == _subjectId,
                )
                .toList(growable: false) ??
            const <AdminNamedItem>[];
        return ColoredBox(
          color: colorScheme.surfaceContainerLowest,
          child: Column(
            key: const Key('assessmentManagementPanel'),
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsetsDirectional.fromSTEB(20, 20, 20, 14),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: AlignmentDirectional.topStart,
                    end: AlignmentDirectional.bottomEnd,
                    colors: [
                      colorScheme.primaryContainer.withValues(alpha: .78),
                      colorScheme.surfaceContainerLowest,
                    ],
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      l.assessmentManagementTitle,
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(fontWeight: FontWeight.w900),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      l.assessmentManagementSubtitle,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            key: const Key('adminQuizSearch'),
                            controller: _search,
                            onSubmitted: (_) => _refresh(),
                            decoration: InputDecoration(
                              hintText: l.searchQuizzes,
                              filled: true,
                              fillColor: colorScheme.surface,
                              prefixIcon: const Icon(Icons.search_rounded),
                              suffixIcon: IconButton(
                                tooltip: l.search,
                                onPressed: _refresh,
                                icon: const Icon(Icons.arrow_forward_rounded),
                              ),
                              border: const OutlineInputBorder(),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        PopupMenuButton<String>(
                          key: const Key('assessmentStatusFilter'),
                          tooltip: l.filterAssessments,
                          icon: const Icon(Icons.filter_alt_outlined),
                          onSelected: (value) {
                            _status = value == 'all' ? null : value;
                            _refresh();
                          },
                          itemBuilder: (_) => [
                            PopupMenuItem(
                              value: 'all',
                              child: Text(l.allStatuses),
                            ),
                            PopupMenuItem(value: 'draft', child: Text(l.draft)),
                            PopupMenuItem(
                              value: 'published',
                              child: Text(l.published),
                            ),
                            PopupMenuItem(
                              value: 'archived',
                              child: Text(l.archived),
                            ),
                          ],
                        ),
                      ],
                    ),
                    if (data != null) ...[
                      const SizedBox(height: 12),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            ChoiceChip(
                              label: Text(l.allSubjects),
                              selected: _subjectId == null,
                              onSelected: (_) {
                                _subjectId = null;
                                _chapterId = null;
                                _refresh();
                              },
                            ),
                            for (final subject in data.subjects) ...[
                              const SizedBox(width: 8),
                              ChoiceChip(
                                label: Text(_name(subject, languageCode)),
                                selected: _subjectId == subject.id,
                                onSelected: (_) {
                                  _subjectId = subject.id;
                                  _chapterId = null;
                                  _refresh();
                                },
                              ),
                            ],
                          ],
                        ),
                      ),
                      if (_subjectId != null && chapters.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              ChoiceChip(
                                label: Text(l.allChapters),
                                selected: _chapterId == null,
                                onSelected: (_) {
                                  _chapterId = null;
                                  _refresh();
                                },
                              ),
                              for (final chapter in chapters) ...[
                                const SizedBox(width: 8),
                                ChoiceChip(
                                  label: Text(_name(chapter, languageCode)),
                                  selected: _chapterId == chapter.id,
                                  onSelected: (_) {
                                    _chapterId = chapter.id;
                                    _refresh();
                                  },
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ],
                    const SizedBox(height: 14),
                    Wrap(
                      alignment: WrapAlignment.end,
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        OutlinedButton.icon(
                          key: const Key('importQuestionsButton'),
                          onPressed: _importQuestions,
                          icon: const Icon(Icons.upload_file_outlined),
                          label: Text(
                            '${l.importQuestions} (${l.importQuestionsFormats})',
                          ),
                        ),
                        FilledButton.icon(
                          key: const Key('addQuizButton'),
                          onPressed: data == null
                              ? null
                              : () => _edit(null, data),
                          icon: const Icon(Icons.add_rounded),
                          label: Text(l.newQuiz),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Expanded(
                child: snapshot.connectionState != ConnectionState.done
                    ? Center(
                        child: CircularProgressIndicator(
                          semanticsLabel: l.loading,
                        ),
                      )
                    : snapshot.hasError
                    ? Center(
                        child: OutlinedButton(
                          onPressed: _refresh,
                          child: Text(l.retry),
                        ),
                      )
                    : _items.isEmpty
                    ? Center(child: Text(l.empty))
                    : ListView.builder(
                        padding: const EdgeInsetsDirectional.fromSTEB(
                          20,
                          14,
                          20,
                          24,
                        ),
                        itemCount: _items.length + (_cursor == null ? 0 : 1),
                        itemBuilder: (context, index) {
                          if (index == _items.length) {
                            return Center(
                              child: OutlinedButton(
                                onPressed: _loadingMore ? null : _loadMore,
                                child: Text(l.loadMore),
                              ),
                            );
                          }
                          return _QuizManagementCard(
                            quiz: _items[index],
                            data: data!,
                            languageCode: languageCode,
                            onEdit: () => _edit(_items[index], data),
                            onPublish: () => _publish(_items[index]),
                            onDelete: () => _delete(_items[index]),
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}

final class _QuizData {
  const _QuizData({
    required this.subjects,
    required this.chapters,
    required this.questions,
  });
  final List<AdminNamedItem> subjects;
  final List<AdminNamedItem> chapters;
  final List<AdminQuestionDto> questions;

  AdminQuestionDto? question(String id) {
    for (final question in questions) {
      if (question.id == id) return question;
    }
    return null;
  }
}

final class _QuizManagementCard extends StatelessWidget {
  const _QuizManagementCard({
    required this.quiz,
    required this.data,
    required this.languageCode,
    required this.onEdit,
    required this.onPublish,
    required this.onDelete,
  });

  final AdminQuizDto quiz;
  final _QuizData data;
  final String languageCode;
  final VoidCallback onEdit;
  final VoidCallback onPublish;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final published = quiz.status == 'published';
    final preview = quiz.questions.take(3).toList(growable: false);
    return Card(
      key: Key('admin-quiz-${quiz.id}'),
      margin: const EdgeInsetsDirectional.only(bottom: 14),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsetsDirectional.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: scheme.primaryContainer,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(Icons.fact_check_outlined, color: scheme.primary),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _title(quiz, languageCode),
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w900),
                      ),
                      Text(
                        '${quiz.numberOfQuestions} ${l.questions} • '
                        '${quiz.timeLimitMinutes} ${l.minutes}',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: l.edit,
                  onPressed: onEdit,
                  icon: const Icon(Icons.settings_outlined),
                ),
              ],
            ),
            const Divider(height: 24),
            Wrap(
              spacing: 18,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _statusLabel(l, quiz.status),
                      style: TextStyle(
                        color: published ? Colors.green.shade700 : null,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Switch.adaptive(
                      key: Key('quiz-publish-${quiz.id}'),
                      value: published,
                      onChanged: quiz.status == 'archived'
                          ? null
                          : (_) => onPublish(),
                    ),
                  ],
                ),
                _Metric(
                  icon: Icons.schedule_outlined,
                  label: '${quiz.timeLimitMinutes} ${l.minutes}',
                ),
                _Metric(
                  icon: Icons.workspace_premium_outlined,
                  label: '${quiz.passingScorePercentage}%',
                ),
              ],
            ),
            if (preview.isNotEmpty) ...[
              const Divider(height: 24),
              Text(
                l.quizQuestionPreview,
                style: Theme.of(
                  context,
                ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 8),
              for (var index = 0; index < preview.length; index++)
                Padding(
                  padding: const EdgeInsetsDirectional.only(bottom: 8),
                  child: Container(
                    padding: const EdgeInsetsDirectional.all(12),
                    decoration: BoxDecoration(
                      color: scheme.surfaceContainerLow,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: scheme.outlineVariant),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsetsDirectional.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: scheme.secondaryContainer,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text('${preview[index].marks} ${l.marks}'),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            _questionPreview(
                              data.question(preview[index].questionId),
                              languageCode,
                              l.questionPreviewUnavailable,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: IconButton(
                tooltip: l.delete,
                color: scheme.error,
                onPressed: onDelete,
                icon: const Icon(Icons.delete_outline),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

final class _Metric extends StatelessWidget {
  const _Metric({required this.icon, required this.label});
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [Icon(icon, size: 18), const SizedBox(width: 5), Text(label)],
  );
}

final class _QuizEditor extends ConsumerStatefulWidget {
  const _QuizEditor({required this.existing, required this.data});
  final AdminQuizDto? existing;
  final _QuizData data;

  @override
  ConsumerState<_QuizEditor> createState() => _QuizEditorState();
}

final class _QuizEditorState extends ConsumerState<_QuizEditor> {
  final _form = GlobalKey<FormState>();
  late String? _subjectId = widget.existing?.subjectId;
  late String? _chapterId = widget.existing?.chapterId;
  late String _status = widget.existing?.status ?? 'draft';
  late bool _randomizeQuestions = widget.existing?.randomizeQuestions ?? false;
  late bool _randomizeOptions = widget.existing?.randomizeOptions ?? false;
  late DateTime? _startsAt = widget.existing?.startsAt?.toLocal();
  late final _titleEn = TextEditingController(
    text: _translation(widget.existing, 'en').title,
  );
  late final _titleAr = TextEditingController(
    text: _translation(widget.existing, 'ar').title,
  );
  late final _descriptionEn = TextEditingController(
    text: _translation(widget.existing, 'en').description,
  );
  late final _descriptionAr = TextEditingController(
    text: _translation(widget.existing, 'ar').description,
  );
  late final _minutes = TextEditingController(
    text: '${widget.existing?.timeLimitMinutes ?? 20}',
  );
  late final _count = TextEditingController(
    text: '${widget.existing?.numberOfQuestions ?? 1}',
  );
  late final _passing = TextEditingController(
    text: '${widget.existing?.passingScorePercentage ?? 60}',
  );
  final _questionQuery = TextEditingController();
  final _selectedQuestionIds = <String>{};
  final _questions = <AdminQuestionDto>[];
  String? _questionCursor;
  bool _loadingQuestions = false;

  @override
  void initState() {
    super.initState();
    _selectedQuestionIds.addAll(
      widget.existing?.questions.map((item) => item.questionId) ?? const [],
    );
    if (_subjectId != null) _loadQuestions();
  }

  @override
  void dispose() {
    for (final controller in [
      _titleEn,
      _titleAr,
      _descriptionEn,
      _descriptionAr,
      _minutes,
      _count,
      _passing,
      _questionQuery,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _loadQuestions({bool more = false}) async {
    if (_subjectId == null || _loadingQuestions) return;
    setState(() => _loadingQuestions = true);
    try {
      final page = await ref
          .read(adminOperationsRepositoryProvider)
          .questions(
            subjectId: _subjectId,
            query: _questionQuery.text,
            status: 'published',
            cursor: more ? _questionCursor : null,
            limit: 50,
          );
      if (mounted) {
        setState(() {
          if (!more) _questions.clear();
          _questions.addAll(page.items);
          _questionCursor = page.nextCursor;
        });
      }
    } on Object {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context).loadFailed)),
        );
      }
    } finally {
      if (mounted) setState(() => _loadingQuestions = false);
    }
  }

  Future<void> _pickStart() async {
    final initial = _startsAt ?? DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initial),
    );
    if (time == null || !mounted) return;
    setState(
      () => _startsAt = DateTime(
        date.year,
        date.month,
        date.day,
        time.hour,
        time.minute,
      ),
    );
  }

  void _save() {
    final l = AppLocalizations.of(context);
    if (!_form.currentState!.validate()) return;
    if (_subjectId == null ||
        _selectedQuestionIds.isEmpty ||
        (_titleAr.text.trim().isEmpty != _descriptionAr.text.trim().isEmpty &&
            _descriptionAr.text.trim().isNotEmpty)) {
      _validation(l.requiredField);
      return;
    }
    final count = int.parse(_count.text);
    if (count > _selectedQuestionIds.length) {
      _validation(l.questionCountExceedsSelection);
      return;
    }
    Navigator.pop(
      context,
      QuizMutationInputDto(
        subjectId: _subjectId!,
        chapterId: _chapterId,
        translations: [
          QuizTranslationInputDto(
            locale: 'en',
            title: _titleEn.text.trim(),
            description: _descriptionEn.text.trim(),
          ),
          if (_titleAr.text.trim().isNotEmpty)
            QuizTranslationInputDto(
              locale: 'ar',
              title: _titleAr.text.trim(),
              description: _descriptionAr.text.trim(),
            ),
        ],
        timeLimitMinutes: int.parse(_minutes.text),
        numberOfQuestions: count,
        randomizeQuestions: _randomizeQuestions,
        randomizeOptions: _randomizeOptions,
        passingScorePercentage: int.parse(_passing.text),
        startsAt: _startsAt,
        questionIds: _selectedQuestionIds.toList(growable: false),
        status: _status,
      ),
    );
  }

  void _validation(String message) => ScaffoldMessenger.of(
    context,
  ).showSnackBar(SnackBar(content: Text(message)));

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final chapters = widget.data.chapters
        .where((item) => item.subjectId == _subjectId)
        .toList();
    return AlertDialog(
      title: Text(widget.existing == null ? l.addQuiz : l.editQuiz),
      content: SizedBox(
        width: 650,
        height: MediaQuery.sizeOf(context).height * .7,
        child: Form(
          key: _form,
          child: ListView(
            key: const Key('quiz-editor-list'),
            children: [
              DropdownButtonFormField<String>(
                initialValue: _subjectId,
                decoration: InputDecoration(labelText: l.subject),
                items: [
                  for (final item in widget.data.subjects)
                    DropdownMenuItem(value: item.id, child: Text(_name(item))),
                ],
                validator: (value) => value == null ? l.requiredField : null,
                onChanged: (value) {
                  setState(() {
                    _subjectId = value;
                    _chapterId = null;
                    _questions.clear();
                    _selectedQuestionIds.clear();
                    _questionCursor = null;
                  });
                  _loadQuestions();
                },
              ),
              DropdownButtonFormField<String?>(
                key: ValueKey('quiz-chapter-$_subjectId'),
                initialValue: _chapterId,
                decoration: InputDecoration(labelText: l.chapter),
                items: [
                  DropdownMenuItem(value: null, child: Text(l.optional)),
                  for (final item in chapters)
                    DropdownMenuItem(value: item.id, child: Text(_name(item))),
                ],
                onChanged: (value) => setState(() => _chapterId = value),
              ),
              _required(_titleEn, l.englishTitle, l),
              TextFormField(
                controller: _descriptionEn,
                decoration: InputDecoration(labelText: l.englishDescription),
                maxLines: 2,
              ),
              TextFormField(
                controller: _titleAr,
                decoration: InputDecoration(labelText: l.arabicTitle),
              ),
              TextFormField(
                controller: _descriptionAr,
                decoration: InputDecoration(labelText: l.arabicDescription),
                maxLines: 2,
              ),
              _number(_minutes, l.timeLimitMinutes, l, min: 1, max: 480),
              _number(_count, l.numberOfQuestions, l, min: 1, max: 200),
              _number(_passing, l.passingScore, l, min: 0, max: 100),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(l.quizScheduleLabel),
                subtitle: Text(
                  _startsAt == null
                      ? l.quizScheduleNone
                      : '${MaterialLocalizations.of(context).formatMediumDate(_startsAt!)} '
                            '${MaterialLocalizations.of(context).formatTimeOfDay(TimeOfDay.fromDateTime(_startsAt!))}',
                ),
                trailing: Wrap(
                  spacing: 4,
                  children: [
                    IconButton(
                      tooltip: l.quizSchedulePick,
                      onPressed: _pickStart,
                      icon: const Icon(Icons.event_rounded),
                    ),
                    if (_startsAt != null)
                      IconButton(
                        tooltip: l.quizScheduleClear,
                        onPressed: () => setState(() => _startsAt = null),
                        icon: const Icon(Icons.close_rounded),
                      ),
                  ],
                ),
              ),
              SwitchListTile(
                title: Text(l.randomizeQuestions),
                value: _randomizeQuestions,
                onChanged: (value) =>
                    setState(() => _randomizeQuestions = value),
              ),
              SwitchListTile(
                title: Text(l.randomizeOptions),
                value: _randomizeOptions,
                onChanged: (value) => setState(() => _randomizeOptions = value),
              ),
              DropdownButtonFormField<String>(
                initialValue: _status,
                decoration: InputDecoration(labelText: l.status),
                items: [
                  DropdownMenuItem(value: 'draft', child: Text(l.draft)),
                  DropdownMenuItem(
                    value: 'published',
                    child: Text(l.published),
                  ),
                  DropdownMenuItem(value: 'archived', child: Text(l.archived)),
                ],
                onChanged: (value) => setState(() => _status = value!),
              ),
              const SizedBox(height: 14),
              Text(
                l.selectQuestions,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              Text('${l.selected}: ${_selectedQuestionIds.length}'),
              TextField(
                controller: _questionQuery,
                onSubmitted: (_) => _loadQuestions(),
                decoration: InputDecoration(
                  labelText: l.searchQuestions,
                  suffixIcon: IconButton(
                    onPressed: _loadQuestions,
                    icon: const Icon(Icons.search),
                  ),
                ),
              ),
              if (_loadingQuestions) const LinearProgressIndicator(),
              for (final question in _questions)
                CheckboxListTile(
                  key: Key('quiz-question-${question.id}'),
                  title: Text(_questionText(question)),
                  subtitle: Text(question.difficulty),
                  value: _selectedQuestionIds.contains(question.id),
                  onChanged: (selected) => setState(() {
                    if (selected == true) {
                      _selectedQuestionIds.add(question.id);
                    } else {
                      _selectedQuestionIds.remove(question.id);
                    }
                  }),
                ),
              if (_questionCursor != null)
                OutlinedButton(
                  onPressed: _loadingQuestions
                      ? null
                      : () => _loadQuestions(more: true),
                  child: Text(l.loadMore),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l.cancel),
        ),
        FilledButton(onPressed: _save, child: Text(l.save)),
      ],
    );
  }
}

QuizTranslationDto _translation(AdminQuizDto? quiz, String locale) {
  if (quiz != null) {
    for (final item in quiz.translations) {
      if (item.locale == locale) return item;
    }
  }
  return QuizTranslationDto(locale: locale, title: '', description: '');
}

String _title(AdminQuizDto quiz, [String locale = 'en']) {
  for (final item in quiz.translations) {
    if (item.locale == locale) return item.title;
  }
  return quiz.translations.isEmpty ? quiz.id : quiz.translations.first.title;
}

String _questionText(AdminQuestionDto question, [String locale = 'en']) {
  for (final item in question.translations) {
    if (item.locale == locale) return item.questionText;
  }
  return question.translations.first.questionText;
}

String _questionPreview(
  AdminQuestionDto? question,
  String locale,
  String fallback,
) => question == null ? fallback : _questionText(question, locale);

String _name(AdminNamedItem item, [String locale = 'en']) {
  for (final translation in item.translations) {
    if (translation.locale == locale) return translation.name;
  }
  return item.translations.first.name;
}

String _statusLabel(AppLocalizations l, String value) => switch (value) {
  'published' => l.published,
  'archived' => l.archived,
  _ => l.draft,
};

TextFormField _required(
  TextEditingController controller,
  String label,
  AppLocalizations l,
) => TextFormField(
  controller: controller,
  decoration: InputDecoration(labelText: label),
  validator: (value) =>
      value == null || value.trim().isEmpty ? l.requiredField : null,
);

TextFormField _number(
  TextEditingController controller,
  String label,
  AppLocalizations l, {
  required int min,
  required int max,
}) => TextFormField(
  controller: controller,
  decoration: InputDecoration(labelText: label),
  keyboardType: TextInputType.number,
  validator: (value) {
    final number = int.tryParse(value ?? '');
    return number == null || number < min || number > max
        ? l.invalidNumber
        : null;
  },
);

Future<bool> _confirm(BuildContext context, String message) async {
  final l = AppLocalizations.of(context);
  return await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          content: Text(message),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: Text(l.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: Text(l.confirm),
            ),
          ],
        ),
      ) ??
      false;
}
