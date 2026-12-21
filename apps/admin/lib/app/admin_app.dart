import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:student_admin/core/preferences/admin_locale_storage.dart';
import 'package:student_admin/core/preferences/browser_document.dart';
import 'package:student_admin/features/auth/presentation/admin_auth_controller.dart';
import 'package:student_admin/features/auth/presentation/admin_login_screen.dart';
import 'package:student_admin/features/content/presentation/admin_dashboard_screen.dart';
import 'package:student_admin/l10n/generated/app_localizations.dart';
import 'package:study_design_system/design_system.dart';

final class AdminApp extends ConsumerStatefulWidget {
  const AdminApp({super.key, this.initialLocaleCode});

  final String? initialLocaleCode;

  @override
  ConsumerState<AdminApp> createState() => _AdminAppState();
}

final class _AdminAppState extends ConsumerState<AdminApp> {
  ThemeMode _themeMode = ThemeMode.system;
  Locale? _localeOverride;

  @override
  void initState() {
    super.initState();
    if (widget.initialLocaleCode case 'ar' || 'en') {
      _localeOverride = Locale(widget.initialLocaleCode!);
    }
  }

  void _changeLocale(Locale locale) {
    setState(() => _localeOverride = locale);
    try {
      writeAdminLocale(locale.languageCode);
    } on Object {
      // A browser storage restriction must not block a live language switch.
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(adminAuthControllerProvider);
    final locale = session.asData?.value?.preferredUiLocale;
    final effectiveLocale =
        _localeOverride ?? Locale(locale == 'en' ? 'en' : 'ar');
    setBrowserLocale(effectiveLocale.languageCode);
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      locale: effectiveLocale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      theme: StudyTheme.light(localeCode: effectiveLocale.languageCode),
      darkTheme: StudyTheme.dark(localeCode: effectiveLocale.languageCode),
      themeMode: _themeMode,
      home: session.when(
        loading: () => const _RestoringScreen(),
        error: (_, __) => _RestoreErrorScreen(
          onRetry: () => ref.invalidate(adminAuthControllerProvider),
        ),
        data: (user) => user == null
            ? const AdminLoginScreen()
            : user.isAdmin
            ? AdminDashboardScreen(
                user: user,
                themeMode: _themeMode,
                onThemeModeChanged: (mode) => setState(() => _themeMode = mode),
                onLocaleChanged: _changeLocale,
              )
            : _AccessDeniedScreen(
                onLogout: () =>
                    ref.read(adminAuthControllerProvider.notifier).logout(),
              ),
      ),
    );
  }
}

final class _AccessDeniedScreen extends StatelessWidget {
  const _AccessDeniedScreen({required this.onLogout});

  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: StudyStateView(
      icon: Icons.lock_outline,
      title: AppLocalizations.of(context).adminAccessRequired,
      actionLabel: AppLocalizations.of(context).logout,
      onAction: onLogout,
    ),
  );
}

final class _RestoreErrorScreen extends StatelessWidget {
  const _RestoreErrorScreen({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context);
    return Scaffold(
      body: StudyStateView(
        icon: Icons.cloud_off_outlined,
        title: localizations.restoreSessionFailed,
        actionLabel: localizations.retry,
        onAction: onRetry,
      ),
    );
  }
}

final class _RestoringScreen extends StatelessWidget {
  const _RestoringScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Semantics(
          label: AppLocalizations.of(context).restoringSession,
          child: const CircularProgressIndicator(),
        ),
      ),
    );
  }
}
