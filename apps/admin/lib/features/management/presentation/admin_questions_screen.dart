import 'package:api_client/api_client.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:student_admin/core/academic_structure.dart';
import 'package:student_admin/features/content/presentation/admin_content_controller.dart';
import 'package:student_admin/features/management/presentation/admin_operations_controller.dart';
import 'package:student_admin/features/management/presentation/question_bulk_import_dialog.dart';
import 'package:student_admin/features/management/presentation/question_groups_dialog.dart';
import 'package:student_admin/features/management/presentation/question_media_and_math.dart';
import 'package:student_admin/l10n/generated/app_localizations.dart';

final class AdminQuestionsScreen extends ConsumerStatefulWidget {
  const AdminQuestionsScreen({super.key});

  @override
  ConsumerState<AdminQuestionsScreen> createState() =>
      _AdminQuestionsScreenState();
}

final class _AdminQuestionsScreenState
    extends ConsumerState<AdminQuestionsScreen> {
  final _search = TextEditingController();
  final _sourceTag = TextEditingController();
  final _examYear = TextEditingController();
  late Future<_QuestionData> _future;
  final _items = <AdminQuestionDto>[];
  String? _cursor;
  String? _gradeLevelId;
  String? _subjectId;
  String? _chapterId;
  String? _lessonId;
  String? _groupId;
  String? _questionType;
  String? _cognitiveLevel;
  String? _term;
  String? _difficulty;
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
    _sourceTag.dispose();
    _examYear.dispose();
    super.dispose();
  }

  int? _parsedExamYear() {
    final raw = _examYear.text.trim();
    if (raw.isEmpty) return null;
    final parsed = int.tryParse(raw);
    if (parsed == null || parsed < 1950 || parsed > 2100) return null;
    return parsed;
  }

  String? _normalizedSourceTag() {
    final raw = _sourceTag.text.trim();
    return raw.isEmpty ? null : raw;
  }

  void _applyTextFilters() {
    final rawYear = _examYear.text.trim();
    if (rawYear.isNotEmpty && _parsedExamYear() == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context).invalidExamYear)),
      );
      return;
    }
    _refresh();
  }

  Future<_QuestionData> _load() async {
    final content = ref.read(adminContentRepositoryProvider);
    final operations = ref.read(adminOperationsRepositoryProvider);
    final results = await Future.wait<Object>([
      operations.questions(
        query: _search.text,
        gradeLevelId: _gradeLevelId,
        subjectId: _subjectId,
        chapterId: _chapterId,
        lessonId: _lessonId,
        groupId: _groupId,
        questionType: _questionType,
        cognitiveLevel: _cognitiveLevel,
        term: _term,
        examYear: _parsedExamYear(),
        sourceTag: _normalizedSourceTag(),
        difficulty: _difficulty,
        status: _status,
      ),
      content.gradeLevels(),
      content.subjects(gradeLevelId: _gradeLevelId),
      content.chapters(),
      content.content(kind: 'lesson'),
      operations.questionGroups(subjectId: _subjectId, limit: 100),
    ]);
    final page = results[0] as AdminQuestionPageDto;
    _items
      ..clear()
      ..addAll(page.items);
    _cursor = page.nextCursor;
    return _QuestionData(
      gradeLevels: (results[1] as AdminGradeLevelPageDto).items,
      subjects: (results[2] as AdminNamedItemPage).items,
      chapters: (results[3] as AdminNamedItemPage).items,
      lessons: (results[4] as AdminContentPage).items,
      passages: (results[5] as AdminQuestionGroupPageDto).items,
    );
  }

  void _refresh() => setState(() => _future = _load());

  Future<void> _loadMore() async {
    if (_cursor == null || _loadingMore) return;
    setState(() => _loadingMore = true);
    try {
      final page = await ref
          .read(adminOperationsRepositoryProvider)
          .questions(
            query: _search.text,
            gradeLevelId: _gradeLevelId,
            subjectId: _subjectId,
            chapterId: _chapterId,
            lessonId: _lessonId,
            groupId: _groupId,
            questionType: _questionType,
            cognitiveLevel: _cognitiveLevel,
            term: _term,
            examYear: _parsedExamYear(),
            sourceTag: _normalizedSourceTag(),
            difficulty: _difficulty,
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

  Future<void> _openPassages(_QuestionData data) async {
    final changed = await showQuestionGroupsManagerDialog(
      context: context,
      subjects: data.subjects,
      chapters: data.chapters,
      lessons: data.lessons,
      initialSubjectId: _subjectId,
    );
    if (changed && mounted) {
      _refresh();
    }
  }

  Future<void> _openBulkImport(_QuestionData data) async {
    final l = AppLocalizations.of(context);
    final result = await showQuestionBulkImportDialog(
      context: context,
      gradeLevels: data.gradeLevels,
      subjects: data.subjects,
      chapters: data.chapters,
      lessons: data.lessons,
      passages: data.passages,
      initialGradeLevelId: _gradeLevelId,
      initialSubjectId: _subjectId,
      initialChapterId: _chapterId,
      initialLessonId: _lessonId,
      initialGroupId: _groupId,
      initialTerm: _term,
    );
    if (result == null || !mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(l.importQuestionsComplete(result.createdCount))),
    );
    _refresh();
  }

  Future<void> _edit(AdminQuestionDto? existing, _QuestionData data) async {
    final input = await showDialog<QuestionMutationInputDto>(
      context: context,
      builder: (_) => _QuestionEditor(existing: existing, data: data),
    );
    if (input == null || !mounted) return;
    if (existing?.status == 'published' &&
        input.status != 'published' &&
        !await _confirm(
          context,
          AppLocalizations.of(context).confirmUnpublish,
        )) {
      return;
    }
    try {
      final repository = ref.read(adminOperationsRepositoryProvider);
      if (existing == null) {
        await repository.createQuestion(input);
      } else {
        await repository.updateQuestion(existing.id, input);
      }
      _refresh();
    } on Object {
      if (mounted) _failure();
    }
  }

  Future<void> _delete(AdminQuestionDto item) async {
    if (!await _confirm(
      context,
      AppLocalizations.of(context).confirmDeleteQuestion,
    )) {
      return;
    }
    try {
      await ref.read(adminOperationsRepositoryProvider).deleteQuestion(item.id);
      _refresh();
    } on Object {
      if (mounted) _failure();
    }
  }

  void _failure() => ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(AppLocalizations.of(context).operationFailed)),
  );

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final languageCode = Localizations.localeOf(context).languageCode;
    return FutureBuilder<_QuestionData>(
      future: _future,
      builder: (context, snapshot) {
        final data = snapshot.data;
        final availableChapters = data == null
            ? const <AdminNamedItem>[]
            : data.chapters
                  .where((c) => _subjectId == null || c.subjectId == _subjectId)
                  .toList(growable: false);
        final availableLessons = data == null
            ? const <AdminEducationalContent>[]
            : data.lessons
                  .where(
                    (lesson) =>
                        (_subjectId == null || lesson.subjectId == _subjectId) &&
                        (_chapterId == null || lesson.chapterId == _chapterId),
                  )
                  .toList(growable: false);
        final availablePassages = data == null
            ? const <AdminQuestionGroupDto>[]
            : data.passages
                  .where(
                    (group) =>
                        _subjectId == null || group.subjectId == _subjectId,
                  )
                  .toList(growable: false);
        final validSubjectId =
            data != null && data.subjects.any((s) => s.id == _subjectId)
            ? _subjectId
            : null;
        final validChapterId = availableChapters.any((c) => c.id == _chapterId)
            ? _chapterId
            : null;
        final validLessonId = availableLessons.any((e) => e.id == _lessonId)
            ? _lessonId
            : null;
        final validGroupId = availablePassages.any((g) => g.id == _groupId)
            ? _groupId
            : null;
        final passageLookup = <String, AdminQuestionGroupDto>{
          if (data != null)
            for (final group in data.passages) group.id: group,
        };
        return Column(
          children: [
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(20, 20, 20, 8),
              child: SizedBox(
                width: double.infinity,
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 12,
                  runSpacing: 8,
                  children: [
                    Text(
                      l.questions,
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        OutlinedButton.icon(
                          key: const Key('managePassagesButton'),
                          onPressed: data != null
                              ? () => _openPassages(data)
                              : null,
                          icon: const Icon(Icons.menu_book_outlined),
                          label: Text(l.managePassages),
                        ),
                        OutlinedButton.icon(
                          key: const Key('questionBankImportButton'),
                          onPressed: data != null
                              ? () => _openBulkImport(data)
                              : null,
                          icon: const Icon(Icons.upload_file_outlined),
                          label: Text(l.importQuestions),
                        ),
                        FilledButton.icon(
                          onPressed: data != null
                              ? () => _edit(null, data)
                              : null,
                          icon: const Icon(Icons.add),
                          label: Text(l.add),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(20, 8, 20, 8),
              child: Wrap(
                spacing: 10,
                runSpacing: 8,
                children: [
                  SizedBox(
                    width: 240,
                    child: TextField(
                      key: const Key('adminQuestionSearch'),
                      controller: _search,
                      onSubmitted: (_) => _refresh(),
                      decoration: InputDecoration(
                        labelText: l.searchQuestions,
                        border: const OutlineInputBorder(),
                        prefixIcon: const Icon(Icons.search),
                        suffixIcon: IconButton(
                          onPressed: _refresh,
                          icon: const Icon(Icons.arrow_forward),
                        ),
                      ),
                    ),
                  ),
                  if (data != null && data.gradeLevels.isNotEmpty)
                    SizedBox(
                      width: 175,
                      child: DropdownButtonFormField<String?>(
                        isExpanded: true,
                        initialValue: _gradeLevelId,
                        decoration: InputDecoration(labelText: l.gradeLevel),
                        items: [
                          DropdownMenuItem(
                            value: null,
                            child: Text(l.allGrades),
                          ),
                          for (final grade in data.gradeLevels)
                            DropdownMenuItem(
                              value: grade.id,
                              child: Text(gradeLevelLabel(grade, languageCode)),
                            ),
                        ],
                        onChanged: (value) {
                          _gradeLevelId = value;
                          _subjectId = null;
                          _chapterId = null;
                          _lessonId = null;
                          _groupId = null;
                          _refresh();
                        },
                      ),
                    ),
                  SizedBox(
                    width: 175,
                    child: DropdownButtonFormField<String?>(
                      key: ValueKey('filter-subject-$_gradeLevelId'),
                      isExpanded: true,
                      initialValue: validSubjectId,
                      decoration: InputDecoration(labelText: l.subject),
                      items: [
                        DropdownMenuItem(
                          value: null,
                          child: Text(l.allSubjects),
                        ),
                        if (data != null)
                          for (final item in data.subjects)
                            DropdownMenuItem(
                              value: item.id,
                              child: Text(
                                preferredNamedTitle(item, languageCode),
                              ),
                            ),
                      ],
                      onChanged: (value) {
                        _subjectId = value;
                        _chapterId = null;
                        _lessonId = null;
                        _groupId = null;
                        _refresh();
                      },
                    ),
                  ),
                  if (availableChapters.isNotEmpty)
                    SizedBox(
                      width: 165,
                      child: DropdownButtonFormField<String?>(
                        key: ValueKey('filter-chapter-$validSubjectId'),
                        isExpanded: true,
                        initialValue: validChapterId,
                        decoration: InputDecoration(labelText: l.chapter),
                        items: [
                          DropdownMenuItem(
                            value: null,
                            child: Text(l.allChapters),
                          ),
                          for (final item in availableChapters)
                            DropdownMenuItem(
                              value: item.id,
                              child: Text(
                                preferredNamedTitle(item, languageCode),
                              ),
                            ),
                        ],
                        onChanged: (value) {
                          _chapterId = value;
                          _lessonId = null;
                          _refresh();
                        },
                      ),
                    ),
                  if (availableLessons.isNotEmpty)
                    SizedBox(
                      width: 165,
                      child: DropdownButtonFormField<String?>(
                        key: ValueKey(
                          'filter-lesson-$validSubjectId-$validChapterId',
                        ),
                        isExpanded: true,
                        initialValue: validLessonId,
                        decoration: InputDecoration(labelText: l.lesson),
                        items: [
                          DropdownMenuItem(
                            value: null,
                            child: Text(l.allLessons),
                          ),
                          for (final item in availableLessons)
                            DropdownMenuItem(
                              value: item.id,
                              child: Text(
                                preferredContentTitle(item, languageCode),
                              ),
                            ),
                        ],
                        onChanged: (value) {
                          _lessonId = value;
                          _refresh();
                        },
                      ),
                    ),
                  if (availablePassages.isNotEmpty)
                    SizedBox(
                      width: 165,
                      child: DropdownButtonFormField<String?>(
                        key: ValueKey('filter-passage-$validSubjectId'),
                        isExpanded: true,
                        initialValue: validGroupId,
                        decoration: InputDecoration(labelText: l.passage),
                        items: [
                          DropdownMenuItem(
                            value: null,
                            child: Text(l.allPassages),
                          ),
                          for (final group in availablePassages)
                            DropdownMenuItem(
                              value: group.id,
                              child: Text(
                                preferredQuestionGroupTitle(
                                  group,
                                  languageCode,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                        ],
                        onChanged: (value) {
                          _groupId = value;
                          _refresh();
                        },
                      ),
                    ),
                  SizedBox(
                    width: 155,
                    child: DropdownButtonFormField<String?>(
                      isExpanded: true,
                      initialValue: _questionType,
                      decoration: InputDecoration(labelText: l.questionType),
                      items: [
                        DropdownMenuItem(
                          value: null,
                          child: Text(l.allQuestionTypes),
                        ),
                        for (final type in kQuestionTypes)
                          DropdownMenuItem(
                            value: type,
                            child: Text(questionTypeLabel(l, type)),
                          ),
                      ],
                      onChanged: (value) {
                        _questionType = value;
                        _refresh();
                      },
                    ),
                  ),
                  SizedBox(
                    width: 155,
                    child: DropdownButtonFormField<String?>(
                      isExpanded: true,
                      initialValue: _cognitiveLevel,
                      decoration: InputDecoration(labelText: l.cognitiveLevel),
                      items: [
                        DropdownMenuItem(
                          value: null,
                          child: Text(l.allCognitiveLevels),
                        ),
                        for (final level in kCognitiveLevels)
                          DropdownMenuItem(
                            value: level,
                            child: Text(cognitiveLevelLabel(l, level)),
                          ),
                      ],
                      onChanged: (value) {
                        _cognitiveLevel = value;
                        _refresh();
                      },
                    ),
                  ),
                  SizedBox(
                    width: 140,
                    child: DropdownButtonFormField<String?>(
                      isExpanded: true,
                      initialValue: _term,
                      decoration: InputDecoration(labelText: l.term),
                      items: [
                        DropdownMenuItem(value: null, child: Text(l.allTerms)),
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
                  ),
                  SizedBox(
                    width: 140,
                    child: DropdownButtonFormField<String?>(
                      isExpanded: true,
                      initialValue: _difficulty,
                      decoration: InputDecoration(labelText: l.difficulty),
                      items: [
                        DropdownMenuItem(
                          value: null,
                          child: Text(l.allDifficulties),
                        ),
                        DropdownMenuItem(value: 'easy', child: Text(l.easy)),
                        DropdownMenuItem(
                          value: 'medium',
                          child: Text(l.medium),
                        ),
                        DropdownMenuItem(value: 'hard', child: Text(l.hard)),
                      ],
                      onChanged: (value) {
                        _difficulty = value;
                        _refresh();
                      },
                    ),
                  ),
                  SizedBox(
                    width: 140,
                    child: DropdownButtonFormField<String?>(
                      isExpanded: true,
                      initialValue: _status,
                      decoration: InputDecoration(labelText: l.status),
                      items: [
                        DropdownMenuItem(
                          value: null,
                          child: Text(l.allStatuses),
                        ),
                        DropdownMenuItem(value: 'draft', child: Text(l.draft)),
                        DropdownMenuItem(
                          value: 'published',
                          child: Text(l.published),
                        ),
                        DropdownMenuItem(
                          value: 'archived',
                          child: Text(l.archived),
                        ),
                      ],
                      onChanged: (value) {
                        _status = value;
                        _refresh();
                      },
                    ),
                  ),
                  SizedBox(
                    width: 175,
                    child: TextField(
                      key: const Key('adminQuestionsSourceTagFilter'),
                      controller: _sourceTag,
                      decoration: InputDecoration(
                        labelText: l.sourceTag,
                        hintText: l.sourceTagHint,
                        suffixIcon: IconButton(
                          tooltip: l.search,
                          onPressed: _applyTextFilters,
                          icon: const Icon(Icons.search),
                        ),
                      ),
                      onSubmitted: (_) => _applyTextFilters(),
                    ),
                  ),
                  SizedBox(
                    width: 135,
                    child: TextField(
                      key: const Key('adminQuestionsExamYearFilter'),
                      controller: _examYear,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: l.examYear,
                        hintText: l.examYearHint,
                        suffixIcon: IconButton(
                          tooltip: l.search,
                          onPressed: _applyTextFilters,
                          icon: const Icon(Icons.search),
                        ),
                      ),
                      onSubmitted: (_) => _applyTextFilters(),
                    ),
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
                        8,
                        20,
                        20,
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
                        final item = _items[index];
                        final translation = preferredQuestionTranslation(
                          item,
                          languageCode,
                        );
                        final metadata = formatQuestionMetadataSummary(l, item);
                        final passage = item.groupId == null
                            ? null
                            : passageLookup[item.groupId!];
                        return Card(
                          child: ExpansionTile(
                            key: Key('admin-question-${item.id}'),
                            title: MathPreviewText(translation.questionText),
                            subtitle: Text(
                              '${_difficultyLabel(l, item.difficulty)} • '
                              '${_statusLabel(l, item.status)} • '
                              '${formatMarks(item.marks)} ${l.marks}'
                              '${metadata.isNotEmpty ? ' • $metadata' : ''}',
                            ),
                            trailing: Wrap(
                              children: [
                                IconButton(
                                  tooltip: l.edit,
                                  onPressed: () =>
                                      _edit(item, snapshot.requireData),
                                  icon: const Icon(Icons.edit_outlined),
                                ),
                                IconButton(
                                  tooltip: l.delete,
                                  onPressed: () => _delete(item),
                                  icon: const Icon(Icons.delete_outline),
                                ),
                              ],
                            ),
                            children: [
                              if (passage != null)
                                ListTile(
                                  leading: const Icon(Icons.menu_book_outlined),
                                  title: Text(
                                    '${l.passage}: ${preferredQuestionGroupTitle(passage, languageCode)}',
                                  ),
                                ),
                              if (item.imageMediaId != null)
                                Padding(
                                  padding: const EdgeInsetsDirectional.fromSTEB(
                                    16,
                                    4,
                                    16,
                                    8,
                                  ),
                                  child: Align(
                                    alignment: AlignmentDirectional.centerStart,
                                    child: AuthenticatedQuestionImage(
                                      mediaId: item.imageMediaId!,
                                    ),
                                  ),
                                ),
                              if (item.options.isNotEmpty)
                                for (final option in item.options)
                                  ListTile(
                                    title: MathPreviewText(
                                      '${formatOptionLetter(option.key, languageCode)}: '
                                      '${preferredOptionText(option, languageCode)}',
                                    ),
                                  ),
                              ListTile(
                                title: MathPreviewText(
                                  '${item.questionType == 'essay' ? l.modelAnswerRubric : l.correctAnswer}: '
                                  '${formatCorrectAnswer(l, item.questionType, item.correctAnswer, languageCode)}'
                                  '${item.questionType == 'numerical' && item.unit != null && item.unit!.isNotEmpty ? ' ${item.unit}' : ''}'
                                  '${item.questionType == 'numerical' && item.numericTolerance != null ? ' (${isolateLtr('±${item.numericTolerance}')})' : ''}',
                                ),
                              ),
                              ListTile(
                                title: MathPreviewText(
                                  '${l.explanation}: ${translation.explanation}',
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
            ),
          ],
        );
      },
    );
  }
}

final class _QuestionData {
  const _QuestionData({
    required this.gradeLevels,
    required this.subjects,
    required this.chapters,
    required this.lessons,
    required this.passages,
  });

  final List<AdminGradeLevelDto> gradeLevels;
  final List<AdminNamedItem> subjects;
  final List<AdminNamedItem> chapters;
  final List<AdminEducationalContent> lessons;
  final List<AdminQuestionGroupDto> passages;
}

final class _QuestionEditor extends StatefulWidget {
  const _QuestionEditor({required this.existing, required this.data});

  final AdminQuestionDto? existing;
  final _QuestionData data;

  @override
  State<_QuestionEditor> createState() => _QuestionEditorState();
}

final class _QuestionEditorState extends State<_QuestionEditor> {
  final _form = GlobalKey<FormState>();
  late String? _subjectId = widget.existing?.subjectId;
  late String? _chapterId = widget.existing?.chapterId;
  late String? _lessonId = widget.existing?.lessonId;
  late String? _groupId = widget.existing?.groupId;
  late String _difficulty = widget.existing?.difficulty ?? 'medium';
  late String _type = widget.existing?.questionType ?? 'multiple_choice';
  late String _status = widget.existing?.status ?? 'draft';
  late String? _cognitiveLevel = widget.existing?.cognitiveLevel;
  late String? _term = widget.existing?.term;
  late String? _imageMediaId = widget.existing?.imageMediaId;
  late Object? _answer = widget.existing?.correctAnswer ?? 'A';
  late final Set<String> _multiAnswers = _initialMultiAnswers(widget.existing);

  late final _englishQuestion = TextEditingController(
    text: findQuestionTranslation(widget.existing, 'en').questionText,
  );
  late final _arabicQuestion = TextEditingController(
    text: findQuestionTranslation(widget.existing, 'ar').questionText,
  );
  late final _englishExplanation = TextEditingController(
    text: findQuestionTranslation(widget.existing, 'en').explanation,
  );
  late final _arabicExplanation = TextEditingController(
    text: findQuestionTranslation(widget.existing, 'ar').explanation,
  );
  late final _marks = TextEditingController(
    text: formatMarks(widget.existing?.marks ?? 1),
  );
  late final _unit = TextEditingController(text: widget.existing?.unit ?? '');
  late final _numericTolerance = TextEditingController(
    text: widget.existing?.numericTolerance == null
        ? ''
        : '${widget.existing!.numericTolerance}',
  );
  late final _partialKeywords = TextEditingController(
    text: widget.existing?.partialCreditKeywords.join(', ') ?? '',
  );
  late final _sourceTag = TextEditingController(
    text: widget.existing?.sourceTag ?? '',
  );
  late final _examYear = TextEditingController(
    text: widget.existing?.examYear == null ? '' : '${widget.existing!.examYear}',
  );
  late final _answerText = TextEditingController(
    text:
        widget.existing?.questionType == 'short_answer' ||
            widget.existing?.questionType == 'numerical' ||
            widget.existing?.questionType == 'essay'
        ? '${widget.existing?.correctAnswer ?? ''}'
        : '',
  );
  late TextEditingController _activeMathTarget = _arabicQuestion;
  final _optionKeys = <String>[];
  final _optionEnglish = <TextEditingController>[];
  final _optionArabic = <TextEditingController>[];

  static Set<String> _initialMultiAnswers(AdminQuestionDto? existing) {
    if (existing?.questionType == 'multi_select' &&
        existing?.correctAnswer is List) {
      return (existing!.correctAnswer as List)
          .map((item) => item.toString().trim().toUpperCase())
          .toSet();
    }
    return <String>{'A'};
  }

  bool get _usesOptions =>
      _type == 'multiple_choice' || _type == 'multi_select';

  @override
  void initState() {
    super.initState();
    final options = widget.existing?.options ?? [];
    if (options.isEmpty) {
      _addOption();
      _addOption();
    } else {
      for (final option in options) {
        _optionKeys.add(option.key);
        _optionEnglish.add(
          TextEditingController(text: findOptionText(option, 'en')),
        );
        _optionArabic.add(
          TextEditingController(text: findOptionText(option, 'ar')),
        );
      }
    }
  }

  void _addOption() {
    _optionKeys.add(String.fromCharCode(65 + _optionKeys.length));
    _optionEnglish.add(TextEditingController());
    _optionArabic.add(TextEditingController());
  }

  void _removeOption() {
    if (_optionKeys.length <= 2) return;
    _optionEnglish.removeLast().dispose();
    _optionArabic.removeLast().dispose();
    final removed = _optionKeys.removeLast();
    if (!_optionKeys.contains(_answer)) _answer = _optionKeys.first;
    _multiAnswers.remove(removed);
    if (_multiAnswers.isEmpty) _multiAnswers.add(_optionKeys.first);
  }

  @override
  void dispose() {
    for (final controller in [
      _englishQuestion,
      _arabicQuestion,
      _englishExplanation,
      _arabicExplanation,
      _marks,
      _unit,
      _numericTolerance,
      _partialKeywords,
      _sourceTag,
      _examYear,
      _answerText,
      ..._optionEnglish,
      ..._optionArabic,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  void _save() {
    final l = AppLocalizations.of(context);
    if (!_form.currentState!.validate()) return;
    if (_subjectId == null) {
      _showValidation(l.requiredField);
      return;
    }
    final enQuestion = _englishQuestion.text.trim();
    final enExplanation = _englishExplanation.text.trim();
    final arQuestion = _arabicQuestion.text.trim();
    final arExplanation = _arabicExplanation.text.trim();
    final hasEn = enQuestion.isNotEmpty || enExplanation.isNotEmpty;
    final completeEn = enQuestion.isNotEmpty && enExplanation.isNotEmpty;
    final hasAr = arQuestion.isNotEmpty || arExplanation.isNotEmpty;
    final completeAr = arQuestion.isNotEmpty && arExplanation.isNotEmpty;
    if ((hasEn && !completeEn) || (hasAr && !completeAr)) {
      _showValidation(l.completeLanguagePairRequired);
      return;
    }
    if (!completeEn && !completeAr) {
      _showValidation(l.atLeastOneLanguageRequired);
      return;
    }

    final parsedMarks = double.tryParse(_marks.text.trim());
    if (parsedMarks == null ||
        !parsedMarks.isFinite ||
        parsedMarks <= 0 ||
        parsedMarks > 1000) {
      _showValidation(l.invalidNumber);
      return;
    }

    double? parsedTolerance;
    if (_type == 'numerical' && _numericTolerance.text.trim().isNotEmpty) {
      parsedTolerance = double.tryParse(_numericTolerance.text.trim());
      if (parsedTolerance == null ||
          !parsedTolerance.isFinite ||
          parsedTolerance < 0) {
        _showValidation(l.invalidNumber);
        return;
      }
    }

    int? parsedExamYear;
    if (_examYear.text.trim().isNotEmpty) {
      parsedExamYear = int.tryParse(_examYear.text.trim());
      if (parsedExamYear == null ||
          parsedExamYear < 1950 ||
          parsedExamYear > 2100) {
        _showValidation(l.invalidExamYear);
        return;
      }
    }

    Object answer;
    List<QuestionOptionInputDto> options = [];
    if (_usesOptions) {
      if ((completeEn &&
              _optionEnglish.any((item) => item.text.trim().isEmpty)) ||
          (completeAr &&
              _optionArabic.any((item) => item.text.trim().isEmpty))) {
        _showValidation(l.completeLanguagePairRequired);
        return;
      }
      if (_type == 'multiple_choice') {
        if (!_optionKeys.contains(_answer)) {
          _showValidation(l.requiredField);
          return;
        }
        answer = _answer as String;
      } else {
        final ordered = [
          for (final key in _optionKeys)
            if (_multiAnswers.contains(key)) key,
        ];
        if (ordered.isEmpty) {
          _showValidation(l.selectAtLeastOneOption);
          return;
        }
        answer = ordered;
      }
      options = [
        for (var index = 0; index < _optionKeys.length; index++)
          QuestionOptionInputDto(
            key: _optionKeys[index],
            translations: [
              if (completeEn)
                QuestionOptionTranslationInputDto(
                  locale: 'en',
                  text: _optionEnglish[index].text.trim(),
                ),
              if (completeAr)
                QuestionOptionTranslationInputDto(
                  locale: 'ar',
                  text: _optionArabic[index].text.trim(),
                ),
            ],
          ),
      ];
    } else if (_type == 'true_false') {
      answer = _answer == true;
    } else if (_type == 'numerical') {
      final numeric = num.tryParse(_answerText.text.trim());
      if (numeric == null || !numeric.isFinite) {
        _showValidation(l.invalidNumber);
        return;
      }
      answer = numeric;
    } else {
      if (_answerText.text.trim().isEmpty) {
        _showValidation(l.requiredField);
        return;
      }
      answer = _answerText.text.trim();
    }

    final trimmedSource = _sourceTag.text.trim();
    final trimmedUnit = _unit.text.trim();
    Navigator.pop(
      context,
      QuestionMutationInputDto(
        subjectId: _subjectId!,
        chapterId: _chapterId,
        lessonId: _lessonId,
        groupId: _groupId,
        difficulty: _difficulty,
        questionType: _type,
        translations: [
          if (completeEn)
            QuestionTranslationInputDto(
              locale: 'en',
              questionText: enQuestion,
              explanation: enExplanation,
            ),
          if (completeAr)
            QuestionTranslationInputDto(
              locale: 'ar',
              questionText: arQuestion,
              explanation: arExplanation,
            ),
        ],
        options: options,
        correctAnswer: answer,
        marks: parsedMarks,
        unit: _type == 'numerical' && trimmedUnit.isNotEmpty
            ? trimmedUnit
            : null,
        numericTolerance: _type == 'numerical' ? parsedTolerance : null,
        partialCreditKeywords: _type == 'short_answer' || _type == 'essay'
            ? _partialKeywords.text
                  .split(',')
                  .map((item) => item.trim())
                  .where((item) => item.isNotEmpty)
                  .toList()
            : const [],
        cognitiveLevel: _cognitiveLevel,
        sourceTag: trimmedSource.isEmpty ? null : trimmedSource,
        examYear: parsedExamYear,
        term: _term,
        imageMediaId: _imageMediaId,
        status: _status,
      ),
    );
  }

  void _showValidation(String message) => ScaffoldMessenger.of(
    context,
  ).showSnackBar(SnackBar(content: Text(message)));

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final languageCode = Localizations.localeOf(context).languageCode;
    final chapters = widget.data.chapters
        .where((item) => item.subjectId == _subjectId)
        .toList(growable: false);
    final validChapterId = chapters.any((c) => c.id == _chapterId)
        ? _chapterId
        : null;
    final lessons = widget.data.lessons
        .where(
          (item) =>
              item.subjectId == _subjectId &&
              (validChapterId == null || item.chapterId == validChapterId),
        )
        .toList(growable: false);
    final validLessonId = lessons.any((e) => e.id == _lessonId)
        ? _lessonId
        : null;
    final passages = widget.data.passages
        .where((item) => item.subjectId == _subjectId)
        .toList(growable: false);
    final validGroupId = passages.any((g) => g.id == _groupId)
        ? _groupId
        : null;

    return AlertDialog(
      title: Text(widget.existing == null ? l.addQuestion : l.editQuestion),
      content: SizedBox(
        width: 680,
        height: MediaQuery.sizeOf(context).height * .76,
        child: Form(
          key: _form,
          child: ListView(
            key: const Key('question-editor-list'),
            children: [
              DropdownButtonFormField<String>(
                isExpanded: true,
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
                onChanged: (value) => setState(() {
                  _subjectId = value;
                  _chapterId = null;
                  _lessonId = null;
                  _groupId = null;
                }),
              ),
              DropdownButtonFormField<String?>(
                key: ValueKey('chapter-$_subjectId'),
                isExpanded: true,
                initialValue: validChapterId,
                decoration: InputDecoration(labelText: l.chapter),
                items: [
                  DropdownMenuItem(value: null, child: Text(l.optional)),
                  for (final item in chapters)
                    DropdownMenuItem(
                      value: item.id,
                      child: Text(preferredNamedTitle(item, languageCode)),
                    ),
                ],
                onChanged: (value) => setState(() {
                  _chapterId = value;
                  _lessonId = null;
                }),
              ),
              DropdownButtonFormField<String?>(
                key: ValueKey('lesson-$_subjectId-$validChapterId'),
                isExpanded: true,
                initialValue: validLessonId,
                decoration: InputDecoration(labelText: l.lesson),
                items: [
                  DropdownMenuItem(value: null, child: Text(l.optional)),
                  for (final item in lessons)
                    DropdownMenuItem(
                      value: item.id,
                      child: Text(preferredContentTitle(item, languageCode)),
                    ),
                ],
                onChanged: (value) => setState(() => _lessonId = value),
              ),
              DropdownButtonFormField<String>(
                isExpanded: true,
                initialValue: _difficulty,
                decoration: InputDecoration(labelText: l.difficulty),
                items: [
                  DropdownMenuItem(value: 'easy', child: Text(l.easy)),
                  DropdownMenuItem(value: 'medium', child: Text(l.medium)),
                  DropdownMenuItem(value: 'hard', child: Text(l.hard)),
                ],
                onChanged: (value) => setState(() => _difficulty = value!),
              ),
              DropdownButtonFormField<String>(
                isExpanded: true,
                initialValue: _type,
                decoration: InputDecoration(labelText: l.questionType),
                items: [
                  for (final type in kQuestionTypes)
                    DropdownMenuItem(
                      value: type,
                      child: Text(questionTypeLabel(l, type)),
                    ),
                ],
                onChanged: (value) => setState(() {
                  _type = value!;
                  if (value == 'true_false') {
                    _answer = true;
                  } else if (value == 'multiple_choice') {
                    _answer = _optionKeys.first;
                  } else if (value == 'multi_select') {
                    if (_multiAnswers.isEmpty) {
                      _multiAnswers.add(_optionKeys.first);
                    }
                  }
                }),
              ),
              TextFormField(
                controller: _englishQuestion,
                onTap: () => _activeMathTarget = _englishQuestion,
                decoration: InputDecoration(labelText: l.englishQuestion),
                maxLines: 3,
              ),
              TextFormField(
                controller: _englishExplanation,
                onTap: () => _activeMathTarget = _englishExplanation,
                decoration: InputDecoration(labelText: l.englishExplanation),
                maxLines: 3,
              ),
              TextFormField(
                controller: _arabicQuestion,
                onTap: () => _activeMathTarget = _arabicQuestion,
                decoration: InputDecoration(labelText: l.arabicQuestion),
                maxLines: 3,
              ),
              TextFormField(
                controller: _arabicExplanation,
                onTap: () => _activeMathTarget = _arabicExplanation,
                decoration: InputDecoration(labelText: l.arabicExplanation),
                maxLines: 3,
              ),
              MathAuthoringHelper(
                targetController: () => _activeMathTarget,
                previewControllers: [
                  _arabicQuestion,
                  _englishQuestion,
                  _arabicExplanation,
                  _englishExplanation,
                ],
              ),
              AssessmentImagePickerField(
                label: l.questionImage,
                mediaId: _imageMediaId,
                onChanged: (id) => setState(() => _imageMediaId = id),
              ),
              if (_usesOptions) ...[
                for (var index = 0; index < _optionKeys.length; index++) ...[
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      '${l.option} ${formatOptionLetter(_optionKeys[index], languageCode)}',
                      style: Theme.of(context).textTheme.labelLarge,
                    ),
                  ),
                  TextFormField(
                    key: Key('question-option-en-$index'),
                    controller: _optionEnglish[index],
                    onTap: () => _activeMathTarget = _optionEnglish[index],
                    decoration: InputDecoration(labelText: l.englishOption),
                  ),
                  TextFormField(
                    controller: _optionArabic[index],
                    onTap: () => _activeMathTarget = _optionArabic[index],
                    decoration: InputDecoration(labelText: l.arabicOption),
                  ),
                ],
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [
                    OutlinedButton(
                      onPressed: _optionKeys.length < 10
                          ? () => setState(_addOption)
                          : null,
                      child: Text(l.addOption),
                    ),
                    OutlinedButton(
                      onPressed: _optionKeys.length > 2
                          ? () => setState(_removeOption)
                          : null,
                      child: Text(l.removeOption),
                    ),
                  ],
                ),
                if (_type == 'multiple_choice')
                  DropdownButtonFormField<String>(
                    key: ValueKey('mc-${_optionKeys.join()}'),
                    initialValue: _optionKeys.contains(_answer)
                        ? _answer as String
                        : _optionKeys.first,
                    decoration: InputDecoration(labelText: l.correctAnswer),
                    items: [
                      for (final key in _optionKeys)
                        DropdownMenuItem(
                          value: key,
                          child: Text(formatOptionLetter(key, languageCode)),
                        ),
                    ],
                    onChanged: (value) => setState(() => _answer = value),
                  )
                else ...[
                  const SizedBox(height: 10),
                  Text(
                    '${l.correctAnswer} — ${l.multiSelectAnswerHint}',
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      for (final key in _optionKeys)
                        FilterChip(
                          label: Text(formatOptionLetter(key, languageCode)),
                          selected: _multiAnswers.contains(key),
                          onSelected: (selected) => setState(() {
                            if (selected) {
                              _multiAnswers.add(key);
                            } else {
                              _multiAnswers.remove(key);
                            }
                          }),
                        ),
                    ],
                  ),
                ],
              ] else if (_type == 'true_false')
                DropdownButtonFormField<bool>(
                  initialValue: _answer is bool ? _answer as bool : true,
                  decoration: InputDecoration(labelText: l.correctAnswer),
                  items: [
                    DropdownMenuItem(value: true, child: Text(l.trueAnswer)),
                    DropdownMenuItem(value: false, child: Text(l.falseAnswer)),
                  ],
                  onChanged: (value) => setState(() => _answer = value),
                )
              else
                _requiredField(
                  _answerText,
                  _type == 'essay' ? l.modelAnswerRubric : l.correctAnswer,
                  l,
                  maxLines: _type == 'essay' ? 4 : 1,
                ),
              if (_type == 'numerical') ...[
                TextFormField(
                  controller: _unit,
                  decoration: InputDecoration(
                    labelText: l.numericalUnitOptional,
                  ),
                  maxLength: 32,
                ),
                TextFormField(
                  controller: _numericTolerance,
                  decoration: InputDecoration(
                    labelText: l.numericToleranceOptional,
                  ),
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) return null;
                    final parsed = double.tryParse(value.trim());
                    return parsed == null || !parsed.isFinite || parsed < 0
                        ? l.invalidNumber
                        : null;
                  },
                ),
              ],
              if (_type == 'short_answer' || _type == 'essay')
                TextFormField(
                  controller: _partialKeywords,
                  decoration: InputDecoration(
                    labelText: l.partialCreditKeywordsOptional,
                  ),
                  maxLines: 2,
                ),
              TextFormField(
                controller: _marks,
                decoration: InputDecoration(labelText: l.marks),
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                validator: (value) {
                  final number = double.tryParse((value ?? '').trim());
                  return number == null ||
                          !number.isFinite ||
                          number <= 0 ||
                          number > 1000
                      ? l.invalidNumber
                      : null;
                },
              ),
              const Divider(height: 24),
              DropdownButtonFormField<String?>(
                key: ValueKey('passage-$_subjectId'),
                isExpanded: true,
                initialValue: validGroupId,
                decoration: InputDecoration(labelText: l.passage),
                items: [
                  DropdownMenuItem(value: null, child: Text(l.noPassage)),
                  for (final group in passages)
                    DropdownMenuItem(
                      value: group.id,
                      child: Text(
                        preferredQuestionGroupTitle(group, languageCode),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
                onChanged: (value) => setState(() => _groupId = value),
              ),
              DropdownButtonFormField<String?>(
                isExpanded: true,
                initialValue: _cognitiveLevel,
                decoration: InputDecoration(labelText: l.cognitiveLevel),
                items: [
                  DropdownMenuItem(value: null, child: Text(l.optional)),
                  for (final level in kCognitiveLevels)
                    DropdownMenuItem(
                      value: level,
                      child: Text(cognitiveLevelLabel(l, level)),
                    ),
                ],
                onChanged: (value) => setState(() => _cognitiveLevel = value),
              ),
              DropdownButtonFormField<String?>(
                isExpanded: true,
                initialValue: _term,
                decoration: InputDecoration(labelText: l.term),
                items: [
                  DropdownMenuItem(value: null, child: Text(l.optional)),
                  for (final term in kEgyptianTerms)
                    DropdownMenuItem(
                      value: term,
                      child: Text(termLabel(l, term)),
                    ),
                ],
                onChanged: (value) => setState(() => _term = value),
              ),
              TextFormField(
                controller: _sourceTag,
                decoration: InputDecoration(
                  labelText: l.sourceTag,
                  hintText: l.sourceTagHint,
                ),
                maxLength: 120,
              ),
              TextFormField(
                controller: _examYear,
                decoration: InputDecoration(
                  labelText: l.examYear,
                  hintText: l.examYearHint,
                ),
                keyboardType: TextInputType.number,
                validator: (value) {
                  if (value == null || value.trim().isEmpty) return null;
                  final year = int.tryParse(value.trim());
                  return year == null || year < 1950 || year > 2100
                      ? l.invalidExamYear
                      : null;
                },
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

String _difficultyLabel(AppLocalizations l, String value) => switch (value) {
  'easy' => l.easy,
  'hard' => l.hard,
  _ => l.medium,
};

String _statusLabel(AppLocalizations l, String value) => switch (value) {
  'published' => l.published,
  'archived' => l.archived,
  _ => l.draft,
};

TextFormField _requiredField(
  TextEditingController controller,
  String label,
  AppLocalizations l, {
  int maxLines = 1,
  Key? key,
}) => TextFormField(
  key: key,
  controller: controller,
  decoration: InputDecoration(labelText: label),
  maxLines: maxLines,
  validator: (value) =>
      value == null || value.trim().isEmpty ? l.requiredField : null,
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
