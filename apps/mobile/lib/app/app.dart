import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:student_mobile/core/preferences/theme_mode_controller.dart';
import 'package:student_mobile/features/auth/presentation/auth_controller.dart';
import 'package:student_mobile/features/auth/presentation/auth_gate.dart';
import 'package:student_mobile/features/onboarding/presentation/onboarding_controller.dart';
import 'package:student_mobile/l10n/generated/app_localizations.dart';
import 'package:study_design_system/design_system.dart';

final class StudentApp extends ConsumerWidget {
  const StudentApp({super.key, this.locale});

  final Locale? locale;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authenticatedLocale =
        ref.watch(authControllerProvider).asData?.value?.preferredUiLocale;
    final launchPreferences =
        ref.watch(onboardingControllerProvider).asData?.value;
    final themeMode = ref.watch(themeModeProvider);
    final effectiveLocale = locale ??
        Locale(launchPreferences?.localeCode ?? authenticatedLocale ?? 'ar');
    return MaterialApp(
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      debugShowCheckedModeBanner: false,
      locale: effectiveLocale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      theme: StudyTheme.light(localeCode: effectiveLocale.languageCode),
      darkTheme: StudyTheme.dark(localeCode: effectiveLocale.languageCode),
      themeMode: themeMode,
      builder: (context, child) {
        final dark = Theme.of(context).brightness == Brightness.dark;
        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: SystemUiOverlayStyle(
            statusBarColor: Colors.transparent,
            statusBarIconBrightness: dark ? Brightness.light : Brightness.dark,
            statusBarBrightness: dark ? Brightness.dark : Brightness.light,
            systemNavigationBarColor:
                dark ? StudyColors.darkNavy : StudyColors.lightCanvas,
            systemNavigationBarIconBrightness:
                dark ? Brightness.light : Brightness.dark,
            systemNavigationBarDividerColor: Colors.transparent,
            systemNavigationBarContrastEnforced: false,
          ),
          child: child!,
        );
      },
      home: const AuthGate(),
    );
  }
}
