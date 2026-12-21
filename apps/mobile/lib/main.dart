import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:student_mobile/app/app.dart';
import 'package:student_mobile/core/preferences/theme_mode_controller.dart';
import 'package:student_mobile/features/onboarding/data/secure_onboarding_preferences_store.dart';
import 'package:student_mobile/features/onboarding/domain/onboarding_preferences.dart';
import 'package:student_mobile/features/onboarding/presentation/onboarding_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final themeStore = SecureThemeModeStore();
  final onboardingStore = SecureOnboardingPreferencesStore();
  ThemeMode initialMode;
  OnboardingPreferences? initialOnboarding;
  try {
    initialMode = await themeStore.read() ?? ThemeMode.system;
  } on Object {
    initialMode = ThemeMode.system;
  }
  try {
    initialOnboarding = await onboardingStore.read();
  } on Object {
    // The controller will retry and show its real error state if storage fails.
  }
  runApp(ProviderScope(
    overrides: [
      themeModeStoreProvider.overrideWithValue(themeStore),
      initialThemeModeProvider.overrideWithValue(initialMode),
      onboardingPreferencesStoreProvider.overrideWithValue(onboardingStore),
      initialOnboardingPreferencesProvider.overrideWithValue(initialOnboarding),
    ],
    child: const StudentApp(),
  ));
}
