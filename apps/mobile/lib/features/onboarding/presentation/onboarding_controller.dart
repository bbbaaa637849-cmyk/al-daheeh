import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:student_mobile/features/onboarding/data/secure_onboarding_preferences_store.dart';
import 'package:student_mobile/features/onboarding/domain/onboarding_preferences.dart';

final onboardingPreferencesStoreProvider =
    Provider<OnboardingPreferencesStore>((ref) {
  return SecureOnboardingPreferencesStore();
});

/// The production entry point loads this before the first Flutter frame.
final initialOnboardingPreferencesProvider =
    Provider<OnboardingPreferences?>((ref) => null);

final onboardingControllerProvider =
    AsyncNotifierProvider<OnboardingController, OnboardingPreferences>(
  OnboardingController.new,
);

final class OnboardingController extends AsyncNotifier<OnboardingPreferences> {
  bool _markingExistingUser = false;

  @override
  Future<OnboardingPreferences> build() async =>
      ref.read(initialOnboardingPreferencesProvider) ??
      await ref.read(onboardingPreferencesStoreProvider).read();

  Future<void> selectLocale(String localeCode) async {
    if (localeCode != 'ar' && localeCode != 'en') return;
    final current = state.valueOrNull;
    if (current == null || current.localeCode == localeCode) return;
    state = AsyncData(current.copyWith(localeCode: localeCode));
    try {
      await ref
          .read(onboardingPreferencesStoreProvider)
          .writeLocale(localeCode);
    } on Object {
      state = AsyncData(current);
      rethrow;
    }
  }

  Future<void> complete({required bool createAccount}) async {
    final current = state.requireValue;
    await ref.read(onboardingPreferencesStoreProvider).markSeen();
    state = AsyncData(current.copyWith(
      hasSeenOnboarding: true,
      authTab: createAccount ? 1 : 0,
    ));
  }

  Future<void> markSeenForAuthenticatedUser() async {
    final current = state.valueOrNull;
    if (current == null || current.hasSeenOnboarding || _markingExistingUser) {
      return;
    }
    _markingExistingUser = true;
    state = AsyncData(current.copyWith(hasSeenOnboarding: true));
    try {
      await ref.read(onboardingPreferencesStoreProvider).markSeen();
    } on Object {
      // An existing authenticated user still enters the app. Retry on a later
      // launch if this cosmetic first-run flag cannot be persisted right now.
    } finally {
      _markingExistingUser = false;
    }
  }

  void resetAuthTab() {
    final current = state.valueOrNull;
    if (current != null && current.authTab != 0) {
      state = AsyncData(current.copyWith(authTab: 0));
    }
  }
}
