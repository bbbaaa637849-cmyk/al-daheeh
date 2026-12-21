final class OnboardingPreferences {
  const OnboardingPreferences({
    required this.hasSeenOnboarding,
    required this.localeCode,
    this.authTab = 0,
  });

  final bool hasSeenOnboarding;
  final String? localeCode;
  final int authTab;

  OnboardingPreferences copyWith({
    bool? hasSeenOnboarding,
    String? localeCode,
    int? authTab,
  }) =>
      OnboardingPreferences(
        hasSeenOnboarding: hasSeenOnboarding ?? this.hasSeenOnboarding,
        localeCode: localeCode ?? this.localeCode,
        authTab: authTab ?? this.authTab,
      );
}

abstract interface class OnboardingPreferencesStore {
  Future<OnboardingPreferences> read();
  Future<void> markSeen();
  Future<void> writeLocale(String localeCode);
}
