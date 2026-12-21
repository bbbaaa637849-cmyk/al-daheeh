import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:api_client/api_client.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:student_admin/features/management/presentation/admin_operations_controller.dart';
import 'package:student_admin/l10n/generated/app_localizations.dart';
import 'package:study_design_system/design_system.dart';

final class AdminOverviewScreen extends ConsumerStatefulWidget {
  const AdminOverviewScreen({super.key, this.onNavigate});

  final ValueChanged<int>? onNavigate;

  @override
  ConsumerState<AdminOverviewScreen> createState() =>
      _AdminOverviewScreenState();
}

final class _AdminOverviewScreenState
    extends ConsumerState<AdminOverviewScreen> {
  late Future<AdminDashboardDto> _future;

  @override
  void initState() {
    super.initState();
    _future = ref.read(adminOperationsRepositoryProvider).dashboard();
  }

  Future<void> _refresh() async {
    final next = ref.read(adminOperationsRepositoryProvider).dashboard();
    setState(() => _future = next);
    await next;
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return FutureBuilder<AdminDashboardDto>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const _OverviewSkeleton();
        }
        if (snapshot.hasError) {
          return StudyStateView(
            icon: Icons.cloud_off_outlined,
            title: l.dashboardLoadFailed,
            actionLabel: l.retry,
            onAction: _refresh,
          );
        }
        final data = snapshot.requireData;
        final locale = Localizations.localeOf(context).languageCode;
        final integer = NumberFormat.decimalPattern(locale);
        final hours = NumberFormat.decimalPatternDigits(
          locale: locale,
          decimalDigits: 1,
        );
        final metrics = <_MetricData>[
          _MetricData(
            l.activeStudents,
            integer.format(data.inventory.activeStudents),
            Icons.people_outline,
            StudyColors.royalBlue,
          ),
          _MetricData(
            l.completedQuizzes,
            integer.format(data.inventory.completedQuizzes),
            Icons.fact_check_outlined,
            StudyColors.skyBlue,
          ),
          _MetricData(
            l.studyHours,
            hours.format(data.inventory.studyDurationSeconds / 3600),
            Icons.schedule_outlined,
            StudyColors.cyan,
          ),
          _MetricData(
            l.indexedSources,
            integer.format(data.inventory.indexedAiSources),
            Icons.menu_book_outlined,
            StudyColors.turquoise,
          ),
        ];
        return RefreshIndicator(
          onRefresh: _refresh,
          child: ListView(
            padding: const EdgeInsetsDirectional.fromSTEB(20, 18, 20, 28),
            children: [
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 16,
                runSpacing: 8,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l.dashboard,
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                      Text(
                        l.dashboardSubtitle,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                  IconButton.outlined(
                    key: const Key('refreshDashboard'),
                    onPressed: _refresh,
                    tooltip: l.refresh,
                    icon: const Icon(Icons.refresh_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              LayoutBuilder(
                builder: (context, constraints) {
                  final columns = constraints.maxWidth >= 980
                      ? 4
                      : constraints.maxWidth >= 560
                      ? 2
                      : 1;
                  final itemWidth =
                      (constraints.maxWidth - (columns - 1) * 12) / columns;
                  return Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      for (final metric in metrics)
                        SizedBox(
                          width: itemWidth,
                          child: _MetricCard(metric: metric),
                        ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 14),
              _WeeklyActivityCard(days: data.dailyActivity),
              const SizedBox(height: 14),
              LayoutBuilder(
                builder: (context, constraints) {
                  final wide = constraints.maxWidth >= 740;
                  final actions = _QuickActions(onNavigate: widget.onNavigate);
                  final activity = _RecentActivity(events: data.recentActivity);
                  if (!wide) {
                    return Column(
                      children: [actions, const SizedBox(height: 14), activity],
                    );
                  }
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(width: 248, child: actions),
                      const SizedBox(width: 14),
                      Expanded(child: activity),
                    ],
                  );
                },
              ),
              const SizedBox(height: 10),
              Text(
                l.sourceCountDefinition,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        );
      },
    );
  }
}

final class _MetricData {
  const _MetricData(this.label, this.value, this.icon, this.accent);
  final String label;
  final String value;
  final IconData icon;
  final Color accent;
}

final class _MetricCard extends StatelessWidget {
  const _MetricCard({required this.metric});
  final _MetricData metric;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Card(
      child: Container(
        height: 112,
        padding: const EdgeInsetsDirectional.all(16),
        decoration: BoxDecoration(
          border: Border.all(color: metric.accent, width: 1.5),
          borderRadius: BorderRadius.circular(StudyRadius.card),
          boxShadow: [
            BoxShadow(
              color: metric.accent.withValues(alpha: dark ? .08 : .12),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 45,
              height: 45,
              decoration: BoxDecoration(
                color: metric.accent.withValues(alpha: .12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(metric.icon, color: metric.accent),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    metric.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  Text(
                    metric.value,
                    maxLines: 1,
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

final class _WeeklyActivityCard extends StatelessWidget {
  const _WeeklyActivityCard({required this.days});
  final List<AdminDailyActivityDto> days;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).languageCode;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Card(
      child: Padding(
        padding: const EdgeInsetsDirectional.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l.weeklyStudyQuizActivity,
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 16,
              children: [
                _Legend(color: StudyColors.skyBlue, label: l.studyMinutes),
                _Legend(color: StudyColors.turquoise, label: l.quizSubmissions),
              ],
            ),
            const SizedBox(height: 14),
            if (days.isEmpty)
              SizedBox(height: 190, child: Center(child: Text(l.empty)))
            else ...[
              Semantics(
                label: days
                    .map(
                      (day) =>
                          '${DateFormat.Md(locale).format(day.day)}: '
                          '${day.studyDurationSeconds ~/ 60} ${l.studyMinutes}, '
                          '${day.quizSubmissions} ${l.quizSubmissions}',
                    )
                    .join('; '),
                child: SizedBox(
                  height: 190,
                  child: CustomPaint(
                    key: const Key('adminWeeklyActivityChart'),
                    painter: _ActivityPainter(
                      direction: Directionality.of(context),
                      study: days
                          .map((day) => day.studyDurationSeconds / 60)
                          .toList(),
                      quizzes: days
                          .map((day) => day.quizSubmissions.toDouble())
                          .toList(),
                      grid: dark
                          ? const Color(0xFF334155)
                          : const Color(0xFFE2E8F0),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  for (var index = 0; index < days.length; index++)
                    Flexible(
                      child: Text(
                        DateFormat.E(locale).format(days[index].day),
                        key: Key('adminChartDay$index'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.labelSmall,
                      ),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

final class _Legend extends StatelessWidget {
  const _Legend({required this.color, required this.label});
  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 9,
        height: 9,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      ),
      const SizedBox(width: 5),
      Text(label, style: Theme.of(context).textTheme.labelSmall),
    ],
  );
}

final class _ActivityPainter extends CustomPainter {
  const _ActivityPainter({
    required this.direction,
    required this.study,
    required this.quizzes,
    required this.grid,
  });

  final ui.TextDirection direction;
  final List<double> study;
  final List<double> quizzes;
  final Color grid;

  @override
  void paint(Canvas canvas, Size size) {
    final plot = Rect.fromLTWH(3, 8, size.width - 6, size.height - 16);
    final gridPaint = Paint()
      ..color = grid
      ..strokeWidth = 1;
    for (var row = 0; row <= 4; row++) {
      final y = plot.top + plot.height * row / 4;
      canvas.drawLine(Offset(plot.left, y), Offset(plot.right, y), gridPaint);
    }
    _drawSeries(canvas, plot, study, StudyColors.skyBlue);
    _drawSeries(canvas, plot, quizzes, StudyColors.turquoise);
  }

  void _drawSeries(Canvas canvas, Rect plot, List<double> values, Color color) {
    if (values.isEmpty) return;
    final peak = math.max(1.0, values.reduce(math.max));
    final points = <Offset>[
      for (var index = 0; index < values.length; index++)
        Offset(
          plot.left +
              (values.length == 1
                  ? plot.width / 2
                  : plot.width *
                        (direction == ui.TextDirection.rtl
                            ? 1 - index / (values.length - 1)
                            : index / (values.length - 1))),
          plot.bottom - (values[index] / peak) * (plot.height - 8),
        ),
    ];
    final line = Path()..moveTo(points.first.dx, points.first.dy);
    for (var index = 1; index < points.length; index++) {
      final before = points[index - 1];
      final after = points[index];
      final middle = (before.dx + after.dx) / 2;
      line.cubicTo(middle, before.dy, middle, after.dy, after.dx, after.dy);
    }
    final fill = Path.from(line)
      ..lineTo(points.last.dx, plot.bottom)
      ..lineTo(points.first.dx, plot.bottom)
      ..close();
    canvas.drawPath(
      fill,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [color.withValues(alpha: .26), color.withValues(alpha: .015)],
        ).createShader(plot),
    );
    canvas.drawPath(
      line,
      Paint()
        ..color = color
        ..strokeWidth = 2.3
        ..style = PaintingStyle.stroke,
    );
    for (final point in points) {
      canvas.drawCircle(point, 3.5, Paint()..color = color);
      canvas.drawCircle(point, 1.5, Paint()..color = Colors.white);
    }
  }

  @override
  bool shouldRepaint(covariant _ActivityPainter oldDelegate) =>
      oldDelegate.direction != direction ||
      oldDelegate.study != study ||
      oldDelegate.quizzes != quizzes ||
      oldDelegate.grid != grid;
}

final class _QuickActions extends StatelessWidget {
  const _QuickActions({required this.onNavigate});
  final ValueChanged<int>? onNavigate;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsetsDirectional.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l.quickActions,
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: onNavigate == null ? null : () => onNavigate!(9),
              icon: const Icon(Icons.picture_as_pdf_outlined),
              label: Text(l.uploadPdf),
            ),
            OutlinedButton.icon(
              onPressed: onNavigate == null ? null : () => onNavigate!(11),
              icon: const Icon(Icons.add_circle_outline),
              label: Text(l.createQuizAction),
            ),
            OutlinedButton.icon(
              onPressed: onNavigate == null ? null : () => onNavigate!(13),
              icon: const Icon(Icons.campaign_outlined),
              label: Text(l.sendAnnouncementAction),
            ),
          ],
        ),
      ),
    );
  }
}

final class _RecentActivity extends StatelessWidget {
  const _RecentActivity({required this.events});
  final List<AdminAuditEventDto> events;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsetsDirectional.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l.recentActivity,
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            if (events.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 24),
                child: Text(l.noRecentActivity),
              )
            else
              for (final event in events.take(5))
                ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: const CircleAvatar(
                    radius: 18,
                    child: Icon(Icons.history_rounded, size: 18),
                  ),
                  title: Text(
                    '${event.action} · ${event.route}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: Text(
                    DateFormat.yMd(
                      Localizations.localeOf(context).languageCode,
                    ).add_jm().format(event.occurredAt.toLocal()),
                  ),
                ),
          ],
        ),
      ),
    );
  }
}

final class _OverviewSkeleton extends StatelessWidget {
  const _OverviewSkeleton();

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsetsDirectional.all(20),
    children: [
      const LinearProgressIndicator(),
      const SizedBox(height: 20),
      Wrap(
        spacing: 12,
        runSpacing: 12,
        children: [
          for (var index = 0; index < 4; index++)
            SizedBox(
              width: 210,
              height: 108,
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 90,
                        height: 12,
                        color: Theme.of(
                          context,
                        ).colorScheme.surfaceContainerHighest,
                      ),
                      const SizedBox(height: 16),
                      Container(
                        width: 56,
                        height: 24,
                        color: Theme.of(
                          context,
                        ).colorScheme.surfaceContainerHighest,
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
      const SizedBox(height: 14),
      Card(
        child: SizedBox(
          height: 245,
          child: Center(child: Text(AppLocalizations.of(context).loading)),
        ),
      ),
    ],
  );
}
