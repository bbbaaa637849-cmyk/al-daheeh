import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:student_mobile/features/catalog/domain/catalog_entities.dart';
import 'package:student_mobile/features/catalog/presentation/catalog_controller.dart';
import 'package:student_mobile/features/questions/domain/question_entities.dart';
import 'package:student_mobile/features/questions/presentation/practice_question_screen.dart';
import 'package:student_mobile/features/questions/presentation/question_bank_controller.dart';
import 'package:student_mobile/features/quizzes/presentation/quiz_list_screen.dart';
import 'package:student_mobile/features/workspace/presentation/workspace_providers.dart';
import 'package:student_mobile/l10n/generated/app_localizations.dart';
import 'package:study_design_system/design_system.dart';

final class QuestionBankScreen extends ConsumerWidget {
  const QuestionBankScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final localizations = AppLocalizations.of(context);
    final state = ref.watch(questionBankControllerProvider);
    final subjects = ref.watch(subjectsProvider);
    final controller = ref.read(questionBankControllerProvider.notifier);
    final colorScheme = Theme.of(context).colorScheme;
    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: controller.load,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverPadding(
                padding: const EdgeInsetsDirectional.fromSTEB(16, 16, 16, 0),
                sliver: SliverToBoxAdapter(
                  child: _QuestionHero(
                    localizations: localizations,
                    onBrowseQuizzes: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const QuizListScreen(),
                      ),
                    ),
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsetsDirectional.fromSTEB(16, 20, 16, 8),
                sliver: SliverToBoxAdapter(
                  child: Card(
                    elevation: 0,
                    color: colorScheme.surfaceContainerLow,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(24),
                      side: BorderSide(color: colorScheme.outlineVariant),
                    ),
                    child: Padding(
                      padding: const EdgeInsetsDirectional.all(16),
                      child: _QuestionFilters(
                        state: state,
                        subjects: subjects,
                        controller: controller,
                      ),
                    ),
                  ),
                ),
              ),
              if (state.loading && state.questions.isEmpty)
                const SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (state.error && state.questions.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: _QuestionMessage(
                    icon: Icons.cloud_off_rounded,
                    message: localizations.questionBankLoadFailed,
                    actionLabel: localizations.retry,
                    onAction: controller.load,
                  ),
                )
              else if (state.questions.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: _QuestionMessage(
                    icon: Icons.quiz_outlined,
                    message: localizations.noQuestionsMatch,
                  ),
                )
              else ...[
                SliverPadding(
                  padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 8),
                  sliver: SliverList.separated(
                    itemCount: state.questions.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final question = state.questions[index];
                      return _QuestionCard(
                        question: question,
                        onSave: () async {
                          try {
                            await ref
                                .read(workspaceRepositoryProvider)
                                .saveQuestion(question.id);
                            if (context.mounted) {
                              ScaffoldMessenger.of(context)
                                  .showSnackBar(SnackBar(
                                content:
                                    Text(localizations.workspaceSavedQuestion),
                              ));
                            }
                          } catch (_) {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context)
                                  .showSnackBar(SnackBar(
                                content:
                                    Text(localizations.workspaceActionFailed),
                              ));
                            }
                          }
                        },
                        onPractice: () => _openPractice(
                          context,
                          question,
                        ),
                      );
                    },
                  ),
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding:
                        const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 24),
                    child: state.nextCursor == null
                        ? Center(
                            child: Text(
                              localizations.allQuestionsLoaded,
                              style: TextStyle(
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                          )
                        : FilledButton.tonalIcon(
                            onPressed:
                                state.loadingMore ? null : controller.loadMore,
                            icon: state.loadingMore
                                ? const SizedBox.square(
                                    dimension: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(Icons.expand_more_rounded),
                            label: Text(localizations.loadMoreQuestions),
                          ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openPractice(
    BuildContext context,
    PracticeQuestion question,
  ) {
    return Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => PracticeQuestionScreen(initialQuestionId: question.id),
    ));
  }
}

final class _QuestionHero extends StatelessWidget {
  const _QuestionHero({
    required this.localizations,
    required this.onBrowseQuizzes,
  });

  final AppLocalizations localizations;
  final VoidCallback onBrowseQuizzes;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsetsDirectional.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
          colors: [colors.tertiary, colors.primary],
        ),
        borderRadius: BorderRadius.circular(30),
        boxShadow: [
          BoxShadow(
            color: colors.primary.withValues(alpha: 0.22),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              color: colors.onPrimary.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(19),
            ),
            child: Icon(Icons.quiz_rounded, color: colors.onPrimary, size: 32),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  localizations.questionBankTitle,
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        color: colors.onPrimary,
                        fontWeight: FontWeight.w900,
                      ),
                ),
                const SizedBox(height: 6),
                Text(
                  localizations.questionBankSubtitle,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: colors.onPrimary.withValues(alpha: 0.86),
                        height: 1.4,
                      ),
                ),
                const SizedBox(height: 12),
                FilledButton.tonalIcon(
                  key: const Key('browseQuizzes'),
                  onPressed: onBrowseQuizzes,
                  icon: const Icon(Icons.fact_check_outlined),
                  label: Text(localizations.browseQuizzes),
                  style: FilledButton.styleFrom(
                    backgroundColor: colors.onPrimary,
                    foregroundColor: colors.primary,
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

final class _QuestionFilters extends ConsumerWidget {
  const _QuestionFilters({
    required this.state,
    required this.subjects,
    required this.controller,
  });

  final QuestionBankState state;
  final AsyncValue<List<CatalogNamedItem>> subjects;
  final QuestionBankController controller;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final localizations = AppLocalizations.of(context);
    final chapters = state.subjectId == null
        ? const AsyncValue<List<CatalogNamedItem>>.data([])
        : ref.watch(chaptersProvider(state.subjectId!));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          localizations.filterQuestions,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          initialValue: state.subjectId,
          isExpanded: true,
          decoration: InputDecoration(
            labelText: localizations.filterBySubject,
            prefixIcon: const Icon(Icons.school_outlined),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
          items: subjects.valueOrNull
              ?.map(
                (subject) => DropdownMenuItem(
                  value: subject.id,
                  child: Text(subject.name, overflow: TextOverflow.ellipsis),
                ),
              )
              .toList(),
          onChanged: state.loading ? null : controller.selectSubject,
        ),
        if (state.subjectId != null) ...[
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: state.chapterId,
            isExpanded: true,
            decoration: InputDecoration(
              labelText: localizations.filterByChapter,
              prefixIcon: const Icon(Icons.menu_book_outlined),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            items: chapters.valueOrNull
                ?.map(
                  (chapter) => DropdownMenuItem(
                    value: chapter.id,
                    child: Text(chapter.name, overflow: TextOverflow.ellipsis),
                  ),
                )
                .toList(),
            onChanged: state.loading ? null : controller.selectChapter,
          ),
        ],
        const SizedBox(height: 14),
        Text(
          localizations.filterByDifficulty,
          style: Theme.of(context).textTheme.labelLarge,
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ChoiceChip(
              label: Text(localizations.allDifficulties),
              selected: state.difficulty == null,
              onSelected: state.loading
                  ? null
                  : (_) => controller.selectDifficulty(null),
            ),
            for (final difficulty in QuestionDifficulty.values)
              ChoiceChip(
                label: Text(_difficultyLabel(localizations, difficulty)),
                selected: state.difficulty == difficulty,
                onSelected: state.loading
                    ? null
                    : (_) => controller.selectDifficulty(difficulty),
              ),
          ],
        ),
        if (state.subjectId != null ||
            state.chapterId != null ||
            state.difficulty != null) ...[
          const SizedBox(height: 8),
          TextButton.icon(
            onPressed: state.loading
                ? null
                : () async {
                    await controller.selectSubject(null);
                    if (state.difficulty != null) {
                      await controller.selectDifficulty(null);
                    }
                  },
            icon: const Icon(Icons.filter_alt_off_outlined),
            label: Text(localizations.clearFilters),
          ),
        ],
      ],
    );
  }
}

final class _QuestionCard extends StatelessWidget {
  const _QuestionCard({
    required this.question,
    required this.onPractice,
    required this.onSave,
  });

  final PracticeQuestion question;
  final VoidCallback onPractice;
  final VoidCallback onSave;

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final accent = switch (question.difficulty) {
      QuestionDifficulty.easy => colors.tertiary,
      QuestionDifficulty.medium => colors.primary,
      QuestionDifficulty.hard => colors.error,
    };
    return Card(
      key: Key('question-${question.id}'),
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: BorderSide(color: colors.outlineVariant),
      ),
      child: InkWell(
        onTap: onPractice,
        child: Padding(
          padding: const EdgeInsetsDirectional.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(_typeIcon(question.type), color: accent),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        _Tag(
                          label: _difficultyLabel(
                            localizations,
                            question.difficulty,
                          ),
                          color: accent,
                        ),
                        _Tag(
                          label: _typeLabel(localizations, question.type),
                          color: colors.secondary,
                        ),
                      ],
                    ),
                  ),
                  Text(
                    localizations.marksLabel(question.marks),
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          color: colors.primary,
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                  IconButton(
                    tooltip: localizations.workspaceSaveQuestion,
                    onPressed: onSave,
                    icon: const Icon(Icons.bookmark_add_outlined),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                question.text,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      height: 1.35,
                    ),
              ),
              const SizedBox(height: 16),
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: FilledButton.tonalIcon(
                  onPressed: onPractice,
                  icon: const Icon(Icons.play_arrow_rounded),
                  label: Text(localizations.practiceQuestion),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

final class _Tag extends StatelessWidget {
  const _Tag({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding:
          const EdgeInsetsDirectional.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.11),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: color,
              fontWeight: FontWeight.w700,
            ),
      ),
    );
  }
}

final class _QuestionMessage extends StatelessWidget {
  const _QuestionMessage({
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

IconData _typeIcon(QuestionType type) {
  return switch (type) {
    QuestionType.multipleChoice => Icons.format_list_bulleted_rounded,
    QuestionType.trueFalse => Icons.rule_rounded,
    QuestionType.numerical => Icons.numbers_rounded,
    QuestionType.shortAnswer => Icons.short_text_rounded,
  };
}
