import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:student_mobile/app/app.dart';
import 'package:student_mobile/core/preferences/theme_mode_controller.dart';
import 'package:student_mobile/features/auth/domain/auth_repository.dart';
import 'package:student_mobile/features/auth/domain/student_profile.dart';
import 'package:student_mobile/features/auth/presentation/auth_controller.dart';
import 'package:student_mobile/features/auth/presentation/authentication_screen.dart';
import 'package:student_mobile/features/catalog/presentation/student_home_screen.dart';
import 'package:student_mobile/features/onboarding/domain/onboarding_preferences.dart';
import 'package:student_mobile/features/onboarding/presentation/onboarding_controller.dart';
import 'package:student_mobile/features/onboarding/presentation/onboarding_screen.dart';
import 'package:student_mobile/features/onboarding/presentation/splash_screen.dart';

void main() {
  Widget app(_AuthFake auth, _OnboardingStoreFake store, {ThemeMode? mode}) =>
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(auth),
          onboardingPreferencesStoreProvider.overrideWithValue(store),
          themeModeStoreProvider.overrideWithValue(_ThemeStoreFake(mode)),
        ],
        child: const StudentApp(),
      );

  testWidgets('splash waits for session check and first run opens Arabic pages',
      (tester) async {
    final auth = _AuthFake()..pendingRestore = Completer<StudentProfile?>();
    await tester.pumpWidget(app(auth, _OnboardingStoreFake()));
    expect(find.byType(SplashScreen), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
    expect(find.byType(SplashScreen), findsOneWidget);
    auth.pendingRestore!.complete(null);
    await tester.pumpAndSettle();
    expect(find.byType(OnboardingScreen), findsOneWidget);
    expect(find.text('مكتبتك الدراسية في مكان واحد'), findsOneWidget);
    expect(
      Directionality.of(tester.element(find.byType(OnboardingScreen))),
      TextDirection.rtl,
    );
    expect(
      tester.getCenter(find.byKey(const Key('onboardingDot-0'))).dx,
      greaterThan(
          tester.getCenter(find.byKey(const Key('onboardingDot-1'))).dx),
    );
    await tester.drag(
      find.byKey(const Key('onboardingPages')),
      const Offset(420, 0),
    );
    await tester.pumpAndSettle();
    expect(find.text('تعلّم بذكاء مع da7hee7'), findsOneWidget);
  });

  testWidgets('language changes immediately and swiping advances the carousel',
      (tester) async {
    final store = _OnboardingStoreFake();
    await tester.pumpWidget(app(_AuthFake(), store));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('onboardingLanguageButton')));
    await tester.pumpAndSettle();
    expect(store.locale, 'en');
    expect(find.text('Your study library in one place'), findsOneWidget);
    expect(
      Directionality.of(tester.element(find.byType(OnboardingScreen))),
      TextDirection.ltr,
    );
    expect(
      tester.getCenter(find.byKey(const Key('onboardingDot-0'))).dx,
      lessThan(tester.getCenter(find.byKey(const Key('onboardingDot-1'))).dx),
    );
    await tester.drag(
      find.byKey(const Key('onboardingPages')),
      const Offset(-420, 0),
    );
    await tester.pumpAndSettle();
    expect(find.text('Learn smarter with da7hee7'), findsOneWidget);
    await tester.tap(find.byKey(const Key('onboardingPreviousButton')));
    await tester.pumpAndSettle();
    expect(find.text('Your study library in one place'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(app(_AuthFake(), store));
    await tester.pumpAndSettle();
    expect(find.text('Your study library in one place'), findsOneWidget);
  });

  testWidgets('fast bootstrap still shows splash for its minimum duration',
      (tester) async {
    final store = _OnboardingStoreFake()..seen = true;
    await tester.pumpWidget(app(_AuthFake(), store));
    await tester.pump(const Duration(milliseconds: 1200));
    expect(find.byType(SplashScreen), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump();
    expect(find.byType(AuthenticationScreen), findsOneWidget);
  });

  testWidgets('skip records completion and opens sign-in', (tester) async {
    final store = _OnboardingStoreFake();
    await tester.pumpWidget(app(_AuthFake(), store));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('onboardingSkipButton')));
    await tester.pumpAndSettle();
    expect(store.seen, isTrue);
    expect(find.byKey(const Key('loginEmail')), findsOneWidget);
  });

  testWidgets('final CTA saves first-run state and opens create-account tab',
      (tester) async {
    final store = _OnboardingStoreFake();
    await tester.pumpWidget(app(_AuthFake(), store));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('onboardingPrimaryButton')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('onboardingPrimaryButton')));
    await tester.pumpAndSettle();
    expect(find.text('نظّم مذاكرتك وتابع تقدمك'), findsOneWidget);
    expect(find.byKey(const Key('onboardingSkipButton')), findsNothing);
    await tester.tap(find.byKey(const Key('onboardingPrimaryButton')));
    await tester.pumpAndSettle();
    expect(store.seen, isTrue);
    expect(find.byType(AuthenticationScreen), findsOneWidget);
    expect(find.byKey(const Key('registrationName')), findsOneWidget);
  });

  testWidgets('final sign-in link returns to login and skips onboarding later',
      (tester) async {
    final store = _OnboardingStoreFake();
    await tester.pumpWidget(app(_AuthFake(), store));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('onboardingPrimaryButton')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('onboardingPrimaryButton')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('onboardingSignInButton')));
    await tester.pumpAndSettle();
    expect(store.seen, isTrue);
    expect(find.byKey(const Key('loginEmail')), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(app(_AuthFake(), store));
    await tester.pumpAndSettle();
    expect(find.byType(OnboardingScreen), findsNothing);
    expect(find.byType(AuthenticationScreen), findsOneWidget);
  });

  testWidgets('valid restored session bypasses onboarding and marks it seen',
      (tester) async {
    final store = _OnboardingStoreFake();
    await tester.pumpWidget(app(_AuthFake(restored: _student), store));
    await tester.pumpAndSettle();
    expect(find.byType(StudentHomeScreen), findsOneWidget);
    expect(find.byType(OnboardingScreen), findsNothing);
    expect(store.seen, isTrue);
  });

  testWidgets('dark system theme is used on first-run pages', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final store = _OnboardingStoreFake();
    await tester.pumpWidget(app(_AuthFake(), store, mode: ThemeMode.dark));
    await tester.pumpAndSettle();
    final screen = tester.widget<Scaffold>(find.byType(Scaffold).first);
    expect(screen.backgroundColor, const Color(0xFF0B132B));
    expect(tester.takeException(), isNull);
  });
}

const _student = StudentProfile(
  id: 'student-1',
  email: 'student@example.com',
  displayName: 'Student',
  roles: ['student'],
  preferredUiLocale: 'en',
  preferredContentLocale: 'en',
);

final class _OnboardingStoreFake implements OnboardingPreferencesStore {
  bool seen = false;
  String? locale;

  @override
  Future<OnboardingPreferences> read() async => OnboardingPreferences(
        hasSeenOnboarding: seen,
        localeCode: locale,
      );

  @override
  Future<void> markSeen() async => seen = true;

  @override
  Future<void> writeLocale(String localeCode) async => locale = localeCode;
}

final class _ThemeStoreFake implements ThemeModeStore {
  const _ThemeStoreFake(this.mode);
  final ThemeMode? mode;
  @override
  Future<ThemeMode?> read() async => mode;
  @override
  Future<void> write(ThemeMode mode) async {}
}

final class _AuthFake implements AuthRepository {
  _AuthFake({this.restored});
  final StudentProfile? restored;
  Completer<StudentProfile?>? pendingRestore;

  @override
  Future<StudentProfile?> restoreSession() =>
      pendingRestore?.future ?? Future.value(restored);
  @override
  Future<void> clearLocalSession() async {}
  @override
  void dispose() {}
  @override
  Future<void> logout() async {}
  @override
  Future<StudentProfile> login(
          {required String email, required String password}) async =>
      _student;
  @override
  Future<StudentProfile> register({
    required String email,
    required String displayName,
    required String password,
    required String passwordConfirmation,
    required String preferredUiLocale,
    required String preferredContentLocale,
  }) async =>
      _student;
  @override
  Future<void> requestPasswordReset({required String email}) async {}
  @override
  Future<void> confirmPasswordReset({
    required String email,
    required String code,
    required String password,
    required String passwordConfirmation,
  }) async {}
  @override
  Future<StudentProfile> updateProfile({
    required String displayName,
    required String preferredUiLocale,
    required String preferredContentLocale,
  }) async =>
      _student;
  @override
  Future<StudentProfile> uploadAvatar({
    required String filename,
    required String contentType,
    required Uint8List bytes,
  }) async =>
      _student;
  @override
  Future<Uint8List> loadAvatar() async => Uint8List(0);
  @override
  Future<void> deleteAccount({
    required String currentPassword,
    String? reason,
  }) async {}
}
