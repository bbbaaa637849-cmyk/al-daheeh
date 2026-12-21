import 'package:api_client/api_client.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:student_mobile/features/assistant/domain/ai_entities.dart';
import 'package:student_mobile/features/assistant/presentation/assistant_providers.dart';
import 'package:student_mobile/features/assistant/presentation/assistant_screen.dart';
import 'package:student_mobile/features/auth/domain/student_profile.dart';
import 'package:student_mobile/features/auth/presentation/profile_screen.dart';
import 'package:student_mobile/features/calculator/presentation/calculator_screen.dart';
import 'package:student_mobile/features/catalog/domain/catalog_entities.dart';
import 'package:student_mobile/features/catalog/presentation/catalog_controller.dart';
import 'package:student_mobile/features/catalog/presentation/widgets/daheeh_bottom_navigation_bar.dart';
import 'package:student_mobile/features/notifications/data/api_notification_repository.dart';
import 'package:student_mobile/features/notifications/presentation/notification_center_screen.dart';
import 'package:student_mobile/features/planner/domain/planner_entities.dart';
import 'package:student_mobile/features/planner/presentation/planner_screen.dart';
import 'package:student_mobile/features/progress/data/progress_repository.dart';
import 'package:student_mobile/features/progress/presentation/progress_dashboard_screen.dart';
import 'package:student_mobile/features/questions/presentation/question_bank_screen.dart';
import 'package:student_mobile/features/reader/presentation/pdf_reader_screen.dart';
import 'package:student_mobile/features/workspace/presentation/note_editor_screen.dart';
import 'package:student_mobile/features/workspace/presentation/personal_workspace_screen.dart';
import 'package:student_mobile/l10n/generated/app_localizations.dart';
import 'package:study_design_system/design_system.dart';

typedef _HomePlannerSnapshot = ({
  PlannerSummary summary,
  List<StudyTask> tasks
});

final _homePlannerProvider =
    FutureProvider.family<_HomePlannerSnapshot, String>((ref, userId) async {
  final repository = ref.watch(plannerRepositoryProvider);
  final today = DateTime.now();
  final summary = await repository.dashboard(today);
  final page = await repository.listTasks(
    today: today,
    fromDate: today,
    toDate: today,
    bucket: 'range',
    offset: 0,
  );
  return (summary: summary, tasks: page.items.take(3).toList(growable: false));
});

final class StudentHomeScreen extends StatefulWidget {
  const StudentHomeScreen({super.key, required this.user});

  final StudentProfile user;

  @override
  State<StudentHomeScreen> createState() => _StudentHomeScreenState();
}

final class _StudentHomeScreenState extends State<StudentHomeScreen> {
  var _index = 0;
  final _loadedIndexes = <int>{0};

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context);
    final labels = [
      localizations.homeNavigation,
      localizations.subjectsTitle,
      localizations.assistantTitle,
      localizations.plannerTitle,
      localizations.profileTitle,
      localizations.calculatorTitle,
      localizations.questionBankTitle,
      localizations.workspaceTitle,
    ];
    const icons = [
      Icons.home_outlined,
      Icons.auto_stories_outlined,
      Icons.auto_awesome_outlined,
      Icons.calendar_month_outlined,
      Icons.person_outline,
      Icons.calculate_outlined,
      Icons.quiz_outlined,
      Icons.bookmark_border,
    ];
    const selectedIcons = [
      Icons.home_rounded,
      Icons.auto_stories_rounded,
      Icons.auto_awesome,
      Icons.calendar_month_rounded,
      Icons.person,
      Icons.calculate,
      Icons.quiz_rounded,
      Icons.bookmark,
    ];
    final wide = MediaQuery.sizeOf(context).width >= 840;
    final screens = [
      SubjectsScreen(user: widget.user),
      const ExploreContentScreen(),
      const AssistantScreen(),
      const PlannerScreen(),
      ProfileScreen(user: widget.user),
      CalculatorScreen(userId: widget.user.id),
      const QuestionBankScreen(),
      PersonalWorkspaceScreen(userId: widget.user.id),
    ];
    final content = IndexedStack(
      index: _index,
      children: [
        for (var index = 0; index < screens.length; index += 1)
          if (_loadedIndexes.contains(index))
            screens[index]
          else
            const SizedBox.shrink(),
      ],
    );
    return Scaffold(
      body: wide
          ? Row(children: [
              NavigationRail(
                extended: MediaQuery.sizeOf(context).width >= 1200,
                scrollable: true,
                selectedIndex: _index,
                onDestinationSelected: _select,
                destinations: [
                  for (var index = 0; index < labels.length; index++)
                    NavigationRailDestination(
                      icon: Icon(icons[index]),
                      selectedIcon: Icon(selectedIcons[index]),
                      label: Text(labels[index]),
                    ),
                ],
              ),
              const VerticalDivider(width: 1),
              Expanded(child: content),
            ])
          : content,
      bottomNavigationBar: wide
          ? null
          : DaheehBottomNavigationBar(
              key: const Key('studentBottomNavigation'),
              selectedIndex: _index < 5 ? _index : 0,
              onDestinationSelected: _select,
              destinations: [
                DaheehNavigationDestination(
                  itemKey: const Key('homeNavigation'),
                  icon: icons[0],
                  selectedIcon: selectedIcons[0],
                  label: labels[0],
                ),
                DaheehNavigationDestination(
                  itemKey: const Key('subjectsNavigation'),
                  icon: icons[1],
                  selectedIcon: selectedIcons[1],
                  label: labels[1],
                ),
                DaheehNavigationDestination(
                  itemKey: const Key('assistantNavigation'),
                  icon: icons[2],
                  selectedIcon: selectedIcons[2],
                  label: labels[2],
                ),
                DaheehNavigationDestination(
                  itemKey: const Key('openPlanner'),
                  icon: icons[3],
                  selectedIcon: selectedIcons[3],
                  label: labels[3],
                ),
                DaheehNavigationDestination(
                  itemKey: const Key('profileNavigation'),
                  icon: icons[4],
                  selectedIcon: selectedIcons[4],
                  label: labels[4],
                ),
              ],
            ),
    );
  }

  void _select(int index) => setState(() {
        _index = index;
        _loadedIndexes.add(index);
      });
}

final class SubjectsScreen extends ConsumerWidget {
  const SubjectsScreen({super.key, required this.user});

  final StudentProfile user;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final localizations = AppLocalizations.of(context);
    final locale =
        Localizations.localeOf(context).languageCode == 'ar' ? 'ar' : 'en';
    final subjects = ref.watch(subjectsProvider);
    final unread = ref.watch(unreadNotificationCountProvider(user.id));
    final progress = ref.watch(progressDashboardProvider(locale));
    final planner = ref.watch(_homePlannerProvider(user.id));
    final colorScheme = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: colorScheme.surface,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            await Future.wait([
              ref.refresh(subjectsProvider.future),
              ref.refresh(progressDashboardProvider(locale).future),
              ref.refresh(_homePlannerProvider(user.id).future),
            ]);
            ref.invalidate(unreadNotificationCountProvider(user.id));
          },
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverPadding(
                padding: const EdgeInsetsDirectional.fromSTEB(16, 16, 16, 0),
                sliver: SliverToBoxAdapter(
                  child: _HomeHeader(
                    greeting: localizations.welcomeUser(user.displayName),
                    brandName: localizations.appTitle,
                    notificationButton: IconButton(
                      key: const Key('openNotifications'),
                      tooltip: localizations.notificationsTitle,
                      onPressed: () async {
                        await Navigator.of(context)
                            .push(MaterialPageRoute<void>(
                          builder: (_) =>
                              NotificationCenterScreen(userId: user.id),
                        ));
                        ref.invalidate(
                            unreadNotificationCountProvider(user.id));
                      },
                      icon: Badge(
                        isLabelVisible: (unread.valueOrNull ?? 0) > 0,
                        label: Text('${unread.valueOrNull ?? 0}'),
                        child: Icon(
                          unread.hasError
                              ? Icons.notifications_paused_outlined
                              : Icons.notifications_outlined,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 16, 0),
                sliver: SliverToBoxAdapter(
                  child: _HomeProgressCard(
                    progress: progress,
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) =>
                            ProgressDashboardScreen(userId: user.id),
                      ),
                    ),
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsetsDirectional.fromSTEB(20, 24, 20, 10),
                sliver: SliverToBoxAdapter(
                  child: StudySectionHeader(
                    icon: Icons.auto_stories_rounded,
                    title: localizations.subjectsTitle,
                  ),
                ),
              ),
              ..._subjectsSlivers(
                context: context,
                subjects: subjects,
                emptyMessage: localizations.noSubjects,
                errorMessage: localizations.contentLoadFailed,
                retryLabel: localizations.retry,
                onRetry: () => ref.invalidate(subjectsProvider),
              ),
              SliverPadding(
                padding: const EdgeInsetsDirectional.fromSTEB(20, 24, 20, 10),
                sliver: SliverToBoxAdapter(
                  child: StudySectionHeader(
                    key: const Key('homeTodayTasksSection'),
                    icon: Icons.task_alt_rounded,
                    title: localizations.homeTodayTasks,
                    trailing: TextButton(
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const PlannerScreen(),
                        ),
                      ),
                      child: Text(localizations.homeViewAll),
                    ),
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsetsDirectional.symmetric(horizontal: 16),
                sliver: SliverToBoxAdapter(
                  child: _HomeTasks(
                    planner: planner,
                    onOpenPlanner: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const PlannerScreen(),
                      ),
                    ),
                    onRetry: () =>
                        ref.invalidate(_homePlannerProvider(user.id)),
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsetsDirectional.fromSTEB(20, 24, 20, 10),
                sliver: SliverToBoxAdapter(
                  child: StudySectionHeader(
                    icon: Icons.grid_view_rounded,
                    title: localizations.homeStudyTools,
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsetsDirectional.fromSTEB(16, 0, 16, 32),
                sliver: SliverToBoxAdapter(
                  child: _HomeTools(userId: user.id),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

final class _HomeHeader extends StatelessWidget {
  const _HomeHeader({
    required this.greeting,
    required this.brandName,
    required this.notificationButton,
  });

  final String greeting;
  final String brandName;
  final Widget notificationButton;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Row(
      children: [
        Container(
          key: const Key('homeBrandLogo'),
          width: 52,
          height: 52,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: colors.primaryContainer.withValues(alpha: 0.58),
            borderRadius: BorderRadius.circular(StudyRadius.card),
          ),
          child: Padding(
            padding: const EdgeInsets.all(5),
            child: Image.asset(
              'assets/branding/al-daheeh-icon-v1.png',
              fit: BoxFit.contain,
              semanticLabel: brandName,
            ),
          ),
        ),
        const SizedBox(width: StudySpace.sm),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                brandName,
                key: const Key('homeBrandName'),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      color: colors.primary,
                      fontWeight: FontWeight.w900,
                    ),
              ),
              Text(
                greeting,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: colors.onSurface,
                      fontWeight: FontWeight.w900,
                    ),
              ),
            ],
          ),
        ),
        notificationButton,
      ],
    );
  }
}

final class _HomeProgressCard extends StatelessWidget {
  const _HomeProgressCard({
    required this.progress,
    required this.onTap,
  });

  final AsyncValue<ProgressDashboardDto> progress;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = StudyPalette.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final foreground = dark ? StudyColors.darkText : Colors.white;
    return Card(
      key: const Key('homeProgressCard'),
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Ink(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: AlignmentDirectional.topStart,
              end: AlignmentDirectional.bottomEnd,
              colors: dark
                  ? const [StudyColors.darkSurface, StudyColors.darkBorder]
                  : [palette.info, palette.cyan],
            ),
          ),
          child: Padding(
            padding: const EdgeInsetsDirectional.all(StudySpace.md),
            child: progress.when(
              loading: () => SizedBox(
                height: 116,
                child: Center(
                  child: CircularProgressIndicator(color: foreground),
                ),
              ),
              error: (_, __) => SizedBox(
                height: 116,
                child: Row(
                  children: [
                    Icon(
                      Icons.cloud_off_outlined,
                      color: foreground,
                      size: 34,
                    ),
                    const SizedBox(width: StudySpace.sm),
                    Expanded(
                      child: Text(
                        l10n.progressLoadFailed,
                        style: TextStyle(color: foreground),
                      ),
                    ),
                    Icon(Icons.refresh_rounded, color: foreground),
                  ],
                ),
              ),
              data: (data) => _ProgressSnapshot(data: data),
            ),
          ),
        ),
      ),
    );
  }
}

final class _ProgressSnapshot extends StatelessWidget {
  const _ProgressSnapshot({required this.data});

  final ProgressDashboardDto data;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final foreground = dark ? StudyColors.darkText : Colors.white;
    final average = data.overview.readingAveragePercent;
    final normalized = ((average ?? 0) / 100).clamp(0.0, 1.0);
    final formatted = average == null
        ? '—'
        : '${MaterialLocalizations.of(context).formatDecimal(average.round())}%';
    return Row(
      children: [
        SizedBox.square(
          dimension: 92,
          child: Stack(
            alignment: Alignment.center,
            children: [
              SizedBox.square(
                dimension: 82,
                child: CircularProgressIndicator(
                  value: normalized,
                  strokeWidth: 8,
                  color: dark ? StudyColors.cyan : Colors.white,
                  backgroundColor: foreground.withValues(alpha: 0.22),
                  strokeCap: StrokeCap.round,
                ),
              ),
              Text(
                formatted,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: foreground,
                      fontWeight: FontWeight.w900,
                    ),
              ),
            ],
          ),
        ),
        const SizedBox(width: StudySpace.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.homeProgressSnapshot,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: foreground,
                      fontWeight: FontWeight.w900,
                    ),
              ),
              const SizedBox(height: StudySpace.xs),
              Text(
                l10n.progressReadingAverage,
                style: TextStyle(color: foreground.withValues(alpha: 0.86)),
              ),
              const SizedBox(height: StudySpace.xs),
              Wrap(
                spacing: StudySpace.md,
                runSpacing: StudySpace.xxs,
                children: [
                  _WhiteMetric(
                    icon: Icons.task_alt_rounded,
                    label:
                        '${data.overview.completedLessons} ${l10n.progressCompletedLessons}',
                  ),
                  _WhiteMetric(
                    icon: Icons.timer_outlined,
                    label: _formatDuration(
                      l10n,
                      data.overview.studyDurationSeconds,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        Icon(Icons.chevron_right_rounded, color: foreground),
      ],
    );
  }
}

final class _WhiteMetric extends StatelessWidget {
  const _WhiteMetric({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon,
              color: Theme.of(context).brightness == Brightness.dark
                  ? StudyColors.darkText
                  : Colors.white,
              size: 17),
          const SizedBox(width: StudySpace.xxs),
          Text(
            label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: (Theme.of(context).brightness == Brightness.dark
                          ? StudyColors.darkText
                          : Colors.white)
                      .withValues(alpha: 0.92),
                  fontWeight: FontWeight.w700,
                ),
          ),
        ],
      );
}

final class _HomeTasks extends StatelessWidget {
  const _HomeTasks({
    required this.planner,
    required this.onOpenPlanner,
    required this.onRetry,
  });

  final AsyncValue<_HomePlannerSnapshot> planner;
  final VoidCallback onOpenPlanner;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return planner.when(
      loading: () => const Card(
        margin: EdgeInsets.zero,
        child: SizedBox(
          height: 92,
          child: Center(child: CircularProgressIndicator()),
        ),
      ),
      error: (_, __) => Card(
        margin: EdgeInsets.zero,
        child: ListTile(
          leading: const Icon(Icons.cloud_off_outlined),
          title: Text(l10n.plannerLoadFailed),
          trailing: IconButton(
            tooltip: l10n.retry,
            onPressed: onRetry,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ),
      ),
      data: (snapshot) {
        if (snapshot.tasks.isEmpty) {
          return Card(
            margin: EdgeInsets.zero,
            child: ListTile(
              onTap: onOpenPlanner,
              leading: const Icon(Icons.event_available_outlined),
              title: Text(l10n.homeNoTasks),
              trailing: const Icon(Icons.add_circle_outline_rounded),
            ),
          );
        }
        return Column(
          children: [
            for (final task in snapshot.tasks)
              Card(
                margin: const EdgeInsetsDirectional.only(bottom: 8),
                child: ListTile(
                  onTap: onOpenPlanner,
                  leading: Icon(
                    task.completed
                        ? Icons.check_circle_rounded
                        : Icons.radio_button_unchecked_rounded,
                    color: task.completed
                        ? StudyPalette.of(context).success
                        : Theme.of(context).colorScheme.primary,
                  ),
                  title: Text(
                    task.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  subtitle: Text(l10n.plannerMinutes(task.estimatedMinutes)),
                  trailing: const Icon(Icons.chevron_right_rounded),
                ),
              ),
          ],
        );
      },
    );
  }
}

final class _HomeTools extends StatelessWidget {
  const _HomeTools({required this.userId});

  final String userId;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = StudyPalette.of(context);
    final tools = [
      (
        l10n.calculatorTitle,
        Icons.calculate_outlined,
        palette.info,
        () => Navigator.of(context).push(MaterialPageRoute<void>(
              builder: (_) => CalculatorScreen(userId: userId),
            )),
      ),
      (
        l10n.questionBankTitle,
        Icons.quiz_outlined,
        palette.turquoise,
        () => Navigator.of(context).push(MaterialPageRoute<void>(
              builder: (_) => const QuestionBankScreen(),
            )),
      ),
      (
        l10n.workspaceTitle,
        Icons.bookmark_outline_rounded,
        Theme.of(context).colorScheme.primary,
        () => Navigator.of(context).push(MaterialPageRoute<void>(
              builder: (_) => PersonalWorkspaceScreen(userId: userId),
            )),
      ),
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = (constraints.maxWidth - 16) / 3;
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var index = 0; index < tools.length; index++) ...[
              if (index > 0) const SizedBox(width: 8),
              SizedBox(
                width: width,
                child: _HomeToolCard(
                  key: index == 0 ? const Key('openCalculator') : null,
                  label: tools[index].$1,
                  icon: tools[index].$2,
                  color: tools[index].$3,
                  onTap: tools[index].$4,
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}

final class _HomeToolCard extends StatelessWidget {
  const _HomeToolCard({
    super.key,
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Card(
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: StudySpace.xs,
              vertical: StudySpace.md,
            ),
            child: Column(
              children: [
                StudyTonalIcon(icon: icon, color: color, size: 42),
                const SizedBox(height: StudySpace.xs),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelLarge,
                ),
              ],
            ),
          ),
        ),
      );
}

String _formatDuration(AppLocalizations l10n, int seconds) {
  final hours = seconds ~/ 3600;
  final minutes = (seconds % 3600) ~/ 60;
  final remainder = seconds % 60;
  return l10n.progressDuration(hours, minutes, remainder);
}

List<Widget> _subjectsSlivers({
  required BuildContext context,
  required AsyncValue<List<CatalogNamedItem>> subjects,
  required String emptyMessage,
  required String errorMessage,
  required String retryLabel,
  required VoidCallback onRetry,
}) {
  return subjects.when(
    loading: () => [
      const SliverToBoxAdapter(
        child: SizedBox(
          height: 96,
          child: Center(child: CircularProgressIndicator()),
        ),
      ),
    ],
    error: (_, __) => [
      SliverToBoxAdapter(
        child: SizedBox(
          height: 190,
          child: _SubjectsMessage(
            icon: Icons.cloud_off_rounded,
            message: errorMessage,
            actionLabel: retryLabel,
            onAction: onRetry,
          ),
        ),
      ),
    ],
    data: (items) => items.isEmpty
        ? [
            SliverToBoxAdapter(
              child: SizedBox(
                height: 170,
                child: _SubjectsMessage(
                  icon: Icons.menu_book_rounded,
                  message: emptyMessage,
                ),
              ),
            ),
          ]
        : [
            SliverPadding(
              padding: const EdgeInsetsDirectional.symmetric(horizontal: 16),
              sliver: SliverLayoutBuilder(
                builder: (context, constraints) {
                  final columns = constraints.crossAxisExtent >= 900
                      ? 4
                      : constraints.crossAxisExtent >= 560
                          ? 3
                          : 2;
                  return SliverGrid.builder(
                    itemCount: items.length,
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: columns,
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                      childAspectRatio: 1.15,
                    ),
                    itemBuilder: (_, index) {
                      final subject = items[index];
                      return _SubjectCard(
                        key: Key('subject-${subject.id}'),
                        subject: subject,
                        paletteIndex: index,
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) =>
                                SubjectDetailScreen(subject: subject),
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
  );
}

final class _SubjectCard extends StatelessWidget {
  const _SubjectCard({
    super.key,
    required this.subject,
    required this.paletteIndex,
    required this.onTap,
  });

  final CatalogNamedItem subject;
  final int paletteIndex;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final palette = StudyPalette.of(context);
    final (background, accent, icon) = switch (paletteIndex % 4) {
      0 => (palette.softBlue, palette.info, Icons.calculate_rounded),
      1 => (palette.softAmber, palette.warning, Icons.science_rounded),
      2 => (palette.softTurquoise, palette.turquoise, Icons.biotech_rounded),
      _ => (
          palette.softViolet,
          colorScheme.primary,
          Icons.auto_stories_rounded
        ),
    };
    return Semantics(
      button: true,
      label: subject.name,
      child: Material(
        color: background,
        borderRadius: BorderRadius.circular(24),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsetsDirectional.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    icon,
                    color: accent,
                    size: 24,
                  ),
                ),
                const SizedBox(height: StudySpace.xs),
                Expanded(
                  child: Align(
                    alignment: AlignmentDirectional.bottomStart,
                    child: Text(
                      subject.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            color: colorScheme.onSurface,
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

final class _SubjectsMessage extends StatelessWidget {
  const _SubjectsMessage({
    required this.icon,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => StudyStateView(
        icon: icon,
        title: message,
        actionLabel: actionLabel,
        onAction: onAction,
      );
}

final class SubjectDetailScreen extends ConsumerStatefulWidget {
  const SubjectDetailScreen({super.key, required this.subject});

  final CatalogNamedItem subject;

  @override
  ConsumerState<SubjectDetailScreen> createState() =>
      _SubjectDetailScreenState();
}

final class _SubjectDetailScreenState
    extends ConsumerState<SubjectDetailScreen> {
  final _search = TextEditingController();
  String? _kind;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context);
    final chapters = ref.watch(chaptersProvider(widget.subject.id));
    final content = ref.watch(subjectContentProvider(widget.subject.id));
    final locale = ref.watch(contentLocaleProvider);
    final subjectProgress = ref
        .watch(progressDashboardProvider(locale))
        .valueOrNull
        ?.subjects
        .where((item) => item.subjectId == widget.subject.id)
        .firstOrNull;
    final query = _search.text.trim().toLowerCase();
    final filteredChapters = chapters.whenData((items) => items
        .where((item) => item.name.toLowerCase().contains(query))
        .toList());
    final filteredContent = content.whenData((items) => items
        .where((item) =>
            (_kind == null || item.kind == _kind) &&
            (item.title.toLowerCase().contains(query) ||
                (item.description?.toLowerCase().contains(query) ?? false)))
        .toList());
    return Scaffold(
      appBar: AppBar(title: Text(widget.subject.name)),
      body: ListView(
        padding: const EdgeInsetsDirectional.all(16),
        children: [
          TextField(
            key: const Key('subjectContentSearch'),
            controller: _search,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: localizations.searchContent,
              prefixIcon: const Icon(Icons.search_rounded),
            ),
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(children: [
                for (final (kind, label) in [
                  (null, localizations.quizAllSubjects),
                  ('book', localizations.workspaceBooks),
                  ('summary', localizations.workspaceSummaries),
                  ('lesson', localizations.lessonsTitle),
                ])
                  Padding(
                      padding: const EdgeInsetsDirectional.only(end: 8),
                      child: ChoiceChip(
                        label: Text(label),
                        selected: _kind == kind,
                        onSelected: (_) => setState(() => _kind = kind),
                      )),
              ])),
          const SizedBox(height: 16),
          if (subjectProgress != null &&
              subjectProgress.availableLessons > 0) ...[
            Card(
                child: Padding(
              padding: const EdgeInsetsDirectional.all(16),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(localizations.progressLessonsOf(
                        subjectProgress.completedLessons,
                        subjectProgress.availableLessons)),
                    const SizedBox(height: 8),
                    StudyGradientBar(
                        value: subjectProgress.completedLessons /
                            subjectProgress.availableLessons),
                  ]),
            )),
            const SizedBox(height: 16),
          ],
          if (widget.subject.description != null) ...[
            Text(widget.subject.description!),
            const SizedBox(height: 24),
          ],
          Text(localizations.chaptersTitle,
              style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          _AsyncSection<CatalogNamedItem>(
            value: filteredChapters,
            emptyMessage: localizations.noChapters,
            errorMessage: localizations.contentLoadFailed,
            itemBuilder: (chapter) => Card(
              child: ListTile(
                leading: const Icon(Icons.format_list_numbered),
                title: Text(chapter.name),
                subtitle: chapter.description == null
                    ? null
                    : Text(chapter.description!),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => ChapterLessonsScreen(chapter: chapter),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 24),
          Text(localizations.subjectContentTitle,
              style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          _AsyncSection<CatalogContent>(
            value: filteredContent,
            emptyMessage: localizations.noContent,
            errorMessage: localizations.contentLoadFailed,
            itemBuilder: (item) => ContentCard(item: item),
          ),
        ],
      ),
    );
  }
}

final class ChapterLessonsScreen extends ConsumerStatefulWidget {
  const ChapterLessonsScreen({super.key, required this.chapter});

  final CatalogNamedItem chapter;

  @override
  ConsumerState<ChapterLessonsScreen> createState() =>
      _ChapterLessonsScreenState();
}

final class _ChapterLessonsScreenState
    extends ConsumerState<ChapterLessonsScreen> {
  late Future<CatalogPage<CatalogContent>> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<CatalogPage<CatalogContent>> _load() {
    return ref.read(catalogRepositoryProvider).listContent(
          locale: ref.read(contentLocaleProvider),
          kind: 'lesson',
          chapterId: widget.chapter.id,
        );
  }

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(widget.chapter.name)),
      body: FutureBuilder<CatalogPage<CatalogContent>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return _loading(localizations.loadingContent);
          }
          if (snapshot.hasError) {
            return _ErrorState(
              message: localizations.contentLoadFailed,
              onRetry: () => setState(() => _future = _load()),
            );
          }
          final items = snapshot.data!.items;
          if (items.isEmpty) {
            return _EmptyState(message: localizations.noLessons);
          }
          return ListView.builder(
            padding: const EdgeInsetsDirectional.all(16),
            itemCount: items.length,
            itemBuilder: (_, index) => ContentCard(item: items[index]),
          );
        },
      ),
    );
  }
}

final class ExploreContentScreen extends ConsumerStatefulWidget {
  const ExploreContentScreen({super.key, this.initialQuery, this.initialKind});

  final String? initialQuery;
  final String? initialKind;

  @override
  ConsumerState<ExploreContentScreen> createState() =>
      _ExploreContentScreenState();
}

final class _ExploreContentScreenState
    extends ConsumerState<ExploreContentScreen> {
  late final _searchController =
      TextEditingController(text: widget.initialQuery ?? '');
  String? _kind;
  String? _categoryId;
  late Future<CatalogPage<CatalogContent>> _future;

  @override
  void initState() {
    super.initState();
    _kind = widget.initialKind;
    _future = _load();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<CatalogPage<CatalogContent>> _load() {
    return ref.read(catalogRepositoryProvider).listContent(
          locale: ref.read(contentLocaleProvider),
          kind: _kind,
          categoryId: _categoryId,
          query: _searchController.text,
        );
  }

  void _search() {
    setState(() {
      _future = _load();
    });
  }

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context);
    final categories = ref.watch(categoriesProvider).value ?? const [];
    final colorScheme = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: colorScheme.surface,
      body: SafeArea(
        child: CustomScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          slivers: [
            SliverPadding(
              padding: const EdgeInsetsDirectional.fromSTEB(16, 16, 16, 0),
              sliver: SliverToBoxAdapter(
                child: _ExploreHeader(
                  title: localizations.exploreTitle,
                  subtitle: localizations.exploreHeroSubtitle,
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsetsDirectional.fromSTEB(16, 14, 16, 0),
              sliver: SliverToBoxAdapter(
                child: Container(
                  padding: const EdgeInsetsDirectional.all(14),
                  decoration: BoxDecoration(
                    color: colorScheme.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: colorScheme.outlineVariant.withValues(alpha: 0.6),
                    ),
                  ),
                  child: Column(
                    children: [
                      TextField(
                        key: const Key('contentSearchField'),
                        controller: _searchController,
                        textInputAction: TextInputAction.search,
                        onSubmitted: (_) => _search(),
                        decoration: InputDecoration(
                          hintText: localizations.searchContent,
                          prefixIcon: const Icon(Icons.search_rounded),
                          suffixIcon: Padding(
                            padding: const EdgeInsetsDirectional.all(5),
                            child: IconButton.filled(
                              key: const Key('contentSearchAction'),
                              tooltip: localizations.searchAction,
                              onPressed: _search,
                              icon: const Icon(Icons.arrow_forward_rounded),
                            ),
                          ),
                          filled: true,
                          fillColor: colorScheme.surface,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(18),
                            borderSide: BorderSide.none,
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(18),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            _KindChip(
                              icon: Icons.grid_view_rounded,
                              label: localizations.allContent,
                              selected: _kind == null,
                              onSelected: () {
                                _kind = null;
                                _search();
                              },
                            ),
                            _KindChip(
                              icon: Icons.menu_book_rounded,
                              label: localizations.booksTitle,
                              selected: _kind == 'book',
                              onSelected: () {
                                _kind = 'book';
                                _search();
                              },
                            ),
                            _KindChip(
                              icon: Icons.summarize_rounded,
                              label: localizations.summariesTitle,
                              selected: _kind == 'summary',
                              onSelected: () {
                                _kind = 'summary';
                                _search();
                              },
                            ),
                            _KindChip(
                              icon: Icons.play_lesson_rounded,
                              label: localizations.lessonsTitle,
                              selected: _kind == 'lesson',
                              onSelected: () {
                                _kind = 'lesson';
                                _search();
                              },
                            ),
                          ],
                        ),
                      ),
                      if (categories.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        DropdownButtonFormField<String?>(
                          key: const Key('categoryFilter'),
                          initialValue: _categoryId,
                          isExpanded: true,
                          decoration: InputDecoration(
                            labelText: localizations.categoryFilter,
                            prefixIcon: const Icon(Icons.category_rounded),
                            filled: true,
                            fillColor: colorScheme.surface,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(18),
                              borderSide: BorderSide.none,
                            ),
                          ),
                          items: [
                            DropdownMenuItem<String?>(
                              value: null,
                              child: Text(localizations.allCategories),
                            ),
                            ...categories.map(
                              (item) => DropdownMenuItem<String?>(
                                value: item.id,
                                child: Text(item.name),
                              ),
                            ),
                          ],
                          onChanged: (value) {
                            _categoryId = value;
                            _search();
                          },
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsetsDirectional.fromSTEB(20, 22, 20, 10),
              sliver: SliverToBoxAdapter(
                child: Row(
                  children: [
                    Icon(
                      Icons.widgets_rounded,
                      color: colorScheme.primary,
                      size: 24,
                    ),
                    const SizedBox(width: 10),
                    Text(
                      localizations.subjectContentTitle,
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                  ],
                ),
              ),
            ),
            FutureBuilder<CatalogPage<CatalogContent>>(
              future: _future,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const SliverToBoxAdapter(
                    child: SizedBox(
                      height: 180,
                      child: Center(child: CircularProgressIndicator()),
                    ),
                  );
                }
                if (snapshot.hasError) {
                  return SliverToBoxAdapter(
                    child: _ExploreMessage(
                      icon: Icons.cloud_off_rounded,
                      message: localizations.contentLoadFailed,
                      actionLabel: localizations.retry,
                      onAction: _search,
                    ),
                  );
                }
                final items = snapshot.data!.items;
                if (items.isEmpty) {
                  return SliverToBoxAdapter(
                    child: _ExploreMessage(
                      icon: Icons.search_off_rounded,
                      message: localizations.noSearchResults,
                    ),
                  );
                }
                return SliverPadding(
                  padding: const EdgeInsetsDirectional.fromSTEB(16, 0, 16, 24),
                  sliver: SliverList.separated(
                    itemCount: items.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (_, index) =>
                        _ExploreContentCard(item: items[index]),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

final class _ExploreHeader extends StatelessWidget {
  const _ExploreHeader({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsetsDirectional.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
          colors: [
            colorScheme.primaryContainer,
            Color.alphaBlend(
              colorScheme.secondary.withValues(alpha: 0.14),
              colorScheme.primaryContainer,
            ),
          ],
        ),
        borderRadius: BorderRadius.circular(28),
      ),
      child: Row(
        children: [
          Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              color: colorScheme.primary,
              borderRadius: BorderRadius.circular(19),
              boxShadow: [
                BoxShadow(
                  color: colorScheme.primary.withValues(alpha: 0.24),
                  blurRadius: 16,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Icon(
              Icons.travel_explore_rounded,
              color: colorScheme.onPrimary,
              size: 31,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        color: colorScheme.onPrimaryContainer,
                        fontWeight: FontWeight.w900,
                      ),
                ),
                const SizedBox(height: 5),
                Text(
                  subtitle,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: colorScheme.onPrimaryContainer
                            .withValues(alpha: 0.76),
                        height: 1.35,
                      ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

final class _ExploreContentCard extends StatelessWidget {
  const _ExploreContentCard({required this.item});

  final CatalogContent item;

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    return Material(
      key: Key('content-${item.id}'),
      color: colorScheme.surfaceContainerLow,
      borderRadius: BorderRadius.circular(22),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => ContentDetailScreen(contentId: item.id),
          ),
        ),
        child: Padding(
          padding: const EdgeInsetsDirectional.all(16),
          child: Row(
            children: [
              Container(
                width: 54,
                height: 62,
                decoration: BoxDecoration(
                  color: colorScheme.secondaryContainer,
                  borderRadius: BorderRadius.circular(17),
                ),
                child: Icon(
                  _kindIcon(item.kind),
                  color: colorScheme.onSecondaryContainer,
                  size: 28,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _kindLabel(localizations, item.kind),
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                            color: colorScheme.primary,
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      item.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                    if (item.description != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        item.description!,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                              height: 1.3,
                            ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Icon(
                item.isFavorite
                    ? Icons.favorite_rounded
                    : Icons.arrow_forward_rounded,
                color: item.isFavorite
                    ? colorScheme.primary
                    : colorScheme.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

final class _ExploreMessage extends StatelessWidget {
  const _ExploreMessage({
    required this.icon,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(24, 8, 24, 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: colorScheme.surfaceContainerHighest,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: colorScheme.primary, size: 29),
          ),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style:
                Theme.of(context).textTheme.bodyMedium?.copyWith(height: 1.4),
          ),
          if (onAction != null && actionLabel != null) ...[
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onAction,
              icon: const Icon(Icons.refresh_rounded),
              label: Text(actionLabel!),
            ),
          ],
        ],
      ),
    );
  }
}

final class LibraryScreen extends ConsumerWidget {
  const LibraryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final localizations = AppLocalizations.of(context);
    final library = ref.watch(libraryProvider);
    return Scaffold(
      appBar: AppBar(title: Text(localizations.libraryTitle)),
      body: library.when(
        loading: () => _loading(localizations.loadingContent),
        error: (_, __) => _ErrorState(
          message: localizations.contentLoadFailed,
          onRetry: () => ref.invalidate(libraryProvider),
        ),
        data: (data) {
          if (data.favorites.isEmpty && data.recent.isEmpty) {
            return _EmptyState(message: localizations.emptyLibrary);
          }
          return RefreshIndicator(
            onRefresh: () => ref.refresh(libraryProvider.future),
            child: ListView(
              padding: const EdgeInsetsDirectional.all(16),
              children: [
                Text(localizations.favoritesTitle,
                    style: Theme.of(context).textTheme.titleLarge),
                if (data.favorites.isEmpty)
                  _EmptyState(message: localizations.noFavorites, compact: true)
                else
                  ...data.favorites.map((item) => ContentCard(item: item)),
                const SizedBox(height: 24),
                Text(localizations.recentTitle,
                    style: Theme.of(context).textTheme.titleLarge),
                if (data.recent.isEmpty)
                  _EmptyState(message: localizations.noRecent, compact: true)
                else
                  ...data.recent.map((item) => ContentCard(item: item)),
              ],
            ),
          );
        },
      ),
    );
  }
}

final class ContentCard extends StatelessWidget {
  const ContentCard({super.key, required this.item});

  final CatalogContent item;

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context);
    return Card(
      child: ListTile(
        key: Key('content-${item.id}'),
        leading: Icon(_kindIcon(item.kind)),
        title: Text(item.title),
        subtitle: Text(
          item.description ?? _kindLabel(localizations, item.kind),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: item.isFavorite
            ? Icon(Icons.favorite, color: Theme.of(context).colorScheme.primary)
            : const Icon(Icons.chevron_right),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => ContentDetailScreen(contentId: item.id),
          ),
        ),
      ),
    );
  }
}

final class ContentDetailScreen extends ConsumerStatefulWidget {
  const ContentDetailScreen({super.key, required this.contentId});

  final String contentId;

  @override
  ConsumerState<ContentDetailScreen> createState() =>
      _ContentDetailScreenState();
}

final class _ContentDetailScreenState
    extends ConsumerState<ContentDetailScreen> {
  late Future<CatalogContent> _future;
  bool _startingAssistant = false;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<CatalogContent> _load() {
    return ref.read(catalogRepositoryProvider).getContent(
          contentId: widget.contentId,
          locale: ref.read(contentLocaleProvider),
        );
  }

  Future<void> _toggleFavorite(CatalogContent item) async {
    await ref.read(catalogRepositoryProvider).setFavorite(
          contentId: item.id,
          favorite: !item.isFavorite,
        );
    ref.invalidate(libraryProvider);
    setState(() => _future = _load());
  }

  Future<void> _askAssistant(CatalogContent item) async {
    setState(() => _startingAssistant = true);
    try {
      final conversation =
          await ref.read(aiRepositoryProvider).createConversation(
                title: String.fromCharCodes(item.title.runes.take(160)),
                purpose: AIPurpose.explainConcept,
              );
      ref.invalidate(aiConversationsProvider);
      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => AIChatScreen(
            conversationId: conversation.conversation.id,
            initialTitle: conversation.conversation.title,
            initialRagScope: RAGScope.content(
              contentIds: [item.id],
              label: AppLocalizations.of(context).contentScopeLabel(1),
            ),
          ),
        ),
      );
    } on Object {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              AppLocalizations.of(context).assistantConversationStartFailed,
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _startingAssistant = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context);
    return FutureBuilder<CatalogContent>(
      future: _future,
      builder: (context, snapshot) {
        final item = snapshot.data;
        return Scaffold(
          appBar: AppBar(
            title: Text(item?.title ?? localizations.contentDetailsTitle),
            actions: [
              if (item != null)
                IconButton(
                  tooltip: localizations.workspaceAddNote,
                  onPressed: () =>
                      Navigator.of(context).push(MaterialPageRoute<void>(
                    builder: (_) => NoteEditorScreen(contentId: item.id),
                  )),
                  icon: const Icon(Icons.note_add_outlined),
                ),
              if (item != null && item.kind != 'lesson')
                IconButton(
                  key: const Key('favoriteButton'),
                  tooltip: item.isFavorite
                      ? localizations.removeFavorite
                      : localizations.addFavorite,
                  onPressed: () => _toggleFavorite(item),
                  icon: Icon(
                    item.isFavorite ? Icons.favorite : Icons.favorite_border,
                  ),
                ),
            ],
          ),
          body: snapshot.connectionState != ConnectionState.done
              ? _loading(localizations.loadingContent)
              : snapshot.hasError
                  ? _ErrorState(
                      message: localizations.contentLoadFailed,
                      onRetry: () => setState(() => _future = _load()),
                    )
                  : _ContentDetail(
                      item: item!,
                      onAskAssistant: () => _askAssistant(item),
                      startingAssistant: _startingAssistant,
                    ),
        );
      },
    );
  }
}

final class _ContentDetail extends StatelessWidget {
  const _ContentDetail({
    required this.item,
    required this.onAskAssistant,
    required this.startingAssistant,
  });

  final CatalogContent item;
  final VoidCallback onAskAssistant;
  final bool startingAssistant;

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context);
    return ListView(
      padding: const EdgeInsetsDirectional.all(20),
      children: [
        Chip(label: Text(_kindLabel(localizations, item.kind))),
        const SizedBox(height: 8),
        if (item.kind == 'lesson') ...[
          _LessonCompletionButton(contentId: item.id),
          const SizedBox(height: 12),
        ],
        FilledButton.icon(
          key: const Key('askAssistantAboutContent'),
          onPressed: startingAssistant ? null : onAskAssistant,
          icon: startingAssistant
              ? const SizedBox.square(
                  dimension: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.auto_awesome_outlined),
          label: Text(localizations.askAboutContent),
        ),
        const SizedBox(height: 16),
        if (item.description != null) ...[
          Text(item.description!,
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 20),
        ],
        if (item.body != null)
          SelectableText(item.body!,
              style: Theme.of(context).textTheme.bodyLarge),
        if (item.files.isNotEmpty) ...[
          const SizedBox(height: 24),
          Text(localizations.documentsTitle,
              style: Theme.of(context).textTheme.titleLarge),
          ...item.files.map(
            (file) => ListTile(
              key: Key('document-${file.associationId}'),
              contentPadding: EdgeInsetsDirectional.zero,
              leading: const Icon(Icons.picture_as_pdf),
              title: Text(file.filename),
              subtitle: Text(
                localizations.documentPages(file.pageCount, file.locale),
              ),
              trailing: Tooltip(
                message: file.textAvailable
                    ? localizations.textAvailable
                    : localizations.scannedDocument,
                child: Icon(
                  file.textAvailable
                      ? Icons.text_snippet
                      : Icons.image_outlined,
                ),
              ),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => PdfReaderScreen(
                    document: file,
                    title: item.title,
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

final class _LessonCompletionButton extends ConsumerStatefulWidget {
  const _LessonCompletionButton({required this.contentId});

  final String contentId;

  @override
  ConsumerState<_LessonCompletionButton> createState() =>
      _LessonCompletionButtonState();
}

final class _LessonCompletionButtonState
    extends ConsumerState<_LessonCompletionButton> {
  late Future<bool> _future;
  var _saving = false;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<bool> _load() async => (await ref
          .read(progressRepositoryProvider)
          .lessonCompletion(widget.contentId))
      .completed;

  Future<void> _toggle(bool completed) async {
    setState(() => _saving = true);
    try {
      final result = await ref
          .read(progressRepositoryProvider)
          .setLessonCompletion(widget.contentId, !completed);
      if (!mounted) return;
      setState(() => _future = Future.value(result.completed));
      ref.invalidate(progressDashboardProvider);
    } on Object {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content:
              Text(AppLocalizations.of(context).progressLessonUpdateFailed),
        ));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return FutureBuilder<bool>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return OutlinedButton.icon(
            onPressed: () => setState(() => _future = _load()),
            icon: const Icon(Icons.refresh_rounded),
            label: Text(l10n.retry),
          );
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final completed = snapshot.data!;
        return FilledButton.icon(
          key: const Key('lessonCompletionButton'),
          onPressed: _saving ? null : () => _toggle(completed),
          icon: Icon(
              completed ? Icons.check_circle : Icons.radio_button_unchecked),
          label: Text(completed
              ? l10n.progressLessonCompleted
              : l10n.progressMarkLessonComplete),
        );
      },
    );
  }
}

final class _AsyncSection<T> extends StatelessWidget {
  const _AsyncSection({
    required this.value,
    required this.emptyMessage,
    required this.errorMessage,
    required this.itemBuilder,
  });

  final AsyncValue<List<T>> value;
  final String emptyMessage;
  final String errorMessage;
  final Widget Function(T item) itemBuilder;

  @override
  Widget build(BuildContext context) {
    return value.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (_, __) => Text(errorMessage),
      data: (items) => items.isEmpty
          ? Text(emptyMessage)
          : Column(children: items.map(itemBuilder).toList(growable: false)),
    );
  }
}

final class _KindChip extends StatelessWidget {
  const _KindChip({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onSelected,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.only(end: 8),
      child: ChoiceChip(
        avatar: Icon(icon, size: 18),
        label: Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
        selected: selected,
        onSelected: (_) => onSelected(),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        side: BorderSide.none,
        showCheckmark: false,
      ),
    );
  }
}

final class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsetsDirectional.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 48),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: onRetry,
              child: Text(AppLocalizations.of(context).retry),
            ),
          ],
        ),
      ),
    );
  }
}

final class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.message, this.compact = false});

  final String message;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: EdgeInsetsDirectional.all(compact ? 12 : 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (!compact) ...[
              const Icon(Icons.inbox_outlined, size: 48),
              const SizedBox(height: 12),
            ],
            Text(message, textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}

Widget _loading(String label) {
  return Center(
    child: Semantics(
      label: label,
      child: const CircularProgressIndicator(),
    ),
  );
}

IconData _kindIcon(String kind) {
  return switch (kind) {
    'book' => Icons.menu_book,
    'summary' => Icons.summarize,
    _ => Icons.play_lesson,
  };
}

String _kindLabel(AppLocalizations localizations, String kind) {
  return switch (kind) {
    'book' => localizations.bookType,
    'summary' => localizations.summaryType,
    _ => localizations.lessonType,
  };
}
