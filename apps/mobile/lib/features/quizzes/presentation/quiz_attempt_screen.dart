import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:student_mobile/features/catalog/presentation/catalog_controller.dart';
import 'package:student_mobile/features/questions/domain/question_entities.dart';
import 'package:student_mobile/features/quizzes/domain/quiz_entities.dart';
import 'package:student_mobile/features/quizzes/presentation/quiz_controller.dart';
import 'package:student_mobile/features/quizzes/presentation/quiz_result_screen.dart';
import 'package:student_mobile/l10n/generated/app_localizations.dart';

final class QuizAttemptScreen extends ConsumerStatefulWidget {
  const QuizAttemptScreen({required this.attempt, super.key});

  final ActiveQuizAttempt attempt;

  @override
  ConsumerState<QuizAttemptScreen> createState() => _QuizAttemptScreenState();
}

final class _QuizAttemptScreenState extends ConsumerState<QuizAttemptScreen> {
  late final List<Object?> _answers;
  late final List<Object?> _savedAnswers;
  final Map<String, TextEditingController> _textControllers = {};
  Timer? _timer;
  late int _remainingSeconds;
  var _currentIndex = 0;
  var _saving = false;
  var _submitting = false;
  var _expiredSubmissionStarted = false;

  ActiveQuizAttempt get _attempt => widget.attempt;
  QuizQuestion get _question => _attempt.questions[_currentIndex];

  @override
  void initState() {
    super.initState();
    _answers = _attempt.questions
        .map((question) => question.savedAnswer)
        .toList(growable: false);
    _savedAnswers = List<Object?>.of(_answers, growable: false);
    for (var index = 0; index < _attempt.questions.length; index += 1) {
      final question = _attempt.questions[index];
      if (question.type == QuestionType.numerical ||
          question.type == QuestionType.shortAnswer) {
        final controller = TextEditingController(
          text: question.savedAnswer?.toString() ?? '',
        );
        controller.addListener(() => _answers[index] = controller.text);
        _textControllers[question.attemptQuestionId] = controller;
      }
    }
    _remainingSeconds = _attempt.remainingSeconds;
    _startCountdown();
  }

  void _startCountdown() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || _submitting) return;
      if (_remainingSeconds <= 1) {
        setState(() => _remainingSeconds = 0);
        _submitExpired();
      } else {
        setState(() => _remainingSeconds -= 1);
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    for (final controller in _textControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final answered = _answeredCount;
    return Scaffold(
      appBar: AppBar(
        title: Text(_attempt.title),
        actions: [
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 12),
            child: _TimerBadge(seconds: _remainingSeconds),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 10),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          localizations.quizQuestionProgress(
                            _currentIndex + 1,
                            _attempt.questions.length,
                          ),
                          style:
                              Theme.of(context).textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w800,
                                  ),
                        ),
                      ),
                      Text(
                        localizations.quizAnsweredProgress(
                          answered,
                          _attempt.questions.length,
                        ),
                        style: TextStyle(color: colors.onSurfaceVariant),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  LinearProgressIndicator(
                    value: answered / _attempt.questions.length,
                    minHeight: 8,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 42,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: _attempt.questions.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 8),
                      itemBuilder: (context, index) {
                        final hasAnswer = _hasAnswer(_answers[index]);
                        return ChoiceChip(
                          key: Key('quiz-question-nav-$index'),
                          label: Text('${index + 1}'),
                          selected: index == _currentIndex,
                          avatar: hasAnswer
                              ? const Icon(Icons.check_rounded, size: 16)
                              : null,
                          onSelected: _saving || _submitting
                              ? null
                              : (_) => _navigateTo(index),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: SingleChildScrollView(
                key: ValueKey(_question.attemptQuestionId),
                padding: const EdgeInsetsDirectional.fromSTEB(16, 18, 16, 28),
                child: _QuestionPanel(
                  question: _question,
                  answer: _answers[_currentIndex],
                  textController: _textControllers[_question.attemptQuestionId],
                  enabled: !_submitting && _remainingSeconds > 0,
                  onAnswerChanged: (answer) {
                    setState(() => _answers[_currentIndex] = answer);
                    if (_question.type == QuestionType.multipleChoice ||
                        _question.type == QuestionType.trueFalse) {
                      _saveCurrent(showConfirmation: false);
                    }
                  },
                ),
              ),
            ),
            Container(
              padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 16, 16),
              decoration: BoxDecoration(
                color: colors.surface,
                border: Border(top: BorderSide(color: colors.outlineVariant)),
              ),
              child: Column(
                children: [
                  if (_question.type == QuestionType.numerical ||
                      _question.type == QuestionType.shortAnswer)
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.tonalIcon(
                        key: const Key('saveQuizAnswer'),
                        onPressed: _saving || _submitting
                            ? null
                            : () => _saveCurrent(showConfirmation: true),
                        icon: _saving
                            ? const SizedBox.square(
                                dimension: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.cloud_done_outlined),
                        label: Text(localizations.quizSaveAnswer),
                      ),
                    ),
                  if (_question.type == QuestionType.numerical ||
                      _question.type == QuestionType.shortAnswer)
                    const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed:
                              _currentIndex == 0 || _saving || _submitting
                                  ? null
                                  : () => _navigateTo(_currentIndex - 1),
                          icon: const Icon(Icons.arrow_back_rounded),
                          label: Text(localizations.quizPreviousQuestion),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _currentIndex < _attempt.questions.length - 1
                            ? FilledButton.icon(
                                key: const Key('nextQuizQuestion'),
                                onPressed: _saving || _submitting
                                    ? null
                                    : () => _navigateTo(_currentIndex + 1),
                                icon: const Icon(Icons.arrow_forward_rounded),
                                label: Text(localizations.quizNextQuestion),
                              )
                            : FilledButton.icon(
                                key: const Key('submitQuiz'),
                                onPressed: _saving || _submitting
                                    ? null
                                    : _confirmSubmission,
                                icon: const Icon(Icons.task_alt_rounded),
                                label: Text(localizations.quizSubmit),
                              ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  int get _answeredCount => _answers.where(_hasAnswer).length;

  bool _hasAnswer(Object? value) =>
      value != null && (value is! String || value.trim().isNotEmpty);

  Future<void> _navigateTo(int index) async {
    if (index == _currentIndex) return;
    if (!await _saveCurrent(showConfirmation: false)) return;
    if (mounted) setState(() => _currentIndex = index);
  }

  Future<bool> _saveCurrent({required bool showConfirmation}) async {
    if (_saving || _submitting || _remainingSeconds <= 0) return false;
    final localizations = AppLocalizations.of(context);
    final question = _question;
    final rawAnswer = _answers[_currentIndex];
    final answer = _resolvedAnswer(question, rawAnswer);
    if (question.type == QuestionType.numerical &&
        _hasAnswer(rawAnswer) &&
        answer == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(localizations.quizNumericalInvalid)),
      );
      return false;
    }
    if (_sameAnswer(answer, _savedAnswers[_currentIndex])) return true;
    setState(() => _saving = true);
    try {
      final repository = ref.read(quizRepositoryProvider);
      if (answer == null) {
        await repository.clearAnswer(
          attemptId: _attempt.id,
          attemptQuestionId: question.attemptQuestionId,
        );
      } else {
        await repository.saveAnswer(
          attemptId: _attempt.id,
          attemptQuestionId: question.attemptQuestionId,
          answer: answer,
        );
      }
      _savedAnswers[_currentIndex] = answer;
      if (showConfirmation && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(localizations.quizAnswerSaved)),
        );
      }
      return true;
    } on Object {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(localizations.quizAnswerSaveFailed)),
        );
      }
      return false;
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  bool _sameAnswer(Object? first, Object? second) {
    if (first is num && second is num) {
      return first.toDouble() == second.toDouble();
    }
    return first == second;
  }

  Object? _resolvedAnswer(QuizQuestion question, Object? answer) {
    if (!_hasAnswer(answer)) return null;
    if (question.type == QuestionType.numerical) {
      if (answer is num) return answer;
      return num.tryParse(_normalizeDigits(answer.toString().trim()));
    }
    if (question.type == QuestionType.shortAnswer) {
      return answer.toString().trim();
    }
    return answer;
  }

  Future<void> _confirmSubmission() async {
    if (_remainingSeconds <= 0) {
      await _submit();
      return;
    }
    if (!await _saveCurrent(showConfirmation: false) || !mounted) return;
    final localizations = AppLocalizations.of(context);
    final unanswered = _attempt.questions.length - _answeredCount;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.task_alt_rounded),
        title: Text(localizations.quizSubmitTitle),
        content: Text(
          unanswered == 0
              ? localizations.quizSubmitCompleteMessage
              : localizations.quizSubmitMessage(unanswered),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(localizations.keepAnswering),
          ),
          FilledButton(
            key: const Key('confirmSubmitQuiz'),
            onPressed: () => Navigator.pop(context, true),
            child: Text(localizations.confirmSubmission),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) await _submit();
  }

  Future<void> _submitExpired() async {
    if (_expiredSubmissionStarted) return;
    _expiredSubmissionStarted = true;
    final localizations = AppLocalizations.of(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(localizations.quizTimeExpired)),
    );
    await _submit();
  }

  Future<void> _submit() async {
    if (_submitting) return;
    final localizations = AppLocalizations.of(context);
    setState(() => _submitting = true);
    _timer?.cancel();
    try {
      final attempt = await ref.read(quizRepositoryProvider).submitAttempt(
            attemptId: _attempt.id,
            locale: ref.read(contentLocaleProvider),
          );
      if (!mounted) return;
      await _showResult(attempt);
    } on Object {
      try {
        final recovered = await ref.read(quizRepositoryProvider).getAttempt(
              attemptId: _attempt.id,
              locale: ref.read(contentLocaleProvider),
            );
        if (recovered is SubmittedQuizAttempt && mounted) {
          await _showResult(recovered);
          return;
        }
      } on Object {
        // The original localized submission error is more useful here.
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(localizations.quizSubmitFailed)),
      );
      setState(() => _submitting = false);
      if (_remainingSeconds > 0) {
        _startCountdown();
      } else {
        _expiredSubmissionStarted = false;
        _timer = Timer(const Duration(seconds: 5), () {
          if (mounted) _submitExpired();
        });
      }
    }
  }

  Future<void> _showResult(SubmittedQuizAttempt attempt) {
    return Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => QuizResultScreen(attempt: attempt),
      ),
    );
  }
}

final class _TimerBadge extends StatelessWidget {
  const _TimerBadge({required this.seconds});

  final int seconds;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final urgent = seconds <= 60;
    final minutes = seconds ~/ 60;
    final remaining = seconds % 60;
    final label = '$minutes:${remaining.toString().padLeft(2, '0')}';
    final color = urgent ? colors.error : colors.primary;
    return Semantics(
      liveRegion: urgent,
      label: '${AppLocalizations.of(context).quizTimeRemaining}: $label',
      child: Container(
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: 12,
          vertical: 7,
        ),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.timer_outlined, size: 18, color: color),
            const SizedBox(width: 6),
            Text(
              label,
              key: const Key('quizTimer'),
              style: TextStyle(color: color, fontWeight: FontWeight.w900),
            ),
          ],
        ),
      ),
    );
  }
}

final class _QuestionPanel extends StatelessWidget {
  const _QuestionPanel({
    required this.question,
    required this.answer,
    required this.textController,
    required this.enabled,
    required this.onAnswerChanged,
  });

  final QuizQuestion question;
  final Object? answer;
  final TextEditingController? textController;
  final bool enabled;
  final ValueChanged<Object?> onAnswerChanged;

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _QuestionTag(
              label: _typeLabel(localizations, question.type),
              color: colors.secondary,
            ),
            _QuestionTag(
              label: _difficultyLabel(localizations, question.difficulty),
              color: colors.primary,
            ),
            _QuestionTag(
              label: localizations.marksLabel(question.marks),
              color: colors.tertiary,
            ),
          ],
        ),
        const SizedBox(height: 18),
        Text(
          question.text,
          key: Key('quiz-question-${question.attemptQuestionId}'),
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w900,
                height: 1.4,
              ),
        ),
        const SizedBox(height: 22),
        if (question.type == QuestionType.multipleChoice)
          for (final option in question.options)
            Padding(
              padding: const EdgeInsetsDirectional.only(bottom: 10),
              child: _OptionTile(
                key: Key('quiz-option-${option.key}'),
                selected: answer == option.key,
                label: option.text,
                enabled: enabled,
                onTap: () => onAnswerChanged(option.key),
              ),
            )
        else if (question.type == QuestionType.trueFalse)
          SegmentedButton<bool>(
            segments: [
              ButtonSegment(
                value: true,
                icon: const Icon(Icons.check_rounded),
                label: Text(localizations.trueAnswer),
              ),
              ButtonSegment(
                value: false,
                icon: const Icon(Icons.close_rounded),
                label: Text(localizations.falseAnswer),
              ),
            ],
            selected: answer is bool ? {answer! as bool} : const {},
            emptySelectionAllowed: true,
            onSelectionChanged: enabled
                ? (values) => onAnswerChanged(values.firstOrNull)
                : null,
          )
        else
          TextField(
            key: const Key('quizTextAnswer'),
            controller: textController,
            enabled: enabled,
            keyboardType: question.type == QuestionType.numerical
                ? const TextInputType.numberWithOptions(
                    decimal: true,
                    signed: true,
                  )
                : TextInputType.text,
            maxLines: question.type == QuestionType.shortAnswer ? 4 : 1,
            decoration: InputDecoration(
              labelText: question.type == QuestionType.numerical
                  ? localizations.numericalAnswer
                  : localizations.shortAnswer,
              hintText: localizations.answerHint,
              filled: true,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(18),
              ),
            ),
          ),
      ],
    );
  }
}

final class _OptionTile extends StatelessWidget {
  const _OptionTile({
    required this.selected,
    required this.label,
    required this.enabled,
    required this.onTap,
    super.key,
  });

  final bool selected;
  final String label;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Material(
      color: selected ? colors.primaryContainer : colors.surfaceContainerLow,
      borderRadius: BorderRadius.circular(18),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: enabled ? onTap : null,
        child: Container(
          padding: const EdgeInsetsDirectional.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: selected ? colors.primary : colors.outlineVariant,
              width: selected ? 2 : 1,
            ),
          ),
          child: Row(
            children: [
              Icon(
                selected
                    ? Icons.radio_button_checked_rounded
                    : Icons.radio_button_off_rounded,
                color: selected ? colors.primary : colors.onSurfaceVariant,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        fontWeight:
                            selected ? FontWeight.w800 : FontWeight.w500,
                      ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

final class _QuestionTag extends StatelessWidget {
  const _QuestionTag({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding:
          const EdgeInsetsDirectional.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.11),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: color,
              fontWeight: FontWeight.w800,
            ),
      ),
    );
  }
}

String _difficultyLabel(
  AppLocalizations localizations,
  QuestionDifficulty difficulty,
) {
  return switch (difficulty) {
    QuestionDifficulty.easy => localizations.difficultyEasy,
    QuestionDifficulty.medium => localizations.difficultyMedium,
    QuestionDifficulty.hard => localizations.difficultyHard,
  };
}

String _typeLabel(AppLocalizations localizations, QuestionType type) {
  return switch (type) {
    QuestionType.multipleChoice => localizations.questionTypeMultipleChoice,
    QuestionType.trueFalse => localizations.questionTypeTrueFalse,
    QuestionType.numerical => localizations.questionTypeNumerical,
    QuestionType.shortAnswer => localizations.questionTypeShortAnswer,
  };
}

String _normalizeDigits(String value) {
  const arabicIndic = '٠١٢٣٤٥٦٧٨٩';
  const easternArabic = '۰۱۲۳۴۵۶۷۸۹';
  var output = value.replaceAll('٫', '.').replaceAll('−', '-');
  for (var index = 0; index < 10; index += 1) {
    output = output
        .replaceAll(arabicIndic[index], '$index')
        .replaceAll(easternArabic[index], '$index');
  }
  return output;
}
