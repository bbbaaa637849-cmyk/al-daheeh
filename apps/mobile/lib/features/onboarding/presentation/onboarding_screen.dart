import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:student_mobile/features/onboarding/presentation/onboarding_controller.dart';
import 'package:student_mobile/l10n/generated/app_localizations.dart';
import 'package:study_design_system/design_system.dart';

final class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

final class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _pages = PageController();
  var _page = 0;
  var _busy = false;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _moveTo(int page) {
    _pages.animateToPage(
      page,
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeInOutCubic,
    );
  }

  Future<void> _finish({required bool createAccount}) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await ref
          .read(onboardingControllerProvider.notifier)
          .complete(createAccount: createAccount);
    } on Object {
      if (mounted) _showSaveError();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _switchLanguage() async {
    if (_busy) return;
    final current = Localizations.localeOf(context).languageCode;
    try {
      await ref
          .read(onboardingControllerProvider.notifier)
          .selectLocale(current == 'ar' ? 'en' : 'ar');
    } on Object {
      if (mounted) _showSaveError();
    }
  }

  void _showSaveError() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(AppLocalizations.of(context).onboardingPreferenceFailed),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    return Scaffold(
      backgroundColor: dark ? StudyColors.darkNavy : const Color(0xFFEEF8FF),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 620),
            child: Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(
                StudySpace.lg,
                StudySpace.sm,
                StudySpace.lg,
                StudySpace.md,
              ),
              child: Column(
                children: [
                  SizedBox(
                    height: 56,
                    child: Row(
                      children: [
                        OutlinedButton.icon(
                          key: const Key('onboardingLanguageButton'),
                          onPressed: _busy ? null : _switchLanguage,
                          icon: const Icon(Icons.language_outlined, size: 19),
                          label: Text(l10n.onboardingSwitchLanguage),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: theme.colorScheme.onSurfaceVariant,
                            side: BorderSide(
                              color: theme.colorScheme.outlineVariant,
                            ),
                          ),
                        ),
                        const Spacer(),
                        if (_page < 2)
                          TextButton(
                            key: const Key('onboardingSkipButton'),
                            onPressed: _busy
                                ? null
                                : () => _finish(createAccount: false),
                            child: Text(l10n.onboardingSkip),
                          ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: PageView(
                      key: const Key('onboardingPages'),
                      controller: _pages,
                      onPageChanged: (page) => setState(() => _page = page),
                      children: [
                        _OnboardingSlide(
                          image: 'assets/onboarding/library-v1.png',
                          title: l10n.onboardingLibraryTitle,
                          description: l10n.onboardingLibraryDescription,
                        ),
                        _OnboardingSlide(
                          image: 'assets/branding/da7hee7-owl-v1.png',
                          title: l10n.onboardingAssistantTitle,
                          description: l10n.onboardingAssistantDescription,
                          isOwl: true,
                        ),
                        _OnboardingSlide(
                          image: 'assets/onboarding/planner-v1.png',
                          title: l10n.onboardingPlannerTitle,
                          description: l10n.onboardingPlannerDescription,
                        ),
                      ],
                    ),
                  ),
                  _PaginationIndicator(activePage: _page),
                  const SizedBox(height: StudySpace.xl),
                  _GradientActionButton(
                    key: const Key('onboardingPrimaryButton'),
                    label:
                        _page == 2 ? l10n.onboardingStart : l10n.onboardingNext,
                    busy: _busy,
                    finalPage: _page == 2,
                    onPressed: _busy
                        ? null
                        : _page == 2
                            ? () => _finish(createAccount: true)
                            : () => _moveTo(_page + 1),
                  ),
                  if (_page == 1)
                    TextButton(
                      key: const Key('onboardingPreviousButton'),
                      onPressed: _busy ? null : () => _moveTo(0),
                      child: Text(l10n.onboardingPrevious),
                    )
                  else if (_page == 2)
                    TextButton(
                      key: const Key('onboardingSignInButton'),
                      onPressed:
                          _busy ? null : () => _finish(createAccount: false),
                      child: Text(l10n.onboardingAlreadyHaveAccount),
                    )
                  else
                    const SizedBox(height: 48),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

final class _OnboardingSlide extends StatelessWidget {
  const _OnboardingSlide({
    required this.image,
    required this.title,
    required this.description,
    this.isOwl = false,
  });

  final String image;
  final String title;
  final String description;
  final bool isOwl;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    return LayoutBuilder(
      builder: (context, constraints) {
        final illustrationHeight =
            (constraints.maxHeight * 0.57).clamp(180.0, 360.0);
        return SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: StudySpace.xs,
            ),
            child: Column(
              children: [
                SizedBox(
                  height: illustrationHeight,
                  width: double.infinity,
                  child: Center(
                    child: isOwl
                        ? _OwlIllustration(image: image, title: title)
                        : Image.asset(
                            image,
                            fit: BoxFit.contain,
                            semanticLabel: title,
                          ),
                  ),
                ),
                const SizedBox(height: StudySpace.md),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.headlineMedium?.copyWith(
                    color: dark ? Colors.white : StudyColors.royalBlue,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: StudySpace.md),
                Text(
                  description,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    color: dark
                        ? const Color(0xFFD9E8F1)
                        : const Color(0xFF334155),
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: StudySpace.md),
              ],
            ),
          ),
        );
      },
    );
  }
}

final class _OwlIllustration extends StatelessWidget {
  const _OwlIllustration({required this.image, required this.title});
  final String image;
  final String title;

  @override
  Widget build(BuildContext context) => Stack(
        alignment: Alignment.center,
        children: [
          Image.asset(
            image,
            width: 260,
            height: 260,
            fit: BoxFit.contain,
            semanticLabel: title,
          ),
          const PositionedDirectional(
            top: 45,
            start: 6,
            child: _FloatingIcon(icon: Icons.checklist_rounded),
          ),
          const PositionedDirectional(
            bottom: 48,
            end: 4,
            child: _FloatingIcon(icon: Icons.auto_graph_rounded),
          ),
        ],
      );
}

final class _FloatingIcon extends StatelessWidget {
  const _FloatingIcon({required this.icon});
  final IconData icon;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(StudyRadius.control),
            boxShadow: [
              BoxShadow(
                color: StudyColors.royalBlue.withValues(alpha: 0.12),
                blurRadius: 12,
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsetsDirectional.all(StudySpace.sm),
            child: Icon(icon, color: StudyColors.turquoise, size: 28),
          ),
        ),
      );
}

final class _PaginationIndicator extends StatelessWidget {
  const _PaginationIndicator({required this.activePage});
  final int activePage;

  @override
  Widget build(BuildContext context) => Row(
        key: const Key('onboardingPagination'),
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (var index = 0; index < 3; index++) ...[
            AnimatedContainer(
              key: Key('onboardingDot-$index'),
              duration: const Duration(milliseconds: 260),
              curve: Curves.easeInOut,
              width: index == activePage ? 40 : 9,
              height: 9,
              decoration: BoxDecoration(
                color: index == activePage
                    ? StudyColors.turquoise
                    : Theme.of(context)
                        .colorScheme
                        .onSurfaceVariant
                        .withValues(alpha: 0.22),
                borderRadius: BorderRadius.circular(20),
              ),
            ),
            if (index != 2) const SizedBox(width: StudySpace.xs),
          ],
        ],
      );
}

final class _GradientActionButton extends StatelessWidget {
  const _GradientActionButton({
    super.key,
    required this.label,
    required this.busy,
    required this.finalPage,
    required this.onPressed,
  });

  final String label;
  final bool busy;
  final bool finalPage;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        enabled: onPressed != null,
        label: label,
        child: Material(
          color: Colors.transparent,
          child: Ink(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: finalPage
                    ? [StudyColors.turquoise, const Color(0xFF2459E7)]
                    : [StudyColors.cyan, StudyColors.turquoise],
              ),
              borderRadius: BorderRadius.circular(StudyRadius.control),
            ),
            child: InkWell(
              onTap: onPressed,
              borderRadius: BorderRadius.circular(StudyRadius.control),
              child: SizedBox(
                width: double.infinity,
                height: 58,
                child: Center(
                  child: busy
                      ? const SizedBox.square(
                          dimension: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Text(
                          label,
                          style:
                              Theme.of(context).textTheme.titleMedium?.copyWith(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w800,
                                  ),
                        ),
                ),
              ),
            ),
          ),
        ),
      );
}
