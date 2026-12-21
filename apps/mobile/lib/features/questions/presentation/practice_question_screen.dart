import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:student_mobile/features/auth/presentation/auth_controller.dart';
import 'package:student_mobile/features/calculator/presentation/calculator_screen.dart';
import 'package:student_mobile/features/catalog/domain/catalog_entities.dart';
import 'package:student_mobile/features/catalog/presentation/catalog_controller.dart';
import 'package:student_mobile/features/questions/domain/question_entities.dart';
import 'package:student_mobile/features/questions/presentation/question_bank_controller.dart';
import 'package:student_mobile/features/workspace/presentation/workspace_providers.dart';
import 'package:student_mobile/l10n/generated/app_localizations.dart';
import 'package:study_design_system/design_system.dart';

final class PracticeQuestionScreen extends ConsumerStatefulWidget {
  const PracticeQuestionScreen(
      {super.key, required this.initialQuestionId, this.initialQuestion});

  final String initialQuestionId;
  final PracticeQuestion? initialQuestion;

  @override
  ConsumerState<PracticeQuestionScreen> createState() =>
      _PracticeQuestionScreenState();
}

final class _PracticeQuestionScreenState
    extends ConsumerState<PracticeQuestionScreen> {
  final _answerController = TextEditingController();
  String? _questionId;
  Object? _choice;
  PracticeResult? _result;
  String? _error;
  bool _submitting = false;
  bool _saving = false;
  bool _loadingNext = false;

  @override
  void initState() {
    super.initState();
    _questionId = widget.initialQuestionId;
  }

  @override
  void dispose() {
    _answerController.dispose();
    super.dispose();
  }

  void _reset(String? id) {
    FocusManager.instance.primaryFocus?.unfocus();
    _answerController.clear();
    setState(() {
      _questionId = id;
      _choice = null;
      _result = null;
      _error = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(questionBankControllerProvider);
    final subjects =
        ref.watch(subjectsProvider).valueOrNull ?? const <CatalogNamedItem>[];
    final chapters = state.subjectId == null
        ? const <CatalogNamedItem>[]
        : ref.watch(chaptersProvider(state.subjectId!)).valueOrNull ??
            const <CatalogNamedItem>[];
    final selectedIndex =
        state.questions.indexWhere((item) => item.id == _questionId);
    final index = selectedIndex < 0 ? 0 : selectedIndex;
    final showingSaved = selectedIndex < 0 &&
        widget.initialQuestion != null &&
        widget.initialQuestion!.id == _questionId;
    final question = showingSaved
        ? widget.initialQuestion
        : state.questions.isEmpty
            ? null
            : state.questions[index];
    final knownTotal = !showingSaved &&
        !state.loading &&
        state.nextCursor == null &&
        state.questions.isNotEmpty;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final scheme = Theme.of(context).colorScheme;
    final currentType = state.type ?? question?.type;
    final canAdvance = question != null &&
        (index + 1 < state.questions.length || state.nextCursor != null);

    return Scaffold(
      backgroundColor: dark ? StudyColors.darkNavy : StudyColors.lightCanvas,
      resizeToAvoidBottomInset: true,
      appBar: AppBar(
        title: Text(l10n.questionBankTitle,
            style: const TextStyle(fontWeight: FontWeight.w800)),
        actions: [
          if (question != null && knownTotal)
            Center(
              child: Padding(
                padding: const EdgeInsetsDirectional.only(end: 12),
                child: Text(
                  l10n.practicePositionCompact(
                      index + 1, state.questions.length),
                  key: const Key('practiceQuestionCounter'),
                ),
              ),
            ),
          if (question?.type == QuestionType.numerical)
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 8),
              child: FilledButton.tonalIcon(
                key: const Key('practiceCalculator'),
                onPressed: _openCalculator,
                icon: const Icon(Icons.calculate_outlined, size: 19),
                label: Text(l10n.practiceCalculator),
              ),
            ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Column(children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsetsDirectional.fromSTEB(18, 10, 18, 8),
            child: Row(children: [
              _FilterPopup(
                key: const Key('practiceSubjectFilter'),
                label: subjects
                        .where((item) => item.id == state.subjectId)
                        .map((item) => item.name)
                        .firstOrNull ??
                    l10n.filterBySubject,
                values: [
                  ('', l10n.quizAllSubjects),
                  for (final item in subjects) (item.id, item.name)
                ],
                onSelected: (id) async {
                  _reset(null);
                  await ref
                      .read(questionBankControllerProvider.notifier)
                      .selectSubject(id.isEmpty ? null : id);
                },
              ),
              if (state.subjectId != null) ...[
                const SizedBox(width: 8),
                _FilterPopup(
                  key: const Key('practiceChapterFilter'),
                  label: chapters
                          .where((item) => item.id == state.chapterId)
                          .map((item) => item.name)
                          .firstOrNull ??
                      l10n.filterByChapter,
                  values: [
                    ('', l10n.quizAllSubjects),
                    for (final item in chapters) (item.id, item.name)
                  ],
                  onSelected: (id) async {
                    _reset(null);
                    await ref
                        .read(questionBankControllerProvider.notifier)
                        .selectChapter(id.isEmpty ? null : id);
                  },
                ),
              ],
              const SizedBox(width: 8),
              _FilterPopup(
                key: const Key('practiceDifficultyFilter'),
                label: switch (state.difficulty) {
                  QuestionDifficulty.easy => l10n.difficultyEasy,
                  QuestionDifficulty.medium => l10n.difficultyMedium,
                  QuestionDifficulty.hard => l10n.difficultyHard,
                  null => l10n.filterByDifficulty,
                },
                values: [
                  ('', l10n.allDifficulties),
                  ('easy', l10n.difficultyEasy),
                  ('medium', l10n.difficultyMedium),
                  ('hard', l10n.difficultyHard),
                ],
                onSelected: (value) async {
                  _reset(null);
                  await ref
                      .read(questionBankControllerProvider.notifier)
                      .selectDifficulty(value.isEmpty
                          ? null
                          : QuestionDifficulty.values
                              .firstWhere((item) => item.apiValue == value));
                },
              ),
            ]),
          ),
          SizedBox(
              height: 55,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsetsDirectional.symmetric(horizontal: 18),
                children: [
                  for (final type in QuestionType.values)
                    _TypeTab(
                      type: type,
                      selected: currentType == type,
                      label: _typeLabel(l10n, type),
                      onTap: () async {
                        _reset(null);
                        await ref
                            .read(questionBankControllerProvider.notifier)
                            .selectType(type);
                      },
                    ),
                ],
              )),
          const Divider(height: 1),
          Expanded(
              child: state.loading && state.questions.isEmpty
                  ? const Center(child: CircularProgressIndicator())
                  : state.error && state.questions.isEmpty
                      ? _StateMessage(
                          message: l10n.questionBankLoadFailed,
                          action: l10n.retry,
                          onRetry: ref
                              .read(questionBankControllerProvider.notifier)
                              .load)
                      : question == null
                          ? _StateMessage(message: l10n.noQuestionsMatch)
                          : SingleChildScrollView(
                              key: const Key('practiceScroll'),
                              padding: const EdgeInsetsDirectional.fromSTEB(
                                  20, 20, 20, 20),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  if (_result != null) ...[
                                    Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          Text(knownTotal
                                              ? l10n.practiceQuestionOf(
                                                  index + 1,
                                                  state.questions.length)
                                              : l10n.practiceQuestionNumber(
                                                  index + 1)),
                                          if (knownTotal)
                                            Text(
                                                '${((index + 1) / state.questions.length * 100).round()}%'),
                                        ]),
                                    if (knownTotal) ...[
                                      const SizedBox(height: 8),
                                      LinearProgressIndicator(
                                        value: (index + 1) /
                                            state.questions.length,
                                        color: StudyColors.skyBlue,
                                        backgroundColor: StudyColors.softBlue,
                                      ),
                                    ],
                                    const SizedBox(height: 18),
                                  ],
                                  _QuestionEntry(
                                    question: question,
                                    position: index + 1,
                                    total: knownTotal
                                        ? state.questions.length
                                        : null,
                                    choice: _choice,
                                    result: _result,
                                    answerController: _answerController,
                                    onChoice: (value) =>
                                        setState(() => _choice = value),
                                    onTextChanged: (_) => setState(() {}),
                                  ),
                                  if (_result != null) ...[
                                    const SizedBox(height: 18),
                                    _GradedAnswer(
                                      question: question,
                                      submittedAnswer:
                                          _submittedValue(question),
                                      result: _result!,
                                    ),
                                  ],
                                  if (_error != null) ...[
                                    const SizedBox(height: 14),
                                    Text(_error!,
                                        style: TextStyle(color: scheme.error)),
                                    TextButton(
                                        onPressed: _submitting
                                            ? null
                                            : () => _submit(question),
                                        child: Text(l10n.retry)),
                                  ],
                                ],
                              ),
                            )),
        ]),
      ),
      bottomNavigationBar: question == null
          ? null
          : SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(20, 10, 20, 14),
                child: _result == null
                    ? SizedBox(
                        height: 54,
                        child: FilledButton(
                          key: const Key('submitQuestionAnswer'),
                          onPressed: _submitting || !_answerValid(question)
                              ? null
                              : () => _submit(question),
                          style: FilledButton.styleFrom(
                            backgroundColor:
                                dark ? StudyColors.cyan : StudyColors.turquoise,
                            foregroundColor:
                                dark ? StudyColors.darkNavy : Colors.white,
                          ),
                          child: _submitting
                              ? const SizedBox.square(
                                  dimension: 20,
                                  child:
                                      CircularProgressIndicator(strokeWidth: 2))
                              : Text(l10n.practiceSubmitToCheck),
                        ))
                    : Row(children: [
                        Expanded(
                            child: OutlinedButton.icon(
                          key: const Key('practiceSaveForReview'),
                          onPressed: _saving ? null : () => _save(question),
                          icon: const Icon(Icons.bookmark_add_outlined),
                          label: Text(l10n.practiceSaveForReview),
                        )),
                        const SizedBox(width: 10),
                        Expanded(
                            child: FilledButton(
                          key: const Key('practiceNextQuestion'),
                          onPressed: canAdvance && !_loadingNext
                              ? () => _next(index)
                              : null,
                          style: FilledButton.styleFrom(
                            backgroundColor:
                                dark ? StudyColors.cyan : StudyColors.turquoise,
                            foregroundColor:
                                dark ? StudyColors.darkNavy : Colors.white,
                          ),
                          child: Text(l10n.practiceNextQuestion),
                        )),
                      ]),
              ),
            ),
    );
  }

  bool _answerValid(PracticeQuestion question) {
    if (question.type == QuestionType.multipleChoice) return _choice is String;
    if (question.type == QuestionType.trueFalse) return _choice is bool;
    final text = _answerController.text.trim();
    if (text.isEmpty) return false;
    return question.type != QuestionType.numerical ||
        num.tryParse(_normalizeDigits(text)) != null;
  }

  Object? _submittedValue(PracticeQuestion question) {
    if (question.type == QuestionType.multipleChoice ||
        question.type == QuestionType.trueFalse) {
      return _choice;
    }
    final text = _answerController.text.trim();
    if (question.type == QuestionType.numerical) {
      return num.tryParse(_normalizeDigits(text));
    }
    return text;
  }

  Future<void> _submit(PracticeQuestion question) async {
    final answer = _submittedValue(question);
    if (answer == null) return;
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      final result = await ref.read(questionRepositoryProvider).submitAnswer(
            question: question,
            answer: answer,
            locale: ref.read(contentLocaleProvider),
          );
      final activeQuestions =
          ref.read(questionBankControllerProvider).questions;
      final visibleId = _questionId ?? activeQuestions.firstOrNull?.id;
      if (mounted && question.id == visibleId) {
        FocusManager.instance.primaryFocus?.unfocus();
        setState(() => _result = result);
      }
    } on Object {
      if (mounted) {
        setState(
            () => _error = AppLocalizations.of(context).answerSubmissionFailed);
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _save(PracticeQuestion question) async {
    setState(() => _saving = true);
    try {
      await ref.read(workspaceRepositoryProvider).saveQuestion(question.id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(AppLocalizations.of(context).workspaceSavedQuestion),
        ));
      }
    } on Object {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(AppLocalizations.of(context).workspaceActionFailed),
        ));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _next(int index) async {
    var items = ref.read(questionBankControllerProvider).questions;
    if (index + 1 >= items.length) {
      setState(() => _loadingNext = true);
      await ref.read(questionBankControllerProvider.notifier).loadMore();
      if (!mounted) return;
      setState(() => _loadingNext = false);
      items = ref.read(questionBankControllerProvider).questions;
    }
    if (index + 1 < items.length) _reset(items[index + 1].id);
  }

  Future<void> _openCalculator() async {
    final userId = ref.read(authControllerProvider).value?.id;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheetContext) => SizedBox(
        height: MediaQuery.sizeOf(sheetContext).height * .91,
        child: CalculatorScreen(userId: userId),
      ),
    );
  }
}

final class _FilterPopup extends StatelessWidget {
  const _FilterPopup(
      {super.key,
      required this.label,
      required this.values,
      required this.onSelected});
  final String label;
  final List<(String, String)> values;
  final ValueChanged<String> onSelected;
  @override
  Widget build(BuildContext context) => PopupMenuButton<String>(
        onSelected: onSelected,
        itemBuilder: (_) => [
          for (final (value, title) in values)
            PopupMenuItem(value: value, child: Text(title))
        ],
        child: Chip(
            label: Text(label),
            avatar: const Icon(Icons.arrow_drop_down, size: 18)),
      );
}

final class _TypeTab extends StatelessWidget {
  const _TypeTab(
      {required this.type,
      required this.selected,
      required this.label,
      required this.onTap});
  final QuestionType type;
  final bool selected;
  final String label;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => InkWell(
        key: Key('practiceType-${type.apiValue}'),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsetsDirectional.symmetric(horizontal: 14),
          margin: const EdgeInsetsDirectional.only(end: 7),
          decoration: BoxDecoration(
              border: Border(
                  bottom: BorderSide(
                      color: selected ? StudyColors.cyan : Colors.transparent,
                      width: 3))),
          alignment: Alignment.center,
          child: Text(label,
              style: TextStyle(
                color: selected
                    ? StudyColors.skyBlue
                    : Theme.of(context).colorScheme.onSurfaceVariant,
                fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
              )),
        ),
      );
}

final class _QuestionEntry extends StatelessWidget {
  const _QuestionEntry(
      {required this.question,
      required this.position,
      required this.total,
      required this.choice,
      required this.result,
      required this.answerController,
      required this.onChoice,
      required this.onTextChanged});
  final PracticeQuestion question;
  final int position;
  final int? total;
  final Object? choice;
  final PracticeResult? result;
  final TextEditingController answerController;
  final ValueChanged<Object> onChoice;
  final ValueChanged<String> onTextChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsetsDirectional.all(18),
      decoration: BoxDecoration(
        color: dark ? StudyColors.darkSurface : Colors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: dark
            ? null
            : [
                BoxShadow(
                    color: StudyColors.darkNavy.withValues(alpha: .11),
                    blurRadius: 16,
                    offset: const Offset(0, 8))
              ],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Align(
            alignment: AlignmentDirectional.centerStart,
            child: Container(
              padding: const EdgeInsetsDirectional.symmetric(
                  horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                  color: dark ? StudyColors.darkNavy : StudyColors.softBlue,
                  borderRadius: BorderRadius.circular(9)),
              child: Text(
                  total == null
                      ? l10n.practiceQuestionNumber(position)
                      : l10n.practiceQuestionOf(position, total!),
                  style: theme.textTheme.labelLarge
                      ?.copyWith(fontWeight: FontWeight.w700)),
            )),
        const SizedBox(height: 16),
        Text(question.text,
            style: theme.textTheme.titleLarge
                ?.copyWith(fontWeight: FontWeight.w800, height: 1.45)),
        const SizedBox(height: 20),
        switch (question.type) {
          QuestionType.trueFalse => _TrueFalseInput(
              selected: choice, locked: result != null, onChoice: onChoice),
          QuestionType.multipleChoice => _MultipleChoiceInput(
              options: question.options,
              selected: choice,
              locked: result != null,
              onChoice: onChoice),
          QuestionType.numerical => _NumericInput(
              controller: answerController,
              unit: question.unit,
              locked: result != null,
              onChanged: onTextChanged),
          QuestionType.shortAnswer => TextField(
              key: const Key('practiceShortAnswer'),
              controller: answerController,
              enabled: result == null,
              minLines: 5,
              maxLines: 7,
              maxLength: 250,
              textAlign: TextAlign.start,
              textCapitalization: TextCapitalization.sentences,
              onChanged: onTextChanged,
              buildCounter: (_,
                      {required currentLength,
                      required isFocused,
                      required maxLength}) =>
                  Text(l10n.practiceCharacters(currentLength, maxLength ?? 250),
                      style: theme.textTheme.bodySmall),
              decoration: InputDecoration(
                hintText: l10n.answerHint,
                focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide:
                        const BorderSide(color: StudyColors.cyan, width: 2)),
                border:
                    OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
              ),
            ),
        },
      ]),
    );
  }
}

final class _TrueFalseInput extends StatelessWidget {
  const _TrueFalseInput(
      {required this.selected, required this.locked, required this.onChoice});
  final Object? selected;
  final bool locked;
  final ValueChanged<Object> onChoice;
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Row(children: [
      for (final (value, label) in [
        (true, l10n.trueAnswer),
        (false, l10n.falseAnswer)
      ]) ...[
        Expanded(
            child: _ChoiceCard(
          key: Key('practiceTrueFalse-$value'),
          label: label,
          selected: selected == value,
          onTap: locked ? null : () => onChoice(value),
          large: true,
        )),
        if (value) const SizedBox(width: 12),
      ],
    ]);
  }
}

final class _MultipleChoiceInput extends StatelessWidget {
  const _MultipleChoiceInput(
      {required this.options,
      required this.selected,
      required this.locked,
      required this.onChoice});
  final List<QuestionOption> options;
  final Object? selected;
  final bool locked;
  final ValueChanged<Object> onChoice;
  @override
  Widget build(BuildContext context) => Column(children: [
        for (final option in options)
          Padding(
              padding: const EdgeInsetsDirectional.only(bottom: 10),
              child: _ChoiceCard(
                key: Key('question-option-${option.key}'),
                label: '${option.key.toUpperCase()}. ${option.text}',
                selected: selected == option.key,
                onTap: locked ? null : () => onChoice(option.key),
              )),
      ]);
}

final class _ChoiceCard extends StatelessWidget {
  const _ChoiceCard(
      {super.key,
      required this.label,
      required this.selected,
      required this.onTap,
      this.large = false});
  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final bool large;
  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Material(
      color: selected
          ? (dark ? StudyColors.questionDarkChoice : StudyColors.softBlue)
          : (dark ? StudyColors.darkSurface : Colors.white),
      borderRadius: BorderRadius.circular(15),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(15),
        child: Container(
          constraints: BoxConstraints(minHeight: large ? 104 : 56),
          alignment:
              large ? Alignment.center : AlignmentDirectional.centerStart,
          padding: const EdgeInsetsDirectional.all(12),
          decoration: BoxDecoration(
            border: Border.all(
                color: selected
                    ? StudyColors.skyBlue
                    : Theme.of(context).colorScheme.outlineVariant,
                width: selected ? 2 : 1),
            borderRadius: BorderRadius.circular(15),
          ),
          child: Text(label,
              textAlign: large ? TextAlign.center : TextAlign.start,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w600)),
        ),
      ),
    );
  }
}

final class _NumericInput extends StatelessWidget {
  const _NumericInput(
      {required this.controller,
      required this.unit,
      required this.locked,
      required this.onChanged});
  final TextEditingController controller;
  final String? unit;
  final bool locked;
  final ValueChanged<String> onChanged;
  @override
  Widget build(BuildContext context) => Row(children: [
        Expanded(
            child: TextField(
          key: const Key('practiceNumericalAnswer'),
          controller: controller,
          enabled: !locked,
          keyboardType: const TextInputType.numberWithOptions(
              decimal: true, signed: true),
          maxLength: 64,
          onChanged: onChanged,
          textAlign: TextAlign.start,
          decoration: InputDecoration(
            hintText: AppLocalizations.of(context).numericalAnswer,
            counterText: '',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
            focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide:
                    const BorderSide(color: StudyColors.cyan, width: 2)),
          ),
        )),
        if (unit != null && unit!.isNotEmpty) ...[
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsetsDirectional.symmetric(
                horizontal: 12, vertical: 16),
            decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(12)),
            child: Text(unit!, style: Theme.of(context).textTheme.titleMedium),
          ),
        ],
      ]);
}

final class _GradedAnswer extends StatelessWidget {
  const _GradedAnswer(
      {required this.question,
      required this.submittedAnswer,
      required this.result});
  final PracticeQuestion question;
  final Object? submittedAnswer;
  final PracticeResult result;
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final partial = !result.isCorrect && result.awardedMarks > 0;
    final accent = result.isCorrect
        ? StudyColors.success
        : partial
            ? StudyColors.warning
            : theme.colorScheme.error;
    final answerText = _answerLabel(l10n, question, submittedAnswer ?? '');
    final modelText = _answerLabel(l10n, question, result.correctAnswer);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Container(
        padding: const EdgeInsetsDirectional.all(18),
        decoration: BoxDecoration(
            color: dark ? StudyColors.darkSurface : Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: accent.withValues(alpha: .35))),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(
                child: Text(l10n.practiceYourAnswer,
                    style: theme.textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w800))),
            Container(
              padding: const EdgeInsetsDirectional.symmetric(
                  horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                  color: accent.withValues(alpha: .15),
                  borderRadius: BorderRadius.circular(100)),
              child: Text(
                  result.isCorrect
                      ? l10n.correctAnswerResult
                      : partial
                          ? l10n.practicePartiallyCorrect
                          : l10n.practiceNeedsReview,
                  style: TextStyle(color: accent, fontWeight: FontWeight.w800)),
            ),
          ]),
          const SizedBox(height: 12),
          if (question.type == QuestionType.shortAnswer)
            _HighlightedAnswer(answer: answerText, model: modelText)
          else
            Text(answerText, style: theme.textTheme.titleMedium),
          if (question.type == QuestionType.numerical && !result.isCorrect) ...[
            const SizedBox(height: 8),
            Text('${l10n.correctAnswerLabel}: $modelText',
                style: theme.textTheme.bodyMedium?.copyWith(color: accent)),
          ],
        ]),
      ),
      const SizedBox(height: 16),
      Container(
        padding: const EdgeInsetsDirectional.all(18),
        decoration: BoxDecoration(
            color: dark ? StudyColors.darkSurface : Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: const BorderDirectional(
                start: BorderSide(color: StudyColors.turquoise, width: 4))),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(l10n.practiceModelAnswer,
              style: theme.textTheme.titleMedium?.copyWith(
                  color: StudyColors.skyBlue, fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          Text(modelText, style: theme.textTheme.bodyLarge),
        ]),
      ),
      const SizedBox(height: 16),
      Material(
        color:
            dark ? StudyColors.questionDarkExplanation : StudyColors.softCyan,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: dark
              ? const BorderSide(color: StudyColors.cyan)
              : BorderSide.none,
        ),
        clipBehavior: Clip.antiAlias,
        child: ExpansionTile(
          initiallyExpanded: true,
          title: Text(
              question.type == QuestionType.numerical
                  ? l10n.practiceSolutionSteps
                  : l10n.practiceDetailedExplanation,
              style: theme.textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w800)),
          children: [
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(16, 0, 16, 16),
              child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(result.explanation,
                      style: theme.textTheme.bodyLarge)),
            )
          ],
        ),
      ),
    ]);
  }
}

final class _HighlightedAnswer extends StatelessWidget {
  const _HighlightedAnswer({required this.answer, required this.model});
  final String answer;
  final String model;
  @override
  Widget build(BuildContext context) {
    final words = model
        .toLowerCase()
        .split(RegExp(r'\s+'))
        .map(_plainWord)
        .where((item) => item.length >= 3)
        .toSet();
    final spans = <TextSpan>[];
    for (final match in RegExp(r'\S+|\s+').allMatches(answer)) {
      final part = match.group(0)!;
      spans.add(TextSpan(
          text: part,
          style: words.contains(_plainWord(part.toLowerCase()))
              ? TextStyle(
                  backgroundColor: StudyColors.turquoise.withValues(alpha: .25))
              : null));
    }
    return RichText(
        text: TextSpan(
            style: Theme.of(context)
                .textTheme
                .bodyLarge
                ?.copyWith(color: Theme.of(context).colorScheme.onSurface),
            children: spans));
  }
}

String _plainWord(String value) =>
    value.replaceAll(RegExp(r'[^\p{L}\p{N}]', unicode: true), '');

String _answerLabel(
    AppLocalizations l10n, PracticeQuestion question, Object answer) {
  if (question.type == QuestionType.multipleChoice && answer is String) {
    return question.options
            .where((option) => option.key == answer)
            .map((option) => option.text)
            .firstOrNull ??
        answer;
  }
  if (answer is bool) return answer ? l10n.trueAnswer : l10n.falseAnswer;
  return answer.toString();
}

String _typeLabel(AppLocalizations l10n, QuestionType type) => switch (type) {
      QuestionType.multipleChoice => l10n.questionTypeMultipleChoice,
      QuestionType.trueFalse => l10n.questionTypeTrueFalse,
      QuestionType.numerical => l10n.questionTypeNumerical,
      QuestionType.shortAnswer => l10n.questionTypeShortAnswer,
    };

String _normalizeDigits(String value) {
  const arabicIndic = '٠١٢٣٤٥٦٧٨٩';
  const easternArabic = '۰۱۲۳۴۵۶۷۸۹';
  var output = value.replaceAll('٫', '.').replaceAll('−', '-');
  for (var index = 0; index < 10; index++) {
    output = output
        .replaceAll(arabicIndic[index], '$index')
        .replaceAll(easternArabic[index], '$index');
  }
  return output;
}

final class _StateMessage extends StatelessWidget {
  const _StateMessage({required this.message, this.action, this.onRetry});
  final String message;
  final String? action;
  final VoidCallback? onRetry;
  @override
  Widget build(BuildContext context) => Center(
          child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.quiz_outlined,
              size: 52, color: Theme.of(context).colorScheme.primary),
          const SizedBox(height: 12),
          Text(message, textAlign: TextAlign.center),
          if (onRetry != null)
            TextButton(onPressed: onRetry, child: Text(action!)),
        ],
      ));
}
