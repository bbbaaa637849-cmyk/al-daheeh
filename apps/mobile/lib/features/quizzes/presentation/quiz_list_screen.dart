import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:student_mobile/features/auth/presentation/auth_controller.dart';
import 'package:student_mobile/features/auth/presentation/profile_screen.dart';
import 'package:student_mobile/features/catalog/presentation/catalog_controller.dart';
import 'package:student_mobile/features/catalog/presentation/widgets/daheeh_bottom_navigation_bar.dart';
import 'package:student_mobile/features/notifications/presentation/notification_center_screen.dart';
import 'package:student_mobile/features/quizzes/domain/quiz_entities.dart';
import 'package:student_mobile/features/quizzes/presentation/pre_exam_instructions_screen.dart';
import 'package:student_mobile/features/quizzes/presentation/quiz_controller.dart';
import 'package:student_mobile/features/quizzes/presentation/quiz_result_screen.dart';
import 'package:student_mobile/l10n/generated/app_localizations.dart';
import 'package:study_design_system/design_system.dart';

final class QuizListScreen extends ConsumerStatefulWidget {
  const QuizListScreen({super.key});

  @override
  ConsumerState<QuizListScreen> createState() => _QuizListScreenState();
}

final class _QuizListScreenState extends ConsumerState<QuizListScreen> {
  bool _searchOpen = false;
  final _searchController = TextEditingController();
  String? _reviewingQuizId;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(quizListControllerProvider);
    final controller = ref.read(quizListControllerProvider.notifier);
    final subjects = ref.watch(subjectsProvider);
    final scheme = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final user = ref.watch(authControllerProvider).value;
    return Scaffold(
      backgroundColor: dark ? StudyColors.darkNavy : StudyColors.lightCanvas,
      appBar: AppBar(
        title: Text(l10n.quizzesTitle,
            style: const TextStyle(fontWeight: FontWeight.w800)),
        actions: [
          IconButton(
            tooltip: l10n.quizSearchHint,
            onPressed: () => setState(() => _searchOpen = !_searchOpen),
            icon:
                Icon(_searchOpen ? Icons.close_rounded : Icons.search_rounded),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            if (_searchOpen)
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(18, 8, 18, 8),
                child: TextField(
                  key: const Key('quizSearch'),
                  controller: _searchController,
                  autofocus: true,
                  onChanged: controller.setQuery,
                  decoration: InputDecoration(
                    hintText: l10n.quizSearchHint,
                    prefixIcon: const Icon(Icons.search_rounded),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14)),
                  ),
                ),
              ),
            SizedBox(
              height: 62,
              child: ListView(
                padding: const EdgeInsetsDirectional.symmetric(horizontal: 18),
                scrollDirection: Axis.horizontal,
                children: [
                  _SubjectChip(
                    label: l10n.quizAllSubjects,
                    selected: state.subjectId == null,
                    onTap: () => controller.setSubject(null),
                  ),
                  ...subjects.when(
                    data: (items) => items
                        .map((item) => _SubjectChip(
                              label: item.name,
                              selected: state.subjectId == item.id,
                              onTap: () => controller.setSubject(item.id),
                            ))
                        .toList(),
                    loading: () => <Widget>[],
                    error: (_, __) => <Widget>[],
                  ),
                ],
              ),
            ),
            Row(
              children: [
                for (final (status, label) in [
                  ('available', l10n.quizAvailableTab),
                  ('completed', l10n.quizCompletedTab),
                  ('upcoming', l10n.quizUpcomingTab),
                ])
                  Expanded(
                      child: InkWell(
                    key: Key('quiz-tab-$status'),
                    onTap: () => controller.setStatus(status),
                    child: Column(children: [
                      Padding(
                        padding:
                            const EdgeInsetsDirectional.symmetric(vertical: 12),
                        child: Text(label,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: state.status == status
                                  ? scheme.onSurface
                                  : scheme.onSurfaceVariant,
                              fontWeight: state.status == status
                                  ? FontWeight.w800
                                  : FontWeight.w500,
                            )),
                      ),
                      Container(
                          height: 3,
                          color: state.status == status
                              ? StudyColors.cyan
                              : Colors.transparent),
                    ]),
                  )),
              ],
            ),
            const Divider(height: 1),
            Expanded(
                child: RefreshIndicator(
              onRefresh: controller.load,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsetsDirectional.fromSTEB(18, 18, 18, 32),
                children: [
                  if (state.loading && state.quizzes.isEmpty)
                    for (var i = 0; i < 3; i++) const _QuizSkeleton()
                  else if (state.error && state.quizzes.isEmpty)
                    _QuizMessage(
                        icon: Icons.cloud_off_rounded,
                        message: l10n.quizListLoadFailed,
                        actionLabel: l10n.retry,
                        onAction: controller.load)
                  else if (state.quizzes.isEmpty)
                    _QuizMessage(
                        icon: Icons.event_note_rounded,
                        message: switch (state.status) {
                          'completed' => l10n.quizNoCompleted,
                          'upcoming' => l10n.quizNoUpcoming,
                          _ => l10n.noQuizzesAvailable,
                        })
                  else ...[
                    for (final quiz in state.quizzes)
                      Padding(
                        padding: const EdgeInsetsDirectional.only(bottom: 16),
                        child: _QuizCard(
                          quiz: quiz,
                          completed: state.status == 'completed',
                          upcoming: state.status == 'upcoming',
                          busy: _reviewingQuizId == quiz.id,
                          onPressed: () => state.status == 'completed'
                              ? _reviewResult(quiz)
                              : _openInstructions(quiz),
                        ),
                      ),
                    if (state.nextCursor != null)
                      Center(
                          child: FilledButton.tonal(
                        onPressed:
                            state.loadingMore ? null : controller.loadMore,
                        child: Text(l10n.loadMoreQuizzes),
                      )),
                  ],
                ],
              ),
            )),
          ],
        ),
      ),
      bottomNavigationBar: DaheehBottomNavigationBar(
        selectedIndex: 2,
        destinations: [
          DaheehNavigationDestination(
              label: l10n.homeNavigation,
              icon: Icons.home_outlined,
              selectedIcon: Icons.home_rounded),
          DaheehNavigationDestination(
              label: l10n.notificationsTitle,
              icon: Icons.notifications_none_rounded,
              selectedIcon: Icons.notifications_rounded),
          DaheehNavigationDestination(
              label: l10n.quizzesTitle,
              icon: Icons.quiz_outlined,
              selectedIcon: Icons.quiz_rounded),
          DaheehNavigationDestination(
              label: l10n.profileTitle,
              icon: Icons.person_outline_rounded,
              selectedIcon: Icons.person_rounded),
        ],
        onDestinationSelected: (index) {
          if (index == 0) {
            Navigator.of(context).popUntil((route) => route.isFirst);
          } else if (index == 1 && user != null) {
            Navigator.of(context).push(MaterialPageRoute<void>(
              builder: (_) => NotificationCenterScreen(userId: user.id),
            ));
          } else if (index == 3 && user != null) {
            Navigator.of(context).push(MaterialPageRoute<void>(
              builder: (_) => ProfileScreen(user: user),
            ));
          }
        },
      ),
    );
  }

  Future<void> _openInstructions(QuizSummary quiz) async {
    await Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => PreExamInstructionsScreen(quiz: quiz),
    ));
    if (mounted) ref.read(quizListControllerProvider.notifier).load();
  }

  Future<void> _reviewResult(QuizSummary quiz) async {
    final id = quiz.latestSubmittedAttemptId;
    if (id == null) return;
    setState(() => _reviewingQuizId = quiz.id);
    try {
      final attempt = await ref.read(quizRepositoryProvider).getAttempt(
            attemptId: id,
            locale: ref.read(contentLocaleProvider),
          );
      if (!mounted) return;
      if (attempt is SubmittedQuizAttempt) {
        await Navigator.of(context).push(MaterialPageRoute<void>(
          builder: (_) => QuizResultScreen(attempt: attempt),
        ));
      }
    } on Object {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(AppLocalizations.of(context).quizReviewLoadFailed),
        ));
      }
    } finally {
      if (mounted) setState(() => _reviewingQuizId = null);
    }
  }
}

final class _SubjectChip extends StatelessWidget {
  const _SubjectChip(
      {required this.label, required this.selected, required this.onTap});
  final String label;
  final bool selected;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsetsDirectional.only(end: 9, top: 8, bottom: 8),
      child: ChoiceChip(
        selected: selected,
        label: Text(label),
        onSelected: (_) => onTap(),
        showCheckmark: false,
        side: BorderSide.none,
        selectedColor: dark ? StudyColors.cyan : StudyColors.royalBlue,
        labelStyle: TextStyle(color: selected ? Colors.white : null),
      ),
    );
  }
}

final class _QuizCard extends StatelessWidget {
  const _QuizCard(
      {required this.quiz,
      required this.completed,
      required this.upcoming,
      required this.busy,
      required this.onPressed});
  final QuizSummary quiz;
  final bool completed;
  final bool upcoming;
  final bool busy;
  final VoidCallback onPressed;
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final start = quiz.startsAt?.toLocal();
    final local = MaterialLocalizations.of(context);
    final startLabel = start == null
        ? null
        : '${local.formatMediumDate(start)} ${local.formatTimeOfDay(TimeOfDay.fromDateTime(start))}';
    return Container(
      key: Key('quiz-${quiz.id}'),
      padding: const EdgeInsetsDirectional.all(18),
      decoration: BoxDecoration(
        color: dark ? StudyColors.darkSurface : Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: scheme.outlineVariant.withValues(alpha: .5)),
        boxShadow: dark
            ? null
            : [
                BoxShadow(
                  color: StudyColors.royalBlue.withValues(alpha: .12),
                  blurRadius: 16,
                  offset: const Offset(0, 7),
                )
              ],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Flexible(
              child: Container(
            padding: const EdgeInsetsDirectional.symmetric(
                horizontal: 12, vertical: 3),
            decoration: BoxDecoration(
              color: upcoming
                  ? StudyColors.softAmber
                  : completed
                      ? StudyColors.success
                      : StudyColors.cyan,
              borderRadius: BorderRadius.circular(100),
            ),
            child: Text(
                upcoming && startLabel != null
                    ? l10n.quizUpcomingBadge(startLabel)
                    : completed
                        ? quiz.latestSubmittedPercentage != null
                            ? l10n.quizCompletedBadge(
                                quiz.latestSubmittedPercentage!.round())
                            : l10n.quizCompletedTab
                        : l10n.quizAvailableBadge,
                style: TextStyle(
                    color: upcoming ? StudyColors.darkNavy : Colors.white,
                    fontWeight: FontWeight.w700)),
          )),
          if (upcoming) ...[
            const Spacer(),
            Icon(Icons.lock_outline_rounded, color: scheme.onSurfaceVariant),
          ],
        ]),
        const SizedBox(height: 9),
        Text(quiz.title,
            style: theme.textTheme.titleLarge
                ?.copyWith(fontWeight: FontWeight.w800)),
        const SizedBox(height: 5),
        Text(
            '${l10n.quizQuestionsLabel(quiz.numberOfQuestions)} • '
            '${l10n.quizMinutesLabel(quiz.timeLimitMinutes)} • ${l10n.quizOnlineLabel}',
            style: theme.textTheme.bodyMedium
                ?.copyWith(color: scheme.onSurfaceVariant)),
        if (!upcoming) ...[
          const SizedBox(height: 16),
          SizedBox(
              width: double.infinity,
              child: completed
                  ? OutlinedButton(
                      key: Key('review-quiz-${quiz.id}'),
                      onPressed: busy ? null : onPressed,
                      child: Text(l10n.quizReviewResult))
                  : FilledButton(
                      key: Key('start-quiz-${quiz.id}'),
                      onPressed: onPressed,
                      style: FilledButton.styleFrom(
                        backgroundColor: dark
                            ? StudyColors.cyan
                            : StudyColors.quizLightAction,
                        foregroundColor:
                            dark ? StudyColors.darkNavy : Colors.white,
                      ),
                      child: Text(l10n.quizShowInstructions))),
        ],
      ]),
    );
  }
}

final class _QuizSkeleton extends StatelessWidget {
  const _QuizSkeleton();
  @override
  Widget build(BuildContext context) => Container(
        key: const Key('quizSkeleton'),
        height: 185,
        margin: const EdgeInsetsDirectional.only(bottom: 16),
        decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(22)),
      );
}

final class _QuizMessage extends StatelessWidget {
  const _QuizMessage(
      {required this.icon,
      required this.message,
      this.actionLabel,
      this.onAction});
  final IconData icon;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsetsDirectional.symmetric(
            vertical: 100, horizontal: 24),
        child: Column(children: [
          Icon(icon, size: 52, color: StudyColors.cyan),
          const SizedBox(height: 12),
          Text(message, textAlign: TextAlign.center),
          if (onAction != null) ...[
            const SizedBox(height: 12),
            FilledButton.tonal(onPressed: onAction, child: Text(actionLabel!)),
          ],
        ]),
      );
}
