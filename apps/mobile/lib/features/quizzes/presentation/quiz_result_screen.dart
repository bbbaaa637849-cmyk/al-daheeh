import 'package:flutter/material.dart';
import 'package:student_mobile/features/catalog/presentation/student_home_screen.dart';
import 'package:student_mobile/features/questions/domain/question_entities.dart';
import 'package:student_mobile/features/questions/presentation/question_bank_screen.dart';
import 'package:student_mobile/features/quizzes/domain/quiz_entities.dart';
import 'package:student_mobile/l10n/generated/app_localizations.dart';
import 'package:study_design_system/design_system.dart';

final class QuizResultScreen extends StatelessWidget {
  const QuizResultScreen({required this.attempt, super.key});

  final SubmittedQuizAttempt attempt;

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context);
    final result = attempt.result;
    return Scaffold(
      appBar: AppBar(title: Text(localizations.quizResultsTitle)),
      body: ListView(
        padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 28),
        children: [
          _ResultHero(result: result, title: attempt.title),
          const SizedBox(height: 18),
          _StatisticsGrid(result: result),
          if (result.weakTopics.isNotEmpty) ...[
            const SizedBox(height: 24),
            Text(
              localizations.quizWeakTopics,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w900,
                  ),
            ),
            const SizedBox(height: 10),
            for (final topic in result.weakTopics)
              Padding(
                padding: const EdgeInsetsDirectional.only(bottom: 8),
                child: _WeakTopicTile(topic: topic),
              ),
          ],
          const SizedBox(height: 20),
          Text(
            localizations.quizReviewTitle,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w900,
                ),
          ),
          const SizedBox(height: 10),
          for (final item in attempt.review)
            Padding(
              padding: const EdgeInsetsDirectional.only(bottom: 12),
              child: _ReviewCard(item: item),
            ),
        ],
      ),
    );
  }
}

final class _ResultHero extends StatelessWidget {
  const _ResultHero({required this.result, required this.title});

  final QuizResult result;
  final String title;

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final accent = result.passed ? StudyColors.turquoise : colors.error;
    final foreground = dark ? colors.onSurface : colors.onPrimary;
    return Container(
      padding: const EdgeInsetsDirectional.all(24),
      decoration: BoxDecoration(
        color: dark ? colors.surfaceContainerLow : null,
        border: dark ? Border.all(color: StudyColors.cyan, width: 1.5) : null,
        gradient: dark
            ? null
            : LinearGradient(
                begin: AlignmentDirectional.topStart,
                end: AlignmentDirectional.bottomEnd,
                colors: [accent, colors.primary],
              ),
        borderRadius: BorderRadius.circular(30),
        boxShadow: [
          BoxShadow(
            color: accent.withValues(alpha: 0.22),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        children: [
          Text(
            title,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: foreground,
                  fontWeight: FontWeight.w900,
                ),
          ),
          const SizedBox(height: 16),
          SizedBox.square(
            dimension: 150,
            child: Stack(alignment: Alignment.center, children: [
              SizedBox.square(
                dimension: 140,
                child: CircularProgressIndicator(
                  value: (result.percentage / 100).clamp(0.0, 1.0),
                  strokeWidth: 12,
                  strokeCap: StrokeCap.round,
                  color: accent,
                  backgroundColor: dark
                      ? StudyColors.darkBorder
                      : colors.onPrimary.withValues(alpha: 0.25),
                ),
              ),
              Text(
                '${_formatPercentage(result.percentage)}%',
                key: const Key('quizResultPercentage'),
                style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                      color: dark ? accent : foreground,
                      fontWeight: FontWeight.w900,
                    ),
              ),
            ]),
          ),
          const SizedBox(height: 6),
          Text(
            result.passed
                ? localizations.quizPassed
                : localizations.quizNotPassed,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: foreground.withValues(alpha: 0.9),
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: 14,
              vertical: 8,
            ),
            decoration: BoxDecoration(
              color: foreground.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              '${result.score} / ${result.maxScore} · '
              '${localizations.quizPassingScoreLabel(result.passingScorePercentage)}',
              key: const Key('quizResultScore'),
              style: TextStyle(
                color: foreground,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

final class _StatisticsGrid extends StatelessWidget {
  const _StatisticsGrid({required this.result});

  final QuizResult result;

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final items = [
      (
        Icons.check_circle_outline_rounded,
        localizations.quizCorrectLabel,
        '${result.correctAnswers}',
        colors.tertiary,
      ),
      (
        Icons.cancel_outlined,
        localizations.quizWrongLabel,
        '${result.wrongAnswers}',
        colors.error,
      ),
      (
        Icons.help_outline_rounded,
        localizations.quizUnansweredLabel,
        '${result.unansweredQuestions}',
        colors.secondary,
      ),
      (
        Icons.timer_outlined,
        localizations.quizTimeSpentLabel,
        _durationLabel(localizations, result.timeSpentSeconds),
        colors.primary,
      ),
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = (constraints.maxWidth - 10) / 2;
        return Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final item in items)
              SizedBox(
                width: width,
                child: _StatisticCard(
                  icon: item.$1,
                  label: item.$2,
                  value: item.$3,
                  color: item.$4,
                ),
              ),
          ],
        );
      },
    );
  }
}

final class _StatisticCard extends StatelessWidget {
  const _StatisticCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsetsDirectional.all(16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.22)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: color,
                        fontWeight: FontWeight.w900,
                      ),
                ),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelMedium,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

final class _WeakTopicTile extends StatelessWidget {
  const _WeakTopicTile({required this.topic});

  final WeakTopic topic;

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsetsDirectional.all(14),
      decoration: BoxDecoration(
        color: dark
            ? StudyColors.darkSurface
            : colors.errorContainer.withValues(alpha: 0.38),
        border: dark ? Border.all(color: StudyColors.darkBorder) : null,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(children: [
        Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: colors.error.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(Icons.school_outlined, color: colors.error),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    topic.label,
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    localizations.quizLostMarksLabel(topic.lostMarks),
                    style: TextStyle(color: colors.onSurfaceVariant),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Wrap(spacing: 8, runSpacing: 8, children: [
          FilledButton.tonalIcon(
            onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
              builder: (_) => ExploreContentScreen(
                  initialQuery: topic.label, initialKind: 'lesson'),
            )),
            icon: const Icon(Icons.menu_book_outlined),
            label: Text(localizations.quizReviewLesson),
          ),
          OutlinedButton.icon(
            onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
              builder: (_) => const QuestionBankScreen(),
            )),
            icon: const Icon(Icons.quiz_outlined),
            label: Text(localizations.quizAdditionalPractice),
          ),
        ]),
      ]),
    );
  }
}

final class _ReviewCard extends StatelessWidget {
  const _ReviewCard({required this.item});

  final QuizReviewItem item;

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final color = item.isCorrect ? colors.tertiary : colors.error;
    return Card(
      key: Key('quiz-review-${item.attemptQuestionId}'),
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: color.withValues(alpha: 0.35)),
      ),
      child: ExpansionTile(
        leading: CircleAvatar(
          backgroundColor: color.withValues(alpha: 0.12),
          foregroundColor: color,
          child: Icon(
            item.isCorrect ? Icons.check_rounded : Icons.close_rounded,
          ),
        ),
        title: Text(
          item.text,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        subtitle: Text(
          localizations.quizQuestionResultMarks(
            item.awardedMarks,
            item.marks,
          ),
          style: TextStyle(color: color, fontWeight: FontWeight.w700),
        ),
        childrenPadding: const EdgeInsetsDirectional.fromSTEB(18, 0, 18, 18),
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Divider(),
          _AnswerBlock(
            label: localizations.quizYourAnswer,
            value: item.submittedAnswer == null
                ? localizations.quizNoAnswer
                : _answerLabel(
                    localizations,
                    item.type,
                    item.options,
                    item.submittedAnswer!,
                  ),
            color: color,
          ),
          if (!item.isCorrect) ...[
            const SizedBox(height: 12),
            _AnswerBlock(
              label: localizations.correctAnswerLabel,
              value: _answerLabel(
                localizations,
                item.type,
                item.options,
                item.correctAnswer,
              ),
              color: colors.tertiary,
            ),
          ],
          const SizedBox(height: 14),
          Text(
            localizations.explanationLabel,
            style: Theme.of(context).textTheme.labelLarge,
          ),
          const SizedBox(height: 5),
          Text(item.explanation, style: const TextStyle(height: 1.45)),
        ],
      ),
    );
  }
}

final class _AnswerBlock extends StatelessWidget {
  const _AnswerBlock({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsetsDirectional.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: Theme.of(context).textTheme.labelMedium),
          const SizedBox(height: 4),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w800)),
        ],
      ),
    );
  }
}

String _answerLabel(
  AppLocalizations localizations,
  QuestionType type,
  List<QuestionOption> options,
  Object answer,
) {
  if (type == QuestionType.multipleChoice && answer is String) {
    return options
            .where((option) => option.key == answer)
            .map((option) => option.text)
            .firstOrNull ??
        answer;
  }
  if (answer is bool) {
    return answer ? localizations.trueAnswer : localizations.falseAnswer;
  }
  return answer.toString();
}

String _durationLabel(AppLocalizations localizations, int seconds) {
  final hours = seconds ~/ 3600;
  final minutes = (seconds % 3600) ~/ 60;
  final remainingSeconds = seconds % 60;
  if (hours > 0) {
    return localizations.quizDurationHoursMinutes(hours, minutes);
  }
  return localizations.quizDurationMinutesSeconds(minutes, remainingSeconds);
}

String _formatPercentage(double value) {
  if (value == value.roundToDouble()) return value.toInt().toString();
  return value.toStringAsFixed(1);
}
