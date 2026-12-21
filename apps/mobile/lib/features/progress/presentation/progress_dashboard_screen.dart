import 'package:api_client/api_client.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:student_mobile/features/calculator/presentation/calculator_providers.dart';
import 'package:student_mobile/features/progress/data/progress_repository.dart';
import 'package:student_mobile/l10n/generated/app_localizations.dart';
import 'package:study_design_system/design_system.dart';

final _calculatorUsageProvider =
    FutureProvider.family<int, String>((ref, userId) {
  return ref.watch(calculationHistoryStoreProvider).readUsageCount(userId);
});

final class ProgressDashboardScreen extends ConsumerWidget {
  const ProgressDashboardScreen({super.key, required this.userId});
  final String userId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final locale =
        Localizations.localeOf(context).languageCode == 'ar' ? 'ar' : 'en';
    final dashboard = ref.watch(progressDashboardProvider(locale));
    final calculatorUsage = ref.watch(_calculatorUsageProvider(userId));
    return Scaffold(
      appBar: AppBar(title: Text(l10n.progressTitle)),
      body: dashboard.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(l10n.progressLoadFailed),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () =>
                    ref.invalidate(progressDashboardProvider(locale)),
                icon: const Icon(Icons.refresh_rounded),
                label: Text(l10n.retry),
              ),
            ],
          ),
        ),
        data: (data) => RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(_calculatorUsageProvider(userId));
            await ref
                .refresh(progressDashboardProvider(locale).future)
                .then((_) {});
          },
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 16, 32),
            children: [
              _Hero(data: data),
              const SizedBox(height: 20),
              _VisualOverview(data.overview),
              const SizedBox(height: 20),
              _SectionTitle(l10n.progressOverview),
              _Metrics(data.overview, calculatorUsage),
              const SizedBox(height: 20),
              _SectionTitle(l10n.progressWeeklyStudy),
              _WeeklyStudy(data.weeklyStudy),
              const SizedBox(height: 20),
              _SubjectSection(data: data, locale: locale),
              const SizedBox(height: 20),
              _SectionTitle(l10n.progressQuizPerformance),
              if (data.recentQuizzes.isEmpty)
                _Empty(l10n.progressNoQuizzes)
              else ...[
                _QuizTrendCard(data.recentQuizzes),
                ...data.recentQuizzes.map((item) => _QuizCard(item)),
              ],
              const SizedBox(height: 20),
              _SectionTitle(l10n.progressWeakTopics),
              if (data.weakTopics.isEmpty)
                _Empty(l10n.progressNoWeakTopics)
              else
                ...data.weakTopics.map((item) => _WeakCard(item)),
            ],
          ),
        ),
      ),
    );
  }
}

final class _SubjectSection extends ConsumerStatefulWidget {
  const _SubjectSection({required this.data, required this.locale});
  final ProgressDashboardDto data;
  final String locale;

  @override
  ConsumerState<_SubjectSection> createState() => _SubjectSectionState();
}

final class _SubjectSectionState extends ConsumerState<_SubjectSection> {
  final _additional = <SubjectProgressDto>[];
  int? _nextOffset;
  var _loadingMore = false;

  @override
  void initState() {
    super.initState();
    _nextOffset = widget.data.subjectsNextOffset;
  }

  @override
  void didUpdateWidget(covariant _SubjectSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.data, widget.data) ||
        oldWidget.locale != widget.locale) {
      _additional.clear();
      _nextOffset = widget.data.subjectsNextOffset;
    }
  }

  Future<void> _loadMore() async {
    final offset = _nextOffset;
    if (offset == null || _loadingMore) return;
    setState(() => _loadingMore = true);
    try {
      final page = await ref
          .read(progressRepositoryProvider)
          .dashboard(widget.locale, subjectOffset: offset);
      if (!mounted) return;
      setState(() {
        _additional.addAll(page.subjects);
        _nextOffset = page.subjects.isEmpty ? null : page.subjectsNextOffset;
      });
    } on Object {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(AppLocalizations.of(context).progressLoadFailed),
        ));
      }
    } finally {
      if (mounted) setState(() => _loadingMore = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final subjects = [...widget.data.subjects, ..._additional];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _SectionTitle(l10n.progressSubjects),
        if (subjects.isEmpty)
          _Empty(l10n.progressNoSubjects)
        else ...[
          Text(l10n.progressSubjectsCount(
              subjects.length, widget.data.subjectsTotal)),
          const SizedBox(height: 8),
          ...subjects.map((item) => _SubjectCard(item)),
        ],
        if (_nextOffset != null)
          OutlinedButton.icon(
            key: const Key('progressLoadMoreSubjects'),
            onPressed: _loadingMore ? null : _loadMore,
            icon: _loadingMore
                ? const SizedBox.square(
                    dimension: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.expand_more_rounded),
            label: Text(l10n.progressLoadMoreSubjects),
          ),
      ],
    );
  }
}

final class _Hero extends StatelessWidget {
  const _Hero({required this.data});
  final ProgressDashboardDto data;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsetsDirectional.all(22),
      decoration: BoxDecoration(
        color: dark ? colors.surfaceContainerLow : null,
        border: dark ? Border.all(color: StudyColors.darkBorder) : null,
        gradient: dark
            ? null
            : LinearGradient(colors: [colors.primary, colors.tertiary]),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.insights_rounded,
              size: 34, color: dark ? StudyColors.cyan : colors.onPrimary),
          const SizedBox(height: 12),
          Text(l10n.progressTitle,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  color: dark ? colors.onSurface : colors.onPrimary,
                  fontWeight: FontWeight.w800)),
          const SizedBox(height: 6),
          Text(l10n.progressRealData,
              style: TextStyle(
                  color: dark
                      ? colors.onSurfaceVariant
                      : colors.onPrimary.withValues(alpha: 0.9))),
        ],
      ),
    );
  }
}

final class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.title);
  final String title;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsetsDirectional.only(bottom: 10),
        child: Text(title,
            style: Theme.of(context)
                .textTheme
                .titleLarge
                ?.copyWith(fontWeight: FontWeight.w800)),
      );
}

final class _VisualOverview extends StatelessWidget {
  const _VisualOverview(this.overview);
  final ProgressOverviewDto overview;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final totalAnswers = overview.correctAnswers + overview.wrongAnswers;
    return LayoutBuilder(builder: (context, constraints) {
      final tileWidth = (constraints.maxWidth - 12) / 2;
      return Wrap(spacing: 12, runSpacing: 12, children: [
        SizedBox(
          width: tileWidth,
          child: _RingCard(
            key: const Key('progressReadingRing'),
            title: l10n.progressReadingAverage,
            value: overview.readingAveragePercent == null
                ? null
                : overview.readingAveragePercent! / 100,
            label: _percent(overview.readingAveragePercent, l10n),
            color: StudyColors.turquoise,
          ),
        ),
        SizedBox(
          width: tileWidth,
          child: _RingCard(
            key: const Key('progressAccuracyRing'),
            title: l10n.progressQuestionsSolved,
            value: totalAnswers == 0
                ? null
                : overview.correctAnswers / totalAnswers,
            label: '${overview.correctAnswers} / $totalAnswers',
            color: StudyColors.cyan,
            trackColor: StudyColors.darkError.withValues(alpha: .35),
          ),
        ),
      ]);
    });
  }
}

final class _RingCard extends StatelessWidget {
  const _RingCard({
    super.key,
    required this.title,
    required this.value,
    required this.label,
    required this.color,
    this.trackColor,
  });
  final String title;
  final double? value;
  final String label;
  final Color color;
  final Color? trackColor;

  @override
  Widget build(BuildContext context) => Card(
        child: Padding(
          padding: const EdgeInsetsDirectional.all(14),
          child: Column(children: [
            Text(title,
                maxLines: 2,
                textAlign: TextAlign.center,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 10),
            SizedBox.square(
              dimension: 110,
              child: Stack(alignment: Alignment.center, children: [
                SizedBox.square(
                  dimension: 104,
                  child: CircularProgressIndicator(
                    value: (value ?? 0).clamp(0.0, 1.0),
                    strokeWidth: 9,
                    strokeCap: StrokeCap.round,
                    color: color,
                    backgroundColor: trackColor ??
                        Theme.of(context).colorScheme.outlineVariant,
                  ),
                ),
                Text(label,
                    textAlign: TextAlign.center,
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(color: color, fontWeight: FontWeight.w800)),
              ]),
            ),
          ]),
        ),
      );
}

final class _Metrics extends StatelessWidget {
  const _Metrics(this.overview, this.calculatorUsage);
  final ProgressOverviewDto overview;
  final AsyncValue<int> calculatorUsage;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final items = [
      (
        l10n.progressBooksOpened,
        '${overview.booksOpened}',
        Icons.menu_book_outlined
      ),
      (
        l10n.progressReadingDocuments,
        '${overview.readingDocuments}',
        Icons.picture_as_pdf_outlined
      ),
      (
        l10n.progressReadingAverage,
        _percent(overview.readingAveragePercent, l10n),
        Icons.auto_stories_outlined
      ),
      (
        l10n.progressCompletedLessons,
        '${overview.completedLessons}',
        Icons.task_alt_outlined
      ),
      (
        l10n.progressQuizAttempts,
        '${overview.quizAttempts}',
        Icons.quiz_outlined
      ),
      (
        l10n.progressQuizAverage,
        _percent(overview.quizAveragePercent, l10n),
        Icons.trending_up_rounded
      ),
      (
        l10n.progressQuestionsSolved,
        '${overview.questionsSolved}',
        Icons.help_outline_rounded
      ),
      (
        l10n.progressCorrectAnswers,
        '${overview.correctAnswers}',
        Icons.check_circle_outline
      ),
      (
        l10n.progressWrongAnswers,
        '${overview.wrongAnswers}',
        Icons.cancel_outlined
      ),
      (
        l10n.progressStudySessions,
        '${overview.studySessions}',
        Icons.timer_outlined
      ),
      (
        l10n.progressStudyDuration,
        _duration(overview.studyDurationSeconds, l10n),
        Icons.schedule_rounded
      ),
      (
        l10n.progressAiUsage,
        '${overview.aiUsageCount}',
        Icons.auto_awesome_outlined
      ),
      (
        l10n.progressCalculatorUsage,
        calculatorUsage.when(
            data: (value) => '$value',
            loading: () => '…',
            error: (_, __) => l10n.progressUnavailable),
        Icons.calculate_outlined
      ),
    ];
    return LayoutBuilder(builder: (context, constraints) {
      final width = (constraints.maxWidth - 12) / 2;
      return Wrap(
        spacing: 12,
        runSpacing: 12,
        children: [
          for (final (label, value, icon) in items)
            SizedBox(
              width: width,
              child: Card(
                child: Padding(
                  padding: const EdgeInsetsDirectional.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(icon, color: Theme.of(context).colorScheme.primary),
                      const SizedBox(height: 9),
                      Text(value,
                          key: Key('progress-$label'),
                          style: Theme.of(context)
                              .textTheme
                              .titleLarge
                              ?.copyWith(fontWeight: FontWeight.w800)),
                      Text(label, maxLines: 2, overflow: TextOverflow.ellipsis),
                    ],
                  ),
                ),
              ),
            ),
        ],
      );
    });
  }
}

final class _WeeklyStudy extends StatelessWidget {
  const _WeeklyStudy(this.days);
  final List<StudyDayDto> days;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final maxSeconds = days.fold<int>(
        0,
        (value, day) => day.studyDurationSeconds > value
            ? day.studyDurationSeconds
            : value);
    final colors = Theme.of(context).colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsetsDirectional.all(16),
        child: Column(children: [
          if (days.isEmpty)
            Text(l10n.progressWeeklyScale)
          else
            Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
              for (final day in days)
                Expanded(
                    child: Semantics(
                  label:
                      '${MaterialLocalizations.of(context).formatMediumDate(DateTime.parse(day.day))}: ${_duration(day.studyDurationSeconds, l10n)}',
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    SizedBox(
                        height: 130,
                        child: Align(
                          alignment: Alignment.bottomCenter,
                          child: Container(
                            width: 26,
                            height: maxSeconds == 0
                                ? 0
                                : 130 * day.studyDurationSeconds / maxSeconds,
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                begin: Alignment.bottomCenter,
                                end: Alignment.topCenter,
                                colors: [
                                  StudyColors.cyan,
                                  StudyColors.turquoise
                                ],
                              ),
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                        )),
                    const SizedBox(height: 6),
                    Text('${DateTime.parse(day.day).day}',
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              color: colors.onSurfaceVariant,
                            )),
                  ]),
                )),
            ]),
          const SizedBox(height: 8),
          Text(l10n.progressWeeklyScale,
              style: Theme.of(context).textTheme.bodySmall),
        ]),
      ),
    );
  }
}

final class _SubjectCard extends StatelessWidget {
  const _SubjectCard(this.subject);
  final SubjectProgressDto subject;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final fraction = subject.availableLessons == 0
        ? 0.0
        : (subject.completedLessons / subject.availableLessons).clamp(0.0, 1.0);
    return Card(
      child: Padding(
        padding: const EdgeInsetsDirectional.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(subject.subjectName,
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          Text(l10n.progressLessonsOf(
              subject.completedLessons, subject.availableLessons)),
          const SizedBox(height: 6),
          StudyGradientBar(value: fraction),
          const SizedBox(height: 8),
          Text(l10n.progressSubjectDetails(subject.booksOpened,
              subject.quizAttempts, subject.questionsSolved)),
          Text(l10n.progressReadingAverageLabel(
              _percent(subject.readingAveragePercent, l10n))),
          Text(l10n.progressQuizAverageLabel(
              _percent(subject.quizAveragePercent, l10n))),
          Text(l10n.progressSubjectAccuracy(
              subject.correctAnswers, subject.wrongAnswers)),
          Text(l10n.progressStudyDurationLabel(
              _duration(subject.studyDurationSeconds, l10n))),
        ]),
      ),
    );
  }
}

final class _QuizTrendCard extends StatelessWidget {
  const _QuizTrendCard(this.quizzes);
  final List<QuizPerformanceDto> quizzes;

  @override
  Widget build(BuildContext context) {
    final values = quizzes.reversed
        .take(8)
        .map((quiz) => quiz.percentage.clamp(0.0, 100.0))
        .toList();
    return Card(
      key: const Key('progressQuizTrend'),
      child: Padding(
        padding: const EdgeInsetsDirectional.all(16),
        child: SizedBox(
          height: 120,
          child: CustomPaint(
            painter: _QuizTrendPainter(
              values: values,
              track: Theme.of(context).colorScheme.outlineVariant,
            ),
            child: const SizedBox.expand(),
          ),
        ),
      ),
    );
  }
}

final class _QuizTrendPainter extends CustomPainter {
  const _QuizTrendPainter({required this.values, required this.track});
  final List<double> values;
  final Color track;

  @override
  void paint(Canvas canvas, Size size) {
    for (var line = 0; line <= 4; line++) {
      final y = size.height * line / 4;
      canvas.drawLine(
          Offset(0, y),
          Offset(size.width, y),
          Paint()
            ..color = track
            ..strokeWidth = 1);
    }
    if (values.isEmpty) return;
    final points = <Offset>[
      for (var index = 0; index < values.length; index++)
        Offset(
          values.length == 1
              ? size.width / 2
              : size.width * index / (values.length - 1),
          size.height * (1 - values[index] / 100),
        ),
    ];
    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (final point in points.skip(1)) {
      path.lineTo(point.dx, point.dy);
    }
    final area = Path.from(path)
      ..lineTo(points.last.dx, size.height)
      ..lineTo(points.first.dx, size.height)
      ..close();
    final shader = const LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [StudyColors.cyan, StudyColors.turquoise],
    ).createShader(Offset.zero & size);
    canvas.drawPath(
        area,
        Paint()
          ..shader = shader
          ..color = StudyColors.cyan.withValues(alpha: .15));
    canvas.drawPath(
        path,
        Paint()
          ..color = StudyColors.cyan
          ..strokeWidth = 3
          ..style = PaintingStyle.stroke);
    for (final point in points) {
      canvas.drawCircle(point, 4, Paint()..color = StudyColors.turquoise);
    }
  }

  @override
  bool shouldRepaint(covariant _QuizTrendPainter oldDelegate) =>
      oldDelegate.values != values || oldDelegate.track != track;
}

final class _QuizCard extends StatelessWidget {
  const _QuizCard(this.quiz);
  final QuizPerformanceDto quiz;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Card(
        child: ListTile(
      leading:
          Icon(quiz.passed ? Icons.verified_outlined : Icons.quiz_outlined),
      title: Text(quiz.title),
      subtitle: Text(MaterialLocalizations.of(context)
          .formatMediumDate(quiz.submittedAt.toLocal())),
      trailing: Text(_percent(quiz.percentage, l10n),
          style: Theme.of(context).textTheme.titleMedium),
    ));
  }
}

final class _WeakCard extends StatelessWidget {
  const _WeakCard(this.topic);
  final ProgressWeakTopicDto topic;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Card(
        child: ListTile(
      leading: const Icon(Icons.flag_outlined),
      title: Text(topic.chapterName ?? topic.subjectName),
      subtitle: Text(
          l10n.progressWeakEvidence(topic.questionsSolved, topic.wrongAnswers)),
      trailing: Text(_percent(topic.accuracyPercent, l10n)),
    ));
  }
}

final class _Empty extends StatelessWidget {
  const _Empty(this.label);
  final String label;
  @override
  Widget build(BuildContext context) => Card(
          child: Padding(
        padding: const EdgeInsetsDirectional.all(20),
        child: Text(label),
      ));
}

String _percent(double? value, AppLocalizations l10n) =>
    value == null ? l10n.progressNotAvailable : '${value.toStringAsFixed(1)}%';

String _duration(int seconds, AppLocalizations l10n) {
  final hours = seconds ~/ 3600;
  final minutes = (seconds % 3600) ~/ 60;
  return l10n.progressDuration(hours, minutes, seconds % 60);
}
