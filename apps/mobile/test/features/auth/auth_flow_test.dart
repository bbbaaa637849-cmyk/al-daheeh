import 'package:api_client/api_client.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:student_mobile/app/app.dart';
import 'package:student_mobile/core/preferences/theme_mode_controller.dart';
import 'package:student_mobile/features/auth/domain/auth_repository.dart';
import 'package:student_mobile/features/auth/domain/student_profile.dart';
import 'package:student_mobile/features/auth/presentation/auth_controller.dart';
import 'package:student_mobile/features/catalog/domain/catalog_entities.dart';
import 'package:student_mobile/features/catalog/domain/catalog_repository.dart';
import 'package:student_mobile/features/catalog/presentation/catalog_controller.dart';
import 'package:student_mobile/features/catalog/presentation/widgets/daheeh_bottom_navigation_bar.dart';
import 'package:student_mobile/features/onboarding/domain/onboarding_preferences.dart';
import 'package:student_mobile/features/onboarding/presentation/onboarding_controller.dart';
import 'package:study_design_system/design_system.dart';

const _englishStudent = StudentProfile(
  id: 'student-id',
  email: 'student@example.com',
  displayName: 'Test Student',
  roles: ['student'],
  preferredUiLocale: 'en',
  preferredContentLocale: 'ar',
);

void main() {
  testWidgets('failed session restore can retry without clearing local data',
      (tester) async {
    final repository = _FakeAuthRepository(
      restored: _englishStudent,
      restoreFailuresRemaining: 1,
    );
    await tester.pumpWidget(_testApp(repository, locale: const Locale('en')));
    await tester.pumpAndSettle();

    expect(find.textContaining('Your session could not be restored'),
        findsOneWidget);
    expect(repository.clearLocalCalls, 0);
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(find.text('Subjects'), findsWidgets);
    expect(repository.clearLocalCalls, 0);
  });

  testWidgets('login form validates input before calling the backend',
      (tester) async {
    final repository = _FakeAuthRepository();
    await tester.pumpWidget(_testApp(repository, locale: const Locale('en')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('authenticationBrandHeader')), findsOneWidget);
    expect(find.byKey(const Key('authenticationBrandLogo')), findsOneWidget);
    expect(find.byKey(const Key('authenticationFormCard')), findsOneWidget);
    expect(find.text('Student Learning'), findsOneWidget);
    expect(find.text('Enter Al Daheeh'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('loginEmail')), 'invalid');
    await tester.tap(find.byKey(const Key('loginSubmit')));
    await tester.pump();

    expect(find.text('Enter a valid email address.'), findsOneWidget);
    expect(find.text('This field is required.'), findsOneWidget);
    expect(repository.loginCalls, 0);
  });

  testWidgets('registration validates password length on the client',
      (tester) async {
    final repository = _FakeAuthRepository();
    await tester.pumpWidget(_testApp(repository, locale: const Locale('en')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Create account'));
    await tester.pumpAndSettle();

    await tester.enterText(
        find.byKey(const Key('registrationName')), 'Student');
    await tester.enterText(
        find.byKey(const Key('registrationEmail')), 'student@example.com');
    await tester.enterText(
        find.byKey(const Key('registrationPassword')), 'short');
    await tester.enterText(
        find.byKey(const Key('registrationConfirmation')), 'short');
    final submit = find.byKey(const Key('registrationSubmit'));
    await tester.ensureVisible(submit);
    await tester.tap(submit);
    await tester.pump();

    expect(
      find.text('Password must contain at least 12 characters.'),
      findsOneWidget,
    );
    expect(repository.registerCalls, 0);
  });

  testWidgets('forgot-password flow requests and confirms a reset code',
      (tester) async {
    final repository = _FakeAuthRepository();
    await tester.pumpWidget(_testApp(repository, locale: const Locale('en')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('forgotPassword')));
    await tester.pumpAndSettle();
    await tester.enterText(
        find.byKey(const Key('resetEmail')), 'student@example.com');
    await tester.tap(find.byKey(const Key('resetSubmit')));
    await tester.pumpAndSettle();
    expect(repository.resetRequestCalls, 1);
    expect(find.textContaining('If this email belongs'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('resetCode')), '1234567890');
    await tester.enterText(find.byKey(const Key('resetNewPassword')),
        'new correct horse battery staple');
    await tester.enterText(find.byKey(const Key('resetConfirmation')),
        'new correct horse battery staple');
    final submit = find.byKey(const Key('resetSubmit'));
    await tester.ensureVisible(submit);
    await tester.tap(submit);
    await tester.pumpAndSettle();

    expect(repository.resetConfirmCalls, 1);
    expect(
        find.textContaining('Your password has been changed'), findsOneWidget);
  });

  testWidgets('successful login moves to the protected profile',
      (tester) async {
    final repository = _FakeAuthRepository();
    await tester.pumpWidget(_testApp(repository));
    await tester.pumpAndSettle();

    await tester.enterText(
        find.byKey(const Key('loginEmail')), 'student@example.com');
    await tester.enterText(
      find.byKey(const Key('loginPassword')),
      'correct horse battery staple',
    );
    await tester.tap(find.byKey(const Key('loginSubmit')));
    await tester.pumpAndSettle();

    expect(find.text('Subjects'), findsWidgets);
    final navigationBar = tester.widget<DaheehBottomNavigationBar>(
      find.byType(DaheehBottomNavigationBar),
    );
    expect(navigationBar.destinations, hasLength(5));
    expect(
        find.byKey(const Key('modernBottomNavigationSurface')), findsOneWidget);
    expect(find.byKey(const Key('assistantNavigationOrb')), findsOneWidget);
    final lightNavigationDecoration = tester
        .widget<DecoratedBox>(
          find.byKey(const Key('modernBottomNavigationSurface')),
        )
        .decoration as BoxDecoration;
    expect(
      lightNavigationDecoration.color,
      DaheehBottomNavigationBar.lightSurface,
    );
    expect(
      (lightNavigationDecoration.border! as Border).top.color,
      DaheehBottomNavigationBar.lightBorder,
    );
    await tester.tap(find.byKey(const Key('assistantNavigation')));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<DaheehBottomNavigationBar>(
            find.byType(DaheehBottomNavigationBar),
          )
          .selectedIndex,
      2,
    );
    await tester.tap(find.byKey(const Key('profileNavigation')));
    await tester.pumpAndSettle();
    expect(find.text('Test Student'), findsOneWidget);
    expect(find.text('student@example.com'), findsOneWidget);
    expect(repository.loginCalls, 1);
  });

  testWidgets('profile matches the settings layout and changes theme for real',
      (tester) async {
    final repository = _FakeAuthRepository(restored: _englishStudent);
    final themeStore = _MemoryThemeModeStore();
    await tester.pumpWidget(_testApp(repository, themeStore: themeStore));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('profileNavigation')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('profileIdentityCard')), findsOneWidget);
    expect(find.byKey(const Key('profileLanguageSection')), findsOneWidget);
    expect(find.byKey(const Key('editProfileButton')), findsOneWidget);
    expect(find.byKey(const Key('changeProfilePhotoButton')), findsOneWidget);

    final appearance = find.byKey(const Key('profileAppearanceSection'));
    await tester.ensureVisible(appearance);
    await tester.pumpAndSettle();
    expect(appearance, findsOneWidget);
    await tester.tap(find.byKey(const Key('themeDarkButton')));
    await tester.pumpAndSettle();
    expect(
      Theme.of(tester.element(appearance)).brightness,
      Brightness.dark,
    );
    expect(themeStore.saved, ThemeMode.dark);
    final overlay = tester
        .widgetList<AnnotatedRegion<SystemUiOverlayStyle>>(
          find.byType(AnnotatedRegion<SystemUiOverlayStyle>),
        )
        .last
        .value;
    expect(overlay.statusBarIconBrightness, Brightness.light);
    expect(overlay.systemNavigationBarIconBrightness, Brightness.light);
    final darkNavigationDecoration = tester
        .widget<DecoratedBox>(
          find.byKey(const Key('modernBottomNavigationSurface')),
        )
        .decoration as BoxDecoration;
    expect(
      darkNavigationDecoration.color,
      DaheehBottomNavigationBar.darkSurface,
    );
    expect(
      (darkNavigationDecoration.border! as Border).top.color,
      DaheehBottomNavigationBar.darkBorder,
    );
    await tester.tap(find.byKey(const Key('themeSystemButton')));
    await tester.pumpAndSettle();
    expect(themeStore.saved, ThemeMode.system);

    final security = find.byKey(const Key('profileSecuritySection'));
    await tester.ensureVisible(security);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('changePasswordButton')), findsOneWidget);
    expect(find.byKey(const Key('sessionSecurityButton')), findsOneWidget);
  });

  testWidgets('profile information editor saves real account fields',
      (tester) async {
    final repository = _FakeAuthRepository(restored: _englishStudent);
    await tester.pumpWidget(_testApp(repository));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('profileNavigation')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('editProfileButton')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('profileDisplayName')),
      'Updated Student',
    );
    await tester.tap(find.byKey(const Key('saveProfileButton')));
    await tester.pumpAndSettle();

    expect(repository.updateCalls, 1);
    expect(find.text('Updated Student'), findsOneWidget);
  });

  testWidgets('restored Arabic session renders the protected UI right-to-left',
      (tester) async {
    final repository = _FakeAuthRepository(
      restored: const StudentProfile(
        id: 'student-id',
        email: 'student@example.com',
        displayName: 'طالب',
        roles: ['student'],
        preferredUiLocale: 'ar',
        preferredContentLocale: 'ar',
      ),
    );
    await tester.pumpWidget(_testApp(repository));
    await tester.pumpAndSettle();

    expect(find.text('المواد'), findsWidgets);
    final directionality = tester.widget<Directionality>(
      find.byType(Directionality).first,
    );
    expect(directionality.textDirection, TextDirection.rtl);
  });

  testWidgets('Arabic language selection stays on the right in RTL',
      (tester) async {
    final repository = _FakeAuthRepository(
      restored: const StudentProfile(
        id: 'student-id',
        email: 'student@example.com',
        displayName: 'طالب',
        roles: ['student'],
        preferredUiLocale: 'ar',
        preferredContentLocale: 'ar',
      ),
    );
    await tester.pumpWidget(_testApp(repository));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('profileNavigation')));
    await tester.pumpAndSettle();

    final arabic = find.byKey(const Key('profileLanguageArabic'));
    final english = find.byKey(const Key('profileLanguageEnglish'));
    expect(
        tester.getCenter(arabic).dx, greaterThan(tester.getCenter(english).dx));

    final selectedMaterial = tester.widget<Material>(
      find.descendant(of: arabic, matching: find.byType(Material)).first,
    );
    expect(
      selectedMaterial.color,
      Theme.of(tester.element(arabic)).colorScheme.secondary,
    );
  });

  testWidgets('logout clears the Flutter authentication state', (tester) async {
    final repository = _FakeAuthRepository(restored: _englishStudent);
    await tester.pumpWidget(_testApp(repository, locale: const Locale('en')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('profileNavigation')));
    await tester.pumpAndSettle();
    final logout = find.byKey(const Key('logoutButton'));
    await tester.ensureVisible(logout);
    await tester.pumpAndSettle();
    await tester.tap(logout);
    await tester.pumpAndSettle();

    expect(find.text('Sign in'), findsWidgets);
    expect(repository.logoutCalls, 1);
  });

  testWidgets('a remotely revoked session signs out with an explanation',
      (tester) async {
    final repository = _FakeAuthRepository(restored: _englishStudent);
    await tester.pumpWidget(_testApp(repository, locale: const Locale('en')));
    await tester.pumpAndSettle();
    final container = ProviderScope.containerOf(
      tester.element(find.byType(StudentApp)),
    );

    container.read(sessionRevokedSignalProvider.notifier).state += 1;
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('sessionEndedNotice')), findsOneWidget);
    expect(find.text('Sign in'), findsWidgets);
    expect(repository.clearLocalCalls, 1);
  });

  testWidgets('wide layout uses a rail and follows dark system theme',
      (tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    tester.binding.platformDispatcher.platformBrightnessTestValue =
        Brightness.dark;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
      tester.binding.platformDispatcher.clearPlatformBrightnessTestValue();
    });
    await tester
        .pumpWidget(_testApp(_FakeAuthRepository(restored: _englishStudent)));
    await tester.pumpAndSettle();
    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    expect(Theme.of(tester.element(find.byType(NavigationRail))).brightness,
        Brightness.dark);
    await tester.tap(find.text('Your profile').last);
    await tester.pumpAndSettle();
    expect(find.text('student@example.com'), findsOneWidget);
  });

  testWidgets('Arabic is the default without a saved or account locale',
      (tester) async {
    await tester.pumpWidget(_testApp(_FakeAuthRepository()));
    await tester.pumpAndSettle();
    expect(Directionality.of(tester.element(find.byType(Scaffold).first)),
        TextDirection.rtl);
  });

  testWidgets('saved English locale is applied before authentication',
      (tester) async {
    await tester.pumpWidget(_testApp(
      _FakeAuthRepository(),
      initialPreferences: const OnboardingPreferences(
        hasSeenOnboarding: true,
        localeCode: 'en',
      ),
    ));
    await tester.pumpAndSettle();
    expect(Directionality.of(tester.element(find.byType(Scaffold).first)),
        TextDirection.ltr);
    expect(find.text('Student Learning'), findsOneWidget);
  });

  testWidgets('English selection mirrors the profile and saves device locale',
      (tester) async {
    const arabicStudent = StudentProfile(
      id: 'student-id',
      email: 'student@example.com',
      displayName: 'Test Student',
      roles: ['student'],
      preferredUiLocale: 'ar',
      preferredContentLocale: 'ar',
    );
    final store = _SeenOnboardingStore();
    await tester.pumpWidget(_testApp(
      _FakeAuthRepository(restored: arabicStudent),
      onboardingStore: store,
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('profileNavigation')));
    await tester.pumpAndSettle();
    final english = find.byKey(const Key('profileLanguageEnglish'));
    await tester.ensureVisible(english);
    await tester.tap(english);
    await tester.pumpAndSettle();
    expect(store.savedLocale, 'en');
    expect(Directionality.of(tester.element(english)), TextDirection.ltr);
    expect(Theme.of(tester.element(english)).textTheme.bodyMedium?.fontFamily,
        StudyTypography.interFontFamily);
  });
}

Widget _testApp(
  _FakeAuthRepository repository, {
  Locale? locale,
  ThemeModeStore? themeStore,
  OnboardingPreferencesStore? onboardingStore,
  OnboardingPreferences? initialPreferences,
}) {
  return ProviderScope(
    overrides: [
      authRepositoryProvider.overrideWithValue(repository),
      themeModeStoreProvider
          .overrideWithValue(themeStore ?? _MemoryThemeModeStore()),
      onboardingPreferencesStoreProvider
          .overrideWithValue(onboardingStore ?? _SeenOnboardingStore()),
      initialOnboardingPreferencesProvider
          .overrideWithValue(initialPreferences),
      catalogRepositoryProvider
          .overrideWithValue(const _EmptyCatalogRepository()),
    ],
    child: StudentApp(locale: locale),
  );
}

final class _EmptyCatalogRepository implements CatalogRepository {
  const _EmptyCatalogRepository();

  @override
  Future<CatalogPage<CatalogNamedItem>> listSubjects(
          {required String locale}) async =>
      const CatalogPage(items: [], nextCursor: null);

  @override
  Future<CatalogPage<CatalogNamedItem>> listCategories(
          {required String locale}) async =>
      const CatalogPage(items: [], nextCursor: null);

  @override
  Future<CatalogPage<CatalogNamedItem>> listChapters({
    required String subjectId,
    required String locale,
  }) async =>
      const CatalogPage(items: [], nextCursor: null);

  @override
  Future<CatalogPage<CatalogContent>> listContent({
    required String locale,
    String? kind,
    String? subjectId,
    String? chapterId,
    String? categoryId,
    String? query,
  }) async =>
      const CatalogPage(items: [], nextCursor: null);

  @override
  Future<CatalogContent> getContent({
    required String contentId,
    required String locale,
  }) =>
      throw StateError('No content');

  @override
  Future<void> setFavorite(
      {required String contentId, required bool favorite}) async {}

  @override
  Future<CatalogLibrary> getLibrary({required String locale}) async =>
      const CatalogLibrary(favorites: [], recent: []);

  @override
  Future<CatalogPage<CatalogContent>> listFavoritesPage({
    required String locale,
    String? kind,
    String? query,
    String? cursor,
    int limit = 25,
  }) async =>
      const CatalogPage(items: [], nextCursor: null);

  @override
  Future<CatalogPage<CatalogContent>> listRecentPage({
    required String locale,
    String? query,
    String? cursor,
    int limit = 25,
  }) async =>
      const CatalogPage(items: [], nextCursor: null);
}

final class _FakeAuthRepository implements AuthRepository {
  _FakeAuthRepository({this.restored, this.restoreFailuresRemaining = 0});

  final StudentProfile? restored;
  int restoreFailuresRemaining;
  var clearLocalCalls = 0;
  var loginCalls = 0;
  var registerCalls = 0;
  var logoutCalls = 0;
  var resetRequestCalls = 0;
  var resetConfirmCalls = 0;
  var updateCalls = 0;

  @override
  Future<void> clearLocalSession() async {
    clearLocalCalls += 1;
  }

  @override
  Future<Uint8List> loadAvatar() async => Uint8List(0);

  @override
  Future<StudentProfile> uploadAvatar({
    required String filename,
    required String contentType,
    required Uint8List bytes,
  }) async =>
      restored ?? _englishStudent;

  @override
  void dispose() {}

  @override
  Future<StudentProfile> login({
    required String email,
    required String password,
  }) async {
    loginCalls += 1;
    return _englishStudent;
  }

  @override
  Future<void> requestPasswordReset({required String email}) async {
    resetRequestCalls += 1;
  }

  @override
  Future<void> confirmPasswordReset({
    required String email,
    required String code,
    required String password,
    required String passwordConfirmation,
  }) async {
    resetConfirmCalls += 1;
  }

  @override
  Future<void> logout() async {
    logoutCalls += 1;
  }

  @override
  Future<StudentProfile> register({
    required String email,
    required String displayName,
    required String password,
    required String passwordConfirmation,
    required String preferredUiLocale,
    required String preferredContentLocale,
  }) async {
    registerCalls += 1;
    return _englishStudent;
  }

  @override
  Future<StudentProfile?> restoreSession() async {
    if (restoreFailuresRemaining > 0) {
      restoreFailuresRemaining -= 1;
      throw ApiException.network('offline', StateError('offline'));
    }
    return restored;
  }

  @override
  Future<StudentProfile> updateProfile({
    required String displayName,
    required String preferredUiLocale,
    required String preferredContentLocale,
  }) async {
    updateCalls += 1;
    return StudentProfile(
      id: _englishStudent.id,
      email: _englishStudent.email,
      displayName: displayName,
      roles: _englishStudent.roles,
      preferredUiLocale: preferredUiLocale,
      preferredContentLocale: preferredContentLocale,
    );
  }

  @override
  Future<void> deleteAccount({
    required String currentPassword,
    String? reason,
  }) async {}
}

final class _MemoryThemeModeStore implements ThemeModeStore {
  ThemeMode? saved;

  @override
  Future<ThemeMode?> read() async => saved;

  @override
  Future<void> write(ThemeMode mode) async => saved = mode;
}

final class _SeenOnboardingStore implements OnboardingPreferencesStore {
  String? savedLocale;

  @override
  Future<OnboardingPreferences> read() async => OnboardingPreferences(
        hasSeenOnboarding: true,
        localeCode: savedLocale,
      );

  @override
  Future<void> markSeen() async {}

  @override
  Future<void> writeLocale(String localeCode) async => savedLocale = localeCode;
}
