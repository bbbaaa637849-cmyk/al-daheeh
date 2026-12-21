import 'package:api_client/api_client.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:student_mobile/features/auth/presentation/auth_controller.dart';
import 'package:student_mobile/features/catalog/presentation/catalog_controller.dart';
import 'package:student_mobile/features/quizzes/domain/quiz_entities.dart';
import 'package:student_mobile/features/quizzes/presentation/quiz_attempt_screen.dart';
import 'package:student_mobile/features/quizzes/presentation/quiz_controller.dart';
import 'package:student_mobile/features/quizzes/presentation/quiz_result_screen.dart';
import 'package:student_mobile/features/sessions/presentation/manage_sessions_screen.dart';
import 'package:student_mobile/l10n/generated/app_localizations.dart';
import 'package:study_design_system/design_system.dart';

final class PreExamInstructionsScreen extends ConsumerStatefulWidget {
  const PreExamInstructionsScreen({required this.quiz, super.key});
  final QuizSummary quiz;

  @override
  ConsumerState<PreExamInstructionsScreen> createState() =>
      _PreExamInstructionsScreenState();
}

final class _PreExamInstructionsScreenState
    extends ConsumerState<PreExamInstructionsScreen> {
  bool _agreed = false;
  bool _starting = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final quiz = widget.quiz;
    return Scaffold(
      backgroundColor: dark ? StudyColors.darkNavy : StudyColors.lightCanvas,
      appBar: AppBar(
        centerTitle: true,
        title: Text(l10n.quizInstructionsTitle,
            style: const TextStyle(fontWeight: FontWeight.w800)),
      ),
      body: SafeArea(
        top: false,
        child: Column(children: [
          Expanded(
              child: SingleChildScrollView(
            padding: const EdgeInsetsDirectional.fromSTEB(24, 24, 24, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: const EdgeInsetsDirectional.all(22),
                  decoration: BoxDecoration(
                    gradient: dark
                        ? null
                        : const LinearGradient(colors: [
                            StudyColors.instructionsLightHeroStart,
                            StudyColors.cyan,
                          ]),
                    color: dark ? StudyColors.darkSurface : null,
                    border: dark
                        ? Border.all(color: StudyColors.cyan, width: 1.5)
                        : null,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: dark
                        ? [
                            BoxShadow(
                              color: StudyColors.cyan.withValues(alpha: .24),
                              blurRadius: 16,
                            )
                          ]
                        : [
                            BoxShadow(
                              color:
                                  StudyColors.royalBlue.withValues(alpha: .14),
                              blurRadius: 16,
                              offset: const Offset(0, 7),
                            )
                          ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(quiz.title,
                          style: theme.textTheme.titleLarge?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                          )),
                      const SizedBox(height: 20),
                      Wrap(spacing: 8, runSpacing: 8, children: [
                        _SummaryChip(
                            icon: Icons.quiz_outlined,
                            text: l10n
                                .quizQuestionsLabel(quiz.numberOfQuestions)),
                        _SummaryChip(
                            icon: Icons.schedule_rounded,
                            text: l10n.quizMinutesLabel(quiz.timeLimitMinutes)),
                        _SummaryChip(
                            icon: Icons.workspace_premium_outlined,
                            text: l10n.quizPassingScoreLabel(
                                quiz.passingScorePercentage)),
                      ]),
                    ],
                  ),
                ),
                const SizedBox(height: 32),
                Container(
                  padding: const EdgeInsetsDirectional.all(20),
                  decoration: BoxDecoration(
                    color: dark ? StudyColors.darkSurface : Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                        color: scheme.outlineVariant.withValues(alpha: .5)),
                    boxShadow: dark
                        ? null
                        : [
                            BoxShadow(
                              color:
                                  StudyColors.royalBlue.withValues(alpha: .09),
                              blurRadius: 18,
                              offset: const Offset(0, 8),
                            )
                          ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(l10n.quizImportantInstructions,
                          style: theme.textTheme.titleLarge
                              ?.copyWith(fontWeight: FontWeight.w800)),
                      const SizedBox(height: 14),
                      _InstructionRow(
                          icon: Icons.timer_outlined,
                          text: l10n.quizInstructionTimer),
                      _InstructionRow(
                          icon: Icons.wifi_rounded,
                          text: l10n.quizInstructionOnline),
                      _InstructionRow(
                          icon: Icons.shield_outlined,
                          text: l10n.quizInstructionDevice),
                      _InstructionRow(
                          icon: Icons.bookmark_outline_rounded,
                          text: l10n.quizInstructionReview),
                    ],
                  ),
                ),
              ],
            ),
          )),
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(24, 8, 24, 18),
            child: Column(children: [
              InkWell(
                onTap: () => setState(() => _agreed = !_agreed),
                child: Row(children: [
                  Checkbox(
                    key: const Key('quizInstructionsCheckbox'),
                    value: _agreed,
                    activeColor: StudyColors.cyan,
                    onChanged: (value) =>
                        setState(() => _agreed = value ?? false),
                  ),
                  Expanded(
                      child: Text(l10n.quizInstructionsAgree,
                          style: theme.textTheme.bodyMedium
                              ?.copyWith(fontWeight: FontWeight.w700))),
                ]),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                height: 54,
                child: FilledButton(
                  key: const Key('confirmStartQuiz'),
                  onPressed: !_agreed || _starting ? null : _start,
                  style: FilledButton.styleFrom(
                    backgroundColor: dark
                        ? StudyColors.cyan
                        : StudyColors.instructionsLightAction,
                    foregroundColor: dark ? StudyColors.darkNavy : Colors.white,
                  ),
                  child: _starting
                      ? const SizedBox.square(
                          dimension: 20,
                          child: CircularProgressIndicator(strokeWidth: 2))
                      : Text(l10n.quizStartNow),
                ),
              ),
            ]),
          ),
        ]),
      ),
    );
  }

  Future<void> _start() async {
    setState(() => _starting = true);
    try {
      // The authenticated start request verifies real server connectivity and
      // atomically acquires the existing server-side single-session lock.
      final attempt = await ref.read(quizRepositoryProvider).startAttempt(
            quizId: widget.quiz.id,
            locale: ref.read(contentLocaleProvider),
          );
      if (!mounted) return;
      await Navigator.of(context).push(MaterialPageRoute<void>(
        builder: (_) => switch (attempt) {
          ActiveQuizAttempt active => QuizAttemptScreen(attempt: active),
          SubmittedQuizAttempt submitted =>
            QuizResultScreen(attempt: submitted),
        },
      ));
      if (mounted) Navigator.of(context).pop();
    } on ApiException catch (error) {
      if (!mounted) return;
      final l10n = AppLocalizations.of(context);
      if (error.statusCode == 409 &&
          error.problem?.code == 'quiz_active_on_another_session') {
        setState(() => _starting = false);
        await _showSessionConflict();
      } else if (error.problem?.code == 'quiz_not_started') {
        _showError(l10n.quizNotStartedYet);
      } else {
        _showError(error.statusCode == null
            ? l10n.quizOfflineAlert
            : l10n.quizStartFailed);
      }
    } on Object {
      if (mounted) _showError(AppLocalizations.of(context).quizStartFailed);
    } finally {
      if (mounted) setState(() => _starting = false);
    }
  }

  Future<void> _showSessionConflict() async {
    final l10n = AppLocalizations.of(context);
    final openSessions = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.devices_other_rounded, color: StudyColors.cyan),
        title: Text(l10n.quizInstructionsTitle),
        content: Text(l10n.quizActiveOnAnotherSession),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(l10n.cancelAction)),
          FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(l10n.quizOpenSessions)),
        ],
      ),
    );
    if (!mounted || openSessions != true) return;
    final userId = ref.read(authControllerProvider).value?.id;
    if (userId == null) return;
    await Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => ManageSessionsScreen(userId: userId),
    ));
  }

  void _showError(String message) => ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(message)));
}

final class _SummaryChip extends StatelessWidget {
  const _SummaryChip({required this.icon, required this.text});
  final IconData icon;
  final String text;
  @override
  Widget build(BuildContext context) => Container(
        padding:
            const EdgeInsetsDirectional.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: .17),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white.withValues(alpha: .25)),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 17, color: Colors.white),
          const SizedBox(width: 5),
          Text(text,
              style: const TextStyle(
                  color: Colors.white, fontWeight: FontWeight.w700)),
        ]),
      );
}

final class _InstructionRow extends StatelessWidget {
  const _InstructionRow({required this.icon, required this.text});
  final IconData icon;
  final String text;
  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsetsDirectional.symmetric(vertical: 9),
      child: Row(children: [
        Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: dark ? StudyColors.darkNavy : StudyColors.softCyan,
              borderRadius: BorderRadius.circular(12),
              border: dark ? Border.all(color: StudyColors.cyan) : null,
            ),
            child: Icon(icon,
                color: dark ? StudyColors.cyan : StudyColors.skyBlue)),
        const SizedBox(width: 12),
        Expanded(
            child: Text(text,
                style: Theme.of(context)
                    .textTheme
                    .bodyMedium
                    ?.copyWith(fontWeight: FontWeight.w600, height: 1.5))),
      ]),
    );
  }
}
