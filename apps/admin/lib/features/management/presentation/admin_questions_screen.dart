import 'package:api_client/api_client.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:student_admin/features/content/presentation/admin_content_controller.dart';
import 'package:student_admin/features/management/presentation/admin_operations_controller.dart';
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
  late Future<_QuestionData> _future;
  final _items = <AdminQuestionDto>[];
  String? _cursor;
  String? _subjectId;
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
    super.dispose();
  }

  Future<_QuestionData> _load() async {
    final content = ref.read(adminContentRepositoryProvider);
    final results = await Future.wait<Object>([
      ref
          .read(adminOperationsRepositoryProvider)
          .questions(
            query: _search.text,
            subjectId: _subjectId,
            difficulty: _difficulty,
            status: _status,
          ),
      content.subjects(),
      content.chapters(),
      content.content(kind: 'lesson'),
    ]);
    final page = results[0] as AdminQuestionPageDto;
    _items
      ..clear()
      ..addAll(page.items);
    _cursor = page.nextCursor;
    return _QuestionData(
      subjects: (results[1] as AdminNamedItemPage).items,
      chapters: (results[2] as AdminNamedItemPage).items,
      lessons: (results[3] as AdminContentPage).items,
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
            subjectId: _subjectId,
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
    return FutureBuilder<_QuestionData>(
      future: _future,
      builder: (context, snapshot) => Column(
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(20, 20, 20, 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    l.questions,
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                ),
                FilledButton.icon(
                  onPressed: snapshot.hasData
                      ? () => _edit(null, snapshot.requireData)
                      : null,
                  icon: const Icon(Icons.add),
                  label: Text(l.add),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(20, 8, 20, 8),
            child: Wrap(
              spacing: 10,
              runSpacing: 8,
              children: [
                SizedBox(
                  width: 260,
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
                SizedBox(
                  width: 180,
                  child: DropdownButtonFormField<String?>(
                    isExpanded: true,
                    initialValue: _subjectId,
                    decoration: InputDecoration(labelText: l.subject),
                    items: [
                      DropdownMenuItem(value: null, child: Text(l.allSubjects)),
                      if (snapshot.hasData)
                        for (final item in snapshot.requireData.subjects)
                          DropdownMenuItem(
                            value: item.id,
                            child: Text(_name(item)),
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
                    initialValue: _difficulty,
                    decoration: InputDecoration(labelText: l.difficulty),
                    items: [
                      DropdownMenuItem(
                        value: null,
                        child: Text(l.allDifficulties),
                      ),
                      DropdownMenuItem(value: 'easy', child: Text(l.easy)),
                      DropdownMenuItem(value: 'medium', child: Text(l.medium)),
                      DropdownMenuItem(value: 'hard', child: Text(l.hard)),
                    ],
                    onChanged: (value) {
                      _difficulty = value;
                      _refresh();
                    },
                  ),
                ),
                SizedBox(
                  width: 150,
                  child: DropdownButtonFormField<String?>(
                    isExpanded: true,
                    initialValue: _status,
                    decoration: InputDecoration(labelText: l.status),
                    items: [
                      DropdownMenuItem(value: null, child: Text(l.allStatuses)),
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
              ],
            ),
          ),
          Expanded(
            child: snapshot.connectionState != ConnectionState.done
                ? Center(
                    child: CircularProgressIndicator(semanticsLabel: l.loading),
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
                      final translation = _questionTranslation(item, 'en');
                      return Card(
                        child: ExpansionTile(
                          key: Key('admin-question-${item.id}'),
                          title: Text(translation.questionText),
                          subtitle: Text(
                            '${_difficultyLabel(l, item.difficulty)} • '
                            '${_statusLabel(l, item.status)} • ${item.marks} ${l.marks}',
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
                            if (item.options.isNotEmpty)
                              for (final option in item.options)
                                ListTile(
                                  title: Text(
                                    '${option.key}: '
                                    '${_optionText(option, 'en')}',
                                  ),
                                ),
                            ListTile(
                              title: Text(
                                '${l.correctAnswer}: ${item.correctAnswer}',
                              ),
                            ),
                            ListTile(
                              title: Text(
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
      ),
    );
  }
}

final class _QuestionData {
  const _QuestionData({
    required this.subjects,
    required this.chapters,
    required this.lessons,
  });

  final List<AdminNamedItem> subjects;
  final List<AdminNamedItem> chapters;
  final List<AdminEducationalContent> lessons;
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
  late String _difficulty = widget.existing?.difficulty ?? 'medium';
  late String _type = widget.existing?.questionType ?? 'multiple_choice';
  late String _status = widget.existing?.status ?? 'draft';
  late Object? _answer = widget.existing?.correctAnswer ?? 'A';
  late final _englishQuestion = TextEditingController(
    text: _questionTranslation(widget.existing, 'en').questionText,
  );
  late final _arabicQuestion = TextEditingController(
    text: _questionTranslation(widget.existing, 'ar').questionText,
  );
  late final _englishExplanation = TextEditingController(
    text: _questionTranslation(widget.existing, 'en').explanation,
  );
  late final _arabicExplanation = TextEditingController(
    text: _questionTranslation(widget.existing, 'ar').explanation,
  );
  late final _marks = TextEditingController(
    text: '${widget.existing?.marks ?? 1}',
  );
  late final _unit = TextEditingController(text: widget.existing?.unit ?? '');
  late final _partialKeywords = TextEditingController(
    text: widget.existing?.partialCreditKeywords.join(', ') ?? '',
  );
  late final _answerText = TextEditingController(
    text:
        widget.existing?.questionType == 'short_answer' ||
            widget.existing?.questionType == 'numerical'
        ? '${widget.existing?.correctAnswer ?? ''}'
        : '',
  );
  final _optionKeys = <String>[];
  final _optionEnglish = <TextEditingController>[];
  final _optionArabic = <TextEditingController>[];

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
          TextEditingController(text: _optionText(option, 'en')),
        );
        _optionArabic.add(
          TextEditingController(text: _optionText(option, 'ar')),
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
    _optionKeys.removeLast();
    if (!_optionKeys.contains(_answer)) _answer = _optionKeys.first;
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
      _partialKeywords,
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
    if (_subjectId == null ||
        (_arabicQuestion.text.trim().isEmpty !=
            _arabicExplanation.text.trim().isEmpty)) {
      _showValidation(l.requiredField);
      return;
    }
    Object answer;
    List<QuestionOptionInputDto> options = [];
    if (_type == 'multiple_choice') {
      if (_optionEnglish.any((item) => item.text.trim().isEmpty) ||
          !_optionKeys.contains(_answer) ||
          (_arabicQuestion.text.trim().isNotEmpty &&
              _optionArabic.any((item) => item.text.trim().isEmpty))) {
        _showValidation(l.requiredField);
        return;
      }
      answer = _answer as String;
      options = [
        for (var index = 0; index < _optionKeys.length; index++)
          QuestionOptionInputDto(
            key: _optionKeys[index],
            translations: [
              QuestionOptionTranslationInputDto(
                locale: 'en',
                text: _optionEnglish[index].text.trim(),
              ),
              if (_arabicQuestion.text.trim().isNotEmpty)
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
    Navigator.pop(
      context,
      QuestionMutationInputDto(
        subjectId: _subjectId!,
        chapterId: _chapterId,
        lessonId: _lessonId,
        difficulty: _difficulty,
        questionType: _type,
        translations: [
          QuestionTranslationInputDto(
            locale: 'en',
            questionText: _englishQuestion.text.trim(),
            explanation: _englishExplanation.text.trim(),
          ),
          if (_arabicQuestion.text.trim().isNotEmpty)
            QuestionTranslationInputDto(
              locale: 'ar',
              questionText: _arabicQuestion.text.trim(),
              explanation: _arabicExplanation.text.trim(),
            ),
        ],
        options: options,
        correctAnswer: answer,
        marks: int.parse(_marks.text),
        unit: _type == 'numerical' ? _unit.text.trim() : null,
        partialCreditKeywords: _type == 'short_answer'
            ? _partialKeywords.text
                  .split(',')
                  .map((item) => item.trim())
                  .where((item) => item.isNotEmpty)
                  .toList()
            : const [],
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
    final chapters = widget.data.chapters
        .where((item) => item.subjectId == _subjectId)
        .toList();
    final lessons = widget.data.lessons
        .where((item) => item.subjectId == _subjectId)
        .toList();
    return AlertDialog(
      title: Text(widget.existing == null ? l.addQuestion : l.editQuestion),
      content: SizedBox(
        width: 640,
        height: MediaQuery.sizeOf(context).height * .7,
        child: Form(
          key: _form,
          child: ListView(
            key: const Key('question-editor-list'),
            children: [
              DropdownButtonFormField<String>(
                initialValue: _subjectId,
                decoration: InputDecoration(labelText: l.subject),
                items: [
                  for (final item in widget.data.subjects)
                    DropdownMenuItem(value: item.id, child: Text(_name(item))),
                ],
                validator: (value) => value == null ? l.requiredField : null,
                onChanged: (value) => setState(() {
                  _subjectId = value;
                  _chapterId = null;
                  _lessonId = null;
                }),
              ),
              DropdownButtonFormField<String?>(
                key: ValueKey('chapter-$_subjectId'),
                initialValue: _chapterId,
                decoration: InputDecoration(labelText: l.chapter),
                items: [
                  DropdownMenuItem(value: null, child: Text(l.optional)),
                  for (final item in chapters)
                    DropdownMenuItem(value: item.id, child: Text(_name(item))),
                ],
                onChanged: (value) => setState(() => _chapterId = value),
              ),
              DropdownButtonFormField<String?>(
                key: ValueKey('lesson-$_subjectId'),
                initialValue: _lessonId,
                decoration: InputDecoration(labelText: l.lesson),
                items: [
                  DropdownMenuItem(value: null, child: Text(l.optional)),
                  for (final item in lessons)
                    DropdownMenuItem(
                      value: item.id,
                      child: Text(_contentTitle(item)),
                    ),
                ],
                onChanged: (value) => setState(() => _lessonId = value),
              ),
              DropdownButtonFormField<String>(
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
                initialValue: _type,
                decoration: InputDecoration(labelText: l.questionType),
                items: [
                  DropdownMenuItem(
                    value: 'multiple_choice',
                    child: Text(l.multipleChoice),
                  ),
                  DropdownMenuItem(
                    value: 'true_false',
                    child: Text(l.trueFalse),
                  ),
                  DropdownMenuItem(
                    value: 'numerical',
                    child: Text(l.numerical),
                  ),
                  DropdownMenuItem(
                    value: 'short_answer',
                    child: Text(l.shortAnswer),
                  ),
                ],
                onChanged: (value) => setState(() {
                  _type = value!;
                  _answer = value == 'true_false' ? true : _optionKeys.first;
                }),
              ),
              _requiredField(
                _englishQuestion,
                l.englishQuestion,
                l,
                maxLines: 3,
              ),
              _requiredField(
                _englishExplanation,
                l.englishExplanation,
                l,
                maxLines: 3,
              ),
              TextFormField(
                controller: _arabicQuestion,
                decoration: InputDecoration(labelText: l.arabicQuestion),
                maxLines: 3,
              ),
              TextFormField(
                controller: _arabicExplanation,
                decoration: InputDecoration(labelText: l.arabicExplanation),
                maxLines: 3,
              ),
              if (_type == 'multiple_choice') ...[
                for (var index = 0; index < _optionKeys.length; index++) ...[
                  Text('${l.option} ${_optionKeys[index]}'),
                  _requiredField(
                    _optionEnglish[index],
                    l.englishOption,
                    l,
                    key: Key('question-option-en-$index'),
                  ),
                  TextFormField(
                    controller: _optionArabic[index],
                    decoration: InputDecoration(labelText: l.arabicOption),
                  ),
                ],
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
                DropdownButtonFormField<String>(
                  key: ValueKey(_optionKeys.join()),
                  initialValue: _optionKeys.contains(_answer)
                      ? _answer as String
                      : _optionKeys.first,
                  decoration: InputDecoration(labelText: l.correctAnswer),
                  items: [
                    for (final key in _optionKeys)
                      DropdownMenuItem(value: key, child: Text(key)),
                  ],
                  onChanged: (value) => setState(() => _answer = value),
                ),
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
                _requiredField(_answerText, l.correctAnswer, l),
              if (_type == 'numerical')
                TextFormField(
                  controller: _unit,
                  decoration: InputDecoration(
                    labelText: l.numericalUnitOptional,
                  ),
                  maxLength: 32,
                ),
              if (_type == 'short_answer')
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
                keyboardType: TextInputType.number,
                validator: (value) {
                  final number = int.tryParse(value ?? '');
                  return number == null || number < 1 || number > 1000
                      ? l.invalidNumber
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

QuestionTranslationDto _questionTranslation(
  AdminQuestionDto? item,
  String locale,
) {
  if (item == null) {
    return QuestionTranslationDto(
      locale: locale,
      questionText: '',
      explanation: '',
    );
  }
  for (final translation in item.translations) {
    if (translation.locale == locale) return translation;
  }
  return QuestionTranslationDto(
    locale: locale,
    questionText: '',
    explanation: '',
  );
}

String _optionText(AdminQuestionOptionDto item, String locale) {
  for (final translation in item.translations) {
    if (translation.locale == locale) return translation.text;
  }
  return '';
}

String _name(AdminNamedItem item) {
  for (final translation in item.translations) {
    if (translation.locale == 'en') return translation.name;
  }
  return item.translations.first.name;
}

String _contentTitle(AdminEducationalContent item) {
  for (final translation in item.translations) {
    if (translation.locale == 'en') return translation.title;
  }
  return item.translations.first.title;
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
