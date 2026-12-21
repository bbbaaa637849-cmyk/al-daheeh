import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:student_mobile/features/auth/presentation/auth_controller.dart';
import 'package:student_mobile/features/auth/presentation/authentication_screen.dart';
import 'package:student_mobile/features/catalog/presentation/student_home_screen.dart';
import 'package:student_mobile/features/onboarding/presentation/onboarding_controller.dart';
import 'package:student_mobile/features/onboarding/presentation/onboarding_screen.dart';
import 'package:student_mobile/features/onboarding/presentation/splash_screen.dart';
import 'package:student_mobile/l10n/generated/app_localizations.dart';
import 'package:study_design_system/design_system.dart';

/// Resolves stored onboarding and the real authentication session before
/// choosing a destination. The minimum splash time prevents a one-frame flash.
final class AuthGate extends ConsumerStatefulWidget {
  const AuthGate({super.key});

  @override
  ConsumerState<AuthGate> createState() => _AuthGateState();
}

final class _AuthGateState extends ConsumerState<AuthGate> {
  Timer? _splashTimer;
  var _minimumElapsed = false;

  @override
  void initState() {
    super.initState();
    _splashTimer = Timer(const Duration(milliseconds: 1700), () {
      if (mounted) setState(() => _minimumElapsed = true);
    });
  }

  @override
  void dispose() {
    _splashTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final authentication = ref.watch(authControllerProvider);
    final onboarding = ref.watch(onboardingControllerProvider);
    final user = authentication.asData?.value;
    final preferences = onboarding.asData?.value;

    if (user != null && preferences != null && !preferences.hasSeenOnboarding) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          unawaited(ref
              .read(onboardingControllerProvider.notifier)
              .markSeenForAuthenticatedUser());
        }
      });
    }
    ref.listen(authControllerProvider, (previous, next) {
      if (next.asData?.value != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            ref.read(onboardingControllerProvider.notifier).resetAuthTab();
          }
        });
      }
    });

    if (!_minimumElapsed ||
        authentication.isLoading ||
        (user == null && onboarding.isLoading)) {
      return const SplashScreen();
    }
    if (authentication.hasError) {
      return _BootstrapError(
        title: AppLocalizations.of(context).restoreSessionFailed,
        onRetry: () => ref.invalidate(authControllerProvider),
      );
    }
    if (user != null) return StudentHomeScreen(user: user);
    if (onboarding.hasError) {
      return _BootstrapError(
        title: AppLocalizations.of(context).onboardingPreferenceFailed,
        onRetry: () => ref.invalidate(onboardingControllerProvider),
      );
    }
    if (preferences!.hasSeenOnboarding) {
      return AuthenticationScreen(initialTab: preferences.authTab);
    }
    return const OnboardingScreen();
  }
}

final class _BootstrapError extends StatelessWidget {
  const _BootstrapError({required this.title, required this.onRetry});
  final String title;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Scaffold(
        body: StudyStateView(
          icon: Icons.cloud_off_outlined,
          title: title,
          actionLabel: AppLocalizations.of(context).retry,
          onAction: onRetry,
        ),
      );
}
