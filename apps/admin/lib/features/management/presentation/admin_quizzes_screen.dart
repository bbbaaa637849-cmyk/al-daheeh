import 'package:api_client/api_client.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:student_admin/core/academic_structure.dart';
import 'package:student_admin/features/content/presentation/admin_content_controller.dart';
import 'package:student_admin/features/management/presentation/admin_operations_controller.dart';
import 'package:student_admin/features/management/presentation/question_bulk_import_dialog.dart';
import 'package:student_admin/features/management/presentation/question_media_and_math.dart';
import 'package:student_admin/l10n/generated/app_localizations.dart';

final class AdminQuizzesScreen extends ConsumerStatefulWidget {
  const AdminQuizzesScreen({super.key});

  @override
  ConsumerState<AdminQuizzesScreen> createState() => _AdminQuizzesScreenState();
}

final class _AdminQuizzesScreenState extends ConsumerState<AdminQuizzesScreen> {
  final _search = TextEditingController();
  final _academicYearFilter = TextEditingController();
  late Future<_QuizData> _future;
  final _items = <AdminQuizDto>[];
  String? _cursor;
  String? _subjectId;
  String? _chapterId;
  String? _assessmentKind;
  String? _gradeLevelId;
  String? _educationTrack;
  String? _stream;
  String? _term;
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
    _academicYearFilter.dispose();
    super.dispose();
  }

  bool get _hasActiveFilters =>
      _search.text.trim().isNotEmpty ||
      _subjectId != null ||
      _chapterId != null ||
      _assessmentKind != null ||
      _gradeLevelId != null ||
      _educationTrack != null ||
      _stream != null ||
      _term != null ||
      _academicYearFilter.text.trim().isNotEmpty ||
      _status != null;

  void _clearFilters() {
    _search.clear();
    _academicYearFilter.clear();
    _subjectId = null;
    _chapterId = null;
    _assessmentKind = null;
    _gradeLevelId = null;
    _educationTrack = null;
    _stream = null;
    _term = null;
    _status = null;
    _refresh();
  }

  Future<_QuizData> _load() async {
    final catalog = ref.read(adminContentRepositoryProvider);
    final operations = ref.read(adminOperationsRepositoryProvider);
    final results = await Future.wait<Object>([
      operations.quizzes(
        query: _search.text,
        subjectId: _subjectId,
        chapterId: _chapterId,
        assessmentKind: _assessmentKind,
        gradeLevelId: _gradeLevelId,
        educationTrack: _educationTrack,
        stream: _stream,
        term: _term,
        academicYear: normalizeAcademicYear(_academicYearFilter.text),
        status: _status,
      ),
      catalog.subjects(),
      catalog.chapters(),
      operations.questions(subjectId: _subjectId, limit: 100),
      catalog.gradeLevels(),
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
      grades: (results[4] as AdminGradeLevelPageDto).items,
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
            assessmentKind: _assessmentKind,
            gradeLevelId: _gradeLevelId,
            educationTrack: _educationTrack,
            stream: _stream,
            term: _term,
            academicYear: normalizeAcademicYear(_academicYearFilter.text),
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
      final catalog = ref.read(adminContentRepositoryProvider);
      final operations = ref.read(adminOperationsRepositoryProvider);
      final loaded = await Future.wait<Object>([
        catalog.gradeLevels(),
        catalog.subjects(),
        catalog.chapters(),
        catalog.content(kind: 'lesson'),
        operations.questionGroups(subjectId: _subjectId, limit: 100),
      ]);
      if (!mounted) return;
      final result = await showQuestionBulkImportDialog(
        context: context,
        gradeLevels: (loaded[0] as AdminGradeLevelPageDto).items,
        subjects: (loaded[1] as AdminNamedItemPage).items,
        chapters: (loaded[2] as AdminNamedItemPage).items,
        lessons: (loaded[3] as AdminContentPage).items,
        passages: (loaded[4] as AdminQuestionGroupPageDto).items,
        initialSubjectId: _subjectId,
        initialChapterId: _chapterId,
      );
      if (result == null || !mounted) return;
      _message(l.importQuestionsComplete(result.createdCount));
      _refresh();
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
                    const SizedBox(height: 14),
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
                      const SizedBox(height: 10),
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
                                label: Text(
                                  preferredNamedTitle(subject, languageCode),
                                ),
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
                                  label: Text(
                                    preferredNamedTitle(chapter, languageCode),
                                  ),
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
                      const SizedBox(height: 8),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            _CompactDropdownFilter<String?>(
                              width: 175,
                              label: l.assessmentKind,
                              value: _assessmentKind,
                              items: [
                                DropdownMenuItem(
                                  value: null,
                                  child: Text(l.allAssessmentKinds),
                                ),
                                for (final kind in kAssessmentKinds)
                                  DropdownMenuItem(
                                    value: kind,
                                    child: Text(assessmentKindLabel(l, kind)),
                                  ),
                              ],
                              onChanged: (value) {
                                _assessmentKind = value;
                                _refresh();
                              },
                            ),
                            const SizedBox(width: 8),
                            _CompactDropdownFilter<String?>(
                              width: 175,
                              label: l.gradeLevel,
                              value: _gradeLevelId,
                              items: [
                                DropdownMenuItem(
                                  value: null,
                                  child: Text(l.allGrades),
                                ),
                                for (final grade in data.grades)
                                  DropdownMenuItem(
                                    value: grade.id,
                                    child: Text(
                                      gradeLevelLabel(grade, languageCode),
                                    ),
                                  ),
                              ],
                              onChanged: (value) {
                                _gradeLevelId = value;
                                _refresh();
                              },
                            ),
                            const SizedBox(width: 8),
                            _CompactDropdownFilter<String?>(
                              width: 155,
                              label: l.educationTrack,
                              value: _educationTrack,
                              items: [
                                DropdownMenuItem(
                                  value: null,
                                  child: Text(l.allTracks),
                                ),
                                for (final track in kEgyptianTracks)
                                  DropdownMenuItem(
                                    value: track,
                                    child: Text(trackLabel(l, track)),
                                  ),
                              ],
                              onChanged: (value) {
                                _educationTrack = value;
                                _refresh();
                              },
                            ),
                            const SizedBox(width: 8),
                            _CompactDropdownFilter<String?>(
                              width: 155,
                              label: l.stream,
                              value: _stream,
                              items: [
                                DropdownMenuItem(
                                  value: null,
                                  child: Text(l.allStreams),
                                ),
                                for (final stream in kEgyptianStreams)
                                  DropdownMenuItem(
                                    value: stream,
                                    child: Text(streamLabel(l, stream)),
                                  ),
                              ],
                              onChanged: (value) {
                                _stream = value;
                                _refresh();
                              },
                            ),
                            const SizedBox(width: 8),
                            _CompactDropdownFilter<String?>(
                              width: 135,
                              label: l.term,
                              value: _term,
                              items: [
                                DropdownMenuItem(
                                  value: null,
                                  child: Text(l.allTerms),
                                ),
                                for (final term in kEgyptianTerms)
                                  DropdownMenuItem(
                                    value: term,
                                    child: Text(termLabel(l, term)),
                                  ),
                              ],
                              onChanged: (value) {
                                _term = value;
                                _refresh();
                              },
                            ),
                            const SizedBox(width: 8),
                            SizedBox(
                              width: 140,
                              child: TextField(
                                controller: _academicYearFilter,
                                onSubmitted: (_) => _refresh(),
                                decoration: InputDecoration(
                                  isDense: true,
                                  labelText: l.academicYear,
                                  hintText: l.academicYearHint,
                                  filled: true,
                                  fillColor: colorScheme.surface,
                                  border: const OutlineInputBorder(),
                                  contentPadding:
                                      const EdgeInsetsDirectional.symmetric(
                                        horizontal: 10,
                                        vertical: 10,
                                      ),
                                ),
                              ),
                            ),
                            if (_hasActiveFilters) ...[
                              const SizedBox(width: 8),
                              TextButton.icon(
                                onPressed: _clearFilters,
                                icon: const Icon(Icons.clear_all_rounded),
                                label: Text(l.clearFilters),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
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

final class _CompactDropdownFilter<T> extends StatelessWidget {
  const _CompactDropdownFilter({
    required this.width,
    required this.label,
    required this.value,
    required this.items,
    required this.onChanged,
  });

  final double width;
  final String label;
  final T value;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?> onChanged;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SizedBox(
      width: width,
      child: DropdownButtonFormField<T>(
        key: ValueKey('$label-$value'),
        initialValue: value,
        isExpanded: true,
        decoration: InputDecoration(
          isDense: true,
          labelText: label,
          filled: true,
          fillColor: scheme.surface,
          border: const OutlineInputBorder(),
          contentPadding: const EdgeInsetsDirectional.symmetric(
            horizontal: 10,
            vertical: 8,
          ),
        ),
        items: items,
        onChanged: onChanged,
      ),
    );
  }
}

final class _QuizData {
  const _QuizData({
    required this.subjects,
    required this.chapters,
    required this.questions,
    required this.grades,
  });
  final List<AdminNamedItem> subjects;
  final List<AdminNamedItem> chapters;
  final List<AdminQuestionDto> questions;
  final List<AdminGradeLevelDto> grades;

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
    final academicSummary = formatQuizAcademicSummary(
      l,
      quiz,
      data.grades,
      languageCode,
    );
    final materialL10n = MaterialLocalizations.of(context);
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
                        preferredQuizTitle(quiz, languageCode),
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
                      if (academicSummary.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          academicSummary,
                          style: Theme.of(context).textTheme.labelMedium
                              ?.copyWith(color: scheme.primary),
                        ),
                      ],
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
                _Metric(
                  icon: Icons.assignment_outlined,
                  label: assessmentKindLabel(l, quiz.assessmentKind),
                ),
                if (quiz.maxAttempts != null)
                  _Metric(
                    icon: Icons.repeat_rounded,
                    label: l.attemptsLimitDisplay(quiz.maxAttempts!),
                  ),
                if (quiz.reviewPolicy != 'immediate')
                  _Metric(
                    icon: Icons.visibility_outlined,
                    label: quizReviewPolicyLabel(l, quiz.reviewPolicy),
                  ),
                if (quiz.endsAt != null)
                  _Metric(
                    icon: Icons.event_busy_outlined,
                    label:
                        '${materialL10n.formatMediumDate(quiz.endsAt!.toLocal())} '
                        '${materialL10n.formatTimeOfDay(TimeOfDay.fromDateTime(quiz.endsAt!.toLocal()))}',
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
                          child: Text(
                            '${formatMarks(preview[index].marks)} ${l.marks}',
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: MathPreviewText(
                            data.question(preview[index].questionId) == null
                                ? l.questionPreviewUnavailable
                                : preferredQuestionTranslation(
                                    data.question(preview[index].questionId)!,
                                    languageCode,
                                  ).questionText,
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
  late String _assessmentKind =
      widget.existing?.assessmentKind ?? 'lesson_quiz';
  late String _reviewPolicy = widget.existing?.reviewPolicy ?? 'immediate';
  late String? _gradeLevelId = widget.existing?.gradeLevelId;
  late String? _educationTrack = widget.existing?.educationTrack;
  late String? _stream = widget.existing?.stream;
  late String? _term = widget.existing?.term;
  late bool _randomizeQuestions = widget.existing?.randomizeQuestions ?? false;
  late bool _randomizeOptions = widget.existing?.randomizeOptions ?? false;
  late DateTime? _startsAt = widget.existing?.startsAt?.toLocal();
  late DateTime? _endsAt = widget.existing?.endsAt?.toLocal();
  late final _titleEn = TextEditingController(
    text: findQuizTranslation(widget.existing, 'en').title,
  );
  late final _titleAr = TextEditingController(
    text: findQuizTranslation(widget.existing, 'ar').title,
  );
  late final _descriptionEn = TextEditingController(
    text: findQuizTranslation(widget.existing, 'en').description,
  );
  late final _descriptionAr = TextEditingController(
    text: findQuizTranslation(widget.existing, 'ar').description,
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
  late final _maxAttempts = TextEditingController(
    text: widget.existing?.maxAttempts?.toString() ?? '',
  );
  late final _academicYear = TextEditingController(
    text: widget.existing?.academicYear ?? '',
  );
  final _questionQuery = TextEditingController();
  final _selectedQuestionIds = <String>{};
  final _questions = <AdminQuestionDto>[];
  String? _questionCursor;
  bool _loadingQuestions = false;
  QuizBlueprintResponseDto? _lastBlueprint;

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
      _maxAttempts,
      _academicYear,
      _questionQuery,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _loadQuestions({bool more = false, String? status = 'published'}) async {
    if (_subjectId == null || _loadingQuestions) return;
    setState(() => _loadingQuestions = true);
    try {
      final page = await ref
          .read(adminOperationsRepositoryProvider)
          .questions(
            subjectId: _subjectId,
            query: _questionQuery.text,
            status: status,
            cursor: more ? _questionCursor : null,
            limit: 50,
          );
      if (mounted) {
        setState(() {
          if (!more) {
            _questions.clear();
          }
          final seen = _questions.map((q) => q.id).toSet();
          for (final item in page.items) {
            if (seen.add(item.id)) {
              _questions.add(item);
            }
          }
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

  Future<void> _pickDateTime({
    required DateTime? current,
    required ValueChanged<DateTime> onPicked,
  }) async {
    final initial = current ?? DateTime.now();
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
    onPicked(
      DateTime(date.year, date.month, date.day, time.hour, time.minute),
    );
  }

  Future<void> _pickStart() => _pickDateTime(
    current: _startsAt,
    onPicked: (picked) => setState(() => _startsAt = picked),
  );

  Future<void> _pickEnd() => _pickDateTime(
    current: _endsAt ?? _startsAt,
    onPicked: (picked) => setState(() => _endsAt = picked),
  );

  Future<void> _openBlueprint() async {
    if (_subjectId == null) return;
    final l = AppLocalizations.of(context);
    final outcome = await showDialog<_BlueprintOutcome>(
      context: context,
      builder: (_) => _BlueprintDialog(
        subjectId: _subjectId!,
        chapterId: _chapterId,
        gradeLevelId: _gradeLevelId,
        term: _term,
      ),
    );
    if (outcome == null || !mounted) return;
    final result = outcome.response;
    setState(() {
      _selectedQuestionIds
        ..clear()
        ..addAll(result.questionIds);
      _count.text = '${result.totalQuestions}';
      _lastBlueprint = result;
    });
    final loadedIds = _questions.map((q) => q.id).toSet();
    final missingAny = result.questionIds.any((id) => !loadedIds.contains(id));
    if (missingAny) {
      await _loadQuestions(status: outcome.publishedOnly ? 'published' : null);
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          l.blueprintAppliedMessage(
            result.totalQuestions,
            formatMarks(result.totalMarks),
          ),
        ),
      ),
    );
  }

  void _save() {
    final l = AppLocalizations.of(context);
    if (!_form.currentState!.validate()) return;
    if (_subjectId == null || _selectedQuestionIds.isEmpty) {
      _validation(l.requiredField);
      return;
    }
    final titleEn = _titleEn.text.trim();
    final descEn = _descriptionEn.text.trim();
    final titleAr = _titleAr.text.trim();
    final descAr = _descriptionAr.text.trim();
    if ((titleEn.isEmpty && descEn.isNotEmpty) ||
        (titleAr.isEmpty && descAr.isNotEmpty)) {
      _validation(l.completeLanguagePairRequired);
      return;
    }
    if (titleEn.isEmpty && titleAr.isEmpty) {
      _validation(l.atLeastOneLanguageRequired);
      return;
    }
    if (_startsAt != null &&
        _endsAt != null &&
        !_endsAt!.isAfter(_startsAt!)) {
      _validation(l.quizEndsBeforeStarts);
      return;
    }
    int? maxAttempts;
    final maxAttemptsRaw = _maxAttempts.text.trim();
    if (maxAttemptsRaw.isNotEmpty) {
      maxAttempts = int.tryParse(maxAttemptsRaw);
      if (maxAttempts == null || maxAttempts < 1 || maxAttempts > 100) {
        _validation(l.invalidNumber);
        return;
      }
    }
    if (!isValidAcademicYear(_academicYear.text)) {
      _validation(l.invalidAcademicYear);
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
          if (titleEn.isNotEmpty)
            QuizTranslationInputDto(
              locale: 'en',
              title: titleEn,
              description: descEn,
            ),
          if (titleAr.isNotEmpty)
            QuizTranslationInputDto(
              locale: 'ar',
              title: titleAr,
              description: descAr,
            ),
        ],
        timeLimitMinutes: int.parse(_minutes.text),
        numberOfQuestions: count,
        randomizeQuestions: _randomizeQuestions,
        randomizeOptions: _randomizeOptions,
        passingScorePercentage: int.parse(_passing.text),
        startsAt: _startsAt,
        endsAt: _endsAt,
        maxAttempts: maxAttempts,
        reviewPolicy: _reviewPolicy,
        assessmentKind: _assessmentKind,
        term: _term,
        academicYear: normalizeAcademicYear(_academicYear.text),
        gradeLevelId: _gradeLevelId,
        educationTrack: _educationTrack,
        stream: _stream,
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
    final scheme = Theme.of(context).colorScheme;
    final languageCode = Localizations.localeOf(context).languageCode;
    final materialL10n = MaterialLocalizations.of(context);
    final chapters = widget.data.chapters
        .where((item) => item.subjectId == _subjectId)
        .toList();
    return AlertDialog(
      title: Text(widget.existing == null ? l.addQuiz : l.editQuiz),
      content: SizedBox(
        width: 660,
        height: MediaQuery.sizeOf(context).height * .76,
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
                    DropdownMenuItem(
                      value: item.id,
                      child: Text(preferredNamedTitle(item, languageCode)),
                    ),
                ],
                validator: (value) => value == null ? l.requiredField : null,
                onChanged: (value) {
                  setState(() {
                    _subjectId = value;
                    _chapterId = null;
                    _questions.clear();
                    _selectedQuestionIds.clear();
                    _questionCursor = null;
                    _lastBlueprint = null;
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
                    DropdownMenuItem(
                      value: item.id,
                      child: Text(preferredNamedTitle(item, languageCode)),
                    ),
                ],
                onChanged: (value) => setState(() => _chapterId = value),
              ),
              TextFormField(
                controller: _titleEn,
                decoration: InputDecoration(labelText: l.englishTitle),
              ),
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
                      : '${materialL10n.formatMediumDate(_startsAt!)} '
                            '${materialL10n.formatTimeOfDay(TimeOfDay.fromDateTime(_startsAt!))}',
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
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(l.quizEndsAtLabel),
                subtitle: Text(
                  _endsAt == null
                      ? l.quizEndsAtNone
                      : '${materialL10n.formatMediumDate(_endsAt!)} '
                            '${materialL10n.formatTimeOfDay(TimeOfDay.fromDateTime(_endsAt!))}',
                ),
                trailing: Wrap(
                  spacing: 4,
                  children: [
                    IconButton(
                      tooltip: l.quizEndsAtPick,
                      onPressed: _pickEnd,
                      icon: const Icon(Icons.event_busy_rounded),
                    ),
                    if (_endsAt != null)
                      IconButton(
                        tooltip: l.quizEndsAtClear,
                        onPressed: () => setState(() => _endsAt = null),
                        icon: const Icon(Icons.close_rounded),
                      ),
                  ],
                ),
              ),
              DropdownButtonFormField<String>(
                initialValue: _assessmentKind,
                decoration: InputDecoration(labelText: l.assessmentKind),
                items: [
                  for (final kind in kAssessmentKinds)
                    DropdownMenuItem(
                      value: kind,
                      child: Text(assessmentKindLabel(l, kind)),
                    ),
                ],
                onChanged: (value) => setState(() => _assessmentKind = value!),
              ),
              TextFormField(
                controller: _maxAttempts,
                decoration: InputDecoration(
                  labelText: l.maxAttemptsLabel,
                  hintText: l.unlimitedAttempts,
                ),
                keyboardType: TextInputType.number,
                validator: (value) {
                  final raw = value?.trim() ?? '';
                  if (raw.isEmpty) return null;
                  final number = int.tryParse(raw);
                  return number == null || number < 1 || number > 100
                      ? l.invalidNumber
                      : null;
                },
              ),
              DropdownButtonFormField<String>(
                initialValue: _reviewPolicy,
                decoration: InputDecoration(labelText: l.reviewPolicyLabel),
                items: [
                  for (final policy in kQuizReviewPolicies)
                    DropdownMenuItem(
                      value: policy,
                      child: Text(quizReviewPolicyLabel(l, policy)),
                    ),
                ],
                onChanged: (value) => setState(() => _reviewPolicy = value!),
              ),
              const SizedBox(height: 12),
              Text(
                l.examAcademicTargeting,
                style: Theme.of(
                  context,
                ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
              ),
              DropdownButtonFormField<String?>(
                initialValue: _gradeLevelId,
                decoration: InputDecoration(labelText: l.gradeLevel),
                items: [
                  DropdownMenuItem(value: null, child: Text(l.notSpecified)),
                  for (final grade in widget.data.grades)
                    DropdownMenuItem(
                      value: grade.id,
                      child: Text(gradeLevelLabel(grade, languageCode)),
                    ),
                ],
                onChanged: (value) => setState(() => _gradeLevelId = value),
              ),
              DropdownButtonFormField<String?>(
                initialValue: _educationTrack,
                decoration: InputDecoration(labelText: l.educationTrack),
                items: [
                  DropdownMenuItem(value: null, child: Text(l.notSpecified)),
                  for (final track in kEgyptianTracks)
                    DropdownMenuItem(
                      value: track,
                      child: Text(trackLabel(l, track)),
                    ),
                ],
                onChanged: (value) => setState(() => _educationTrack = value),
              ),
              DropdownButtonFormField<String?>(
                initialValue: _stream,
                decoration: InputDecoration(labelText: l.stream),
                items: [
                  DropdownMenuItem(value: null, child: Text(l.notSpecified)),
                  for (final stream in kEgyptianStreams)
                    DropdownMenuItem(
                      value: stream,
                      child: Text(streamLabel(l, stream)),
                    ),
                ],
                onChanged: (value) => setState(() => _stream = value),
              ),
              DropdownButtonFormField<String?>(
                initialValue: _term,
                decoration: InputDecoration(labelText: l.term),
                items: [
                  DropdownMenuItem(value: null, child: Text(l.notSpecified)),
                  for (final term in kEgyptianTerms)
                    DropdownMenuItem(
                      value: term,
                      child: Text(termLabel(l, term)),
                    ),
                ],
                onChanged: (value) => setState(() => _term = value),
              ),
              TextFormField(
                controller: _academicYear,
                decoration: InputDecoration(
                  labelText: l.academicYear,
                  hintText: l.academicYearHint,
                ),
                validator: (value) =>
                    isValidAcademicYear(value) ? null : l.invalidAcademicYear,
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
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                runSpacing: 8,
                children: [
                  Text(
                    l.selectQuestions,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  OutlinedButton.icon(
                    key: const Key('generateBlueprintButton'),
                    onPressed: _subjectId == null ? null : _openBlueprint,
                    icon: const Icon(Icons.auto_fix_high_outlined),
                    label: Text(l.generateBlueprint),
                  ),
                ],
              ),
              Text('${l.selected}: ${_selectedQuestionIds.length}'),
              if (_lastBlueprint != null) ...[
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsetsDirectional.all(10),
                  decoration: BoxDecoration(
                    color: scheme.secondaryContainer.withValues(alpha: .5),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: scheme.outlineVariant),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l.blueprintSummary(
                          _lastBlueprint!.totalQuestions,
                          formatMarks(_lastBlueprint!.totalMarks),
                        ),
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      for (final shortfall in _lastBlueprint!.shortfalls)
                        Padding(
                          padding: const EdgeInsetsDirectional.only(top: 4),
                          child: Text(
                            l.blueprintShortfallWarning(
                              _blueprintKeyLabel(l, shortfall),
                              shortfall.requested,
                              shortfall.selected,
                            ),
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(color: scheme.error),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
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
                  title: MathPreviewText(
                    preferredQuestionTranslation(
                      question,
                      languageCode,
                    ).questionText,
                  ),
                  subtitle: Text(
                    '${question.difficulty} • ${formatMarks(question.marks)} ${l.marks}'
                    '${formatQuestionMetadataSummary(l, question).isNotEmpty ? ' • ${formatQuestionMetadataSummary(l, question)}' : ''}',
                  ),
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

final class _BlueprintOutcome {
  const _BlueprintOutcome({
    required this.response,
    required this.publishedOnly,
  });

  final QuizBlueprintResponseDto response;
  final bool publishedOnly;
}

final class _BlueprintDialog extends ConsumerStatefulWidget {
  const _BlueprintDialog({
    required this.subjectId,
    this.chapterId,
    this.gradeLevelId,
    this.term,
  });

  final String subjectId;
  final String? chapterId;
  final String? gradeLevelId;
  final String? term;

  @override
  ConsumerState<_BlueprintDialog> createState() => _BlueprintDialogState();
}

final class _BlueprintDialogState extends ConsumerState<_BlueprintDialog> {
  final _easy = TextEditingController(text: '0');
  final _medium = TextEditingController(text: '0');
  final _hard = TextEditingController(text: '0');
  final _cognitive = <String, TextEditingController>{
    for (final level in kCognitiveLevels)
      level: TextEditingController(text: '0'),
  };
  final _types = <String, TextEditingController>{
    for (final type in kQuestionTypes) type: TextEditingController(text: '0'),
  };
  var _keepPassagesTogether = true;
  var _publishedOnly = true;
  var _busy = false;
  String? _error;

  @override
  void dispose() {
    _easy.dispose();
    _medium.dispose();
    _hard.dispose();
    for (final controller in _cognitive.values) {
      controller.dispose();
    }
    for (final controller in _types.values) {
      controller.dispose();
    }
    super.dispose();
  }

  int? _parseNonNegative(TextEditingController controller) {
    final raw = controller.text.trim();
    if (raw.isEmpty) return 0;
    final value = int.tryParse(raw);
    if (value == null || value < 0 || value > 200) return null;
    return value;
  }

  Future<void> _generate() async {
    final l = AppLocalizations.of(context);
    final easy = _parseNonNegative(_easy);
    final medium = _parseNonNegative(_medium);
    final hard = _parseNonNegative(_hard);
    if (easy == null || medium == null || hard == null) {
      setState(() => _error = l.invalidNumber);
      return;
    }
    final cogCounts = <String, int>{};
    for (final entry in _cognitive.entries) {
      final parsed = _parseNonNegative(entry.value);
      if (parsed == null) {
        setState(() => _error = l.invalidNumber);
        return;
      }
      if (parsed > 0) cogCounts[entry.key] = parsed;
    }
    final typeCounts = <String, int>{};
    for (final entry in _types.entries) {
      final parsed = _parseNonNegative(entry.value);
      if (parsed == null) {
        setState(() => _error = l.invalidNumber);
        return;
      }
      if (parsed > 0) typeCounts[entry.key] = parsed;
    }
    final totalRequested =
        easy +
        medium +
        hard +
        cogCounts.values.fold(0, (a, b) => a + b) +
        typeCounts.values.fold(0, (a, b) => a + b);
    if (totalRequested <= 0) {
      setState(() => _error = l.blueprintZeroQuotaError);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final response = await ref
          .read(adminOperationsRepositoryProvider)
          .generateQuizBlueprint(
            QuizBlueprintRequestDto(
              subjectId: widget.subjectId,
              chapterId: widget.chapterId,
              gradeLevelId: widget.gradeLevelId,
              term: widget.term,
              easyCount: easy,
              mediumCount: medium,
              hardCount: hard,
              cognitiveLevelCounts: cogCounts,
              questionTypeCounts: typeCounts,
              keepPassagesTogether: _keepPassagesTogether,
              publishedOnly: _publishedOnly,
            ),
          );
      if (!mounted) return;
      if (response.questionIds.isEmpty) {
        setState(() => _error = l.blueprintNoMatchingQuestions);
        return;
      }
      Navigator.pop(
        context,
        _BlueprintOutcome(response: response, publishedOnly: _publishedOnly),
      );
    } on Object {
      if (mounted) setState(() => _error = l.operationFailed);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    return AlertDialog(
      title: Text(l.blueprintDialogTitle),
      content: SizedBox(
        width: 540,
        height: MediaQuery.sizeOf(context).height * .68,
        child: ListView(
          children: [
            Text(
              l.blueprintDialogSubtitle,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(child: _quotaField(_easy, l.blueprintEasyCount)),
                const SizedBox(width: 8),
                Expanded(child: _quotaField(_medium, l.blueprintMediumCount)),
                const SizedBox(width: 8),
                Expanded(child: _quotaField(_hard, l.blueprintHardCount)),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              l.blueprintCognitiveQuotas,
              style: Theme.of(
                context,
              ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final level in kCognitiveLevels)
                  SizedBox(
                    width: 245,
                    child: _quotaField(
                      _cognitive[level]!,
                      cognitiveLevelLabel(l, level),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              l.blueprintTypeQuotas,
              style: Theme.of(
                context,
              ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final type in kQuestionTypes)
                  SizedBox(
                    width: 245,
                    child: _quotaField(
                      _types[type]!,
                      questionTypeLabel(l, type),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(l.blueprintKeepPassagesTogether),
              value: _keepPassagesTogether,
              onChanged: (value) =>
                  setState(() => _keepPassagesTogether = value),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(l.blueprintPublishedOnly),
              value: _publishedOnly,
              onChanged: (value) => setState(() => _publishedOnly = value),
            ),
            if (_error != null)
              Padding(
                padding: const EdgeInsetsDirectional.only(top: 8),
                child: Text(
                  _error!,
                  style: TextStyle(color: scheme.error),
                ),
              ),
            if (_busy) const LinearProgressIndicator(),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.pop(context),
          child: Text(l.cancel),
        ),
        FilledButton.icon(
          onPressed: _busy ? null : _generate,
          icon: const Icon(Icons.auto_fix_high_outlined),
          label: Text(l.blueprintGenerateAction),
        ),
      ],
    );
  }

  Widget _quotaField(TextEditingController controller, String label) =>
      TextField(
        controller: controller,
        keyboardType: TextInputType.number,
        decoration: InputDecoration(
          isDense: true,
          labelText: label,
          border: const OutlineInputBorder(),
        ),
      );
}

String _blueprintKeyLabel(
  AppLocalizations l,
  QuizBlueprintShortfallDto shortfall,
) {
  return switch (shortfall.dimension) {
    'difficulty' => switch (shortfall.key) {
      'easy' => l.easy,
      'medium' => l.medium,
      'hard' => l.hard,
      _ => shortfall.key,
    },
    'cognitive_level' => cognitiveLevelLabel(l, shortfall.key),
    'question_type' => questionTypeLabel(l, shortfall.key),
    _ => shortfall.key,
  };
}

String _statusLabel(AppLocalizations l, String value) => switch (value) {
  'published' => l.published,
  'archived' => l.archived,
  _ => l.draft,
};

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
