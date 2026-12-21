import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:student_mobile/features/onboarding/domain/onboarding_preferences.dart';

final class SecureOnboardingPreferencesStore
    implements OnboardingPreferencesStore {
  SecureOnboardingPreferencesStore({FlutterSecureStorage? storage})
      : _storage = storage ?? const FlutterSecureStorage();

  static const _seenKey = 'student_learning_has_seen_onboarding';
  static const _localeKey = 'student_learning_onboarding_locale';
  final FlutterSecureStorage _storage;

  @override
  Future<OnboardingPreferences> read() async {
    final seen = await _storage.read(key: _seenKey);
    final locale = await _storage.read(key: _localeKey);
    return OnboardingPreferences(
      hasSeenOnboarding: seen == 'true',
      localeCode: locale == 'ar' || locale == 'en' ? locale : null,
    );
  }

  @override
  Future<void> markSeen() => _storage.write(key: _seenKey, value: 'true');

  @override
  Future<void> writeLocale(String localeCode) {
    if (localeCode != 'ar' && localeCode != 'en') {
      throw ArgumentError.value(localeCode, 'localeCode');
    }
    return _storage.write(key: _localeKey, value: localeCode);
  }
}
