import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:student_mobile/features/sessions/domain/session_entities.dart';
import 'package:student_mobile/features/sessions/domain/session_repository.dart';
import 'package:student_mobile/features/sessions/presentation/manage_sessions_screen.dart';
import 'package:student_mobile/features/sessions/presentation/session_controller.dart';
import 'package:student_mobile/l10n/generated/app_localizations.dart';
import 'package:study_design_system/design_system.dart';

void main() {
  Future<void> showScreen(
    WidgetTester tester,
    _SessionRepositoryFake repository, {
    Locale locale = const Locale('en'),
    ThemeMode themeMode = ThemeMode.light,
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [sessionRepositoryProvider.overrideWithValue(repository)],
        child: MaterialApp(
          locale: locale,
          theme: StudyTheme.light(),
          darkTheme: StudyTheme.dark(),
          themeMode: themeMode,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const ManageSessionsScreen(userId: 'student-1'),
        ),
      ),
    );
  }

  testWidgets('shows session-shaped skeletons while loading', (tester) async {
    final repository = _SessionRepositoryFake()
      ..pendingList = Completer<StudentSessionPage>();
    await showScreen(tester, repository);
    await tester.pump();
    expect(find.byKey(const Key('currentSessionSkeleton')), findsOneWidget);
    expect(find.byKey(const Key('sessionSkeleton')), findsNWidgets(3));
    repository.pendingList!.complete(repository.page);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('session-session-1')), findsOneWidget);
  });

  testWidgets('current device has no revoke action; cancel and confirm work',
      (tester) async {
    final repository = _SessionRepositoryFake();
    await showScreen(tester, repository);
    await tester.pumpAndSettle();

    expect(find.text('This device • Active now'), findsOneWidget);
    expect(find.text('End session'), findsOneWidget);
    await tester.ensureVisible(find.text('End session'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('End session'));
    await tester.pumpAndSettle();
    expect(find.text('End session on Android tablet?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(repository.revokedId, isNull);

    await tester.ensureVisible(find.text('End session'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('End session'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('confirmRevokeSessionButton')));
    await tester.pumpAndSettle();
    expect(repository.revokedId, 'session-2');
    expect(
        find.text('No other devices are connected to your account right now.'),
        findsOneWidget);
    expect(find.byKey(const Key('revokeOtherSessionsButton')), findsNothing);
    expect(find.text('Session ended successfully'), findsOneWidget);
  });

  testWidgets('ends all other sessions after confirmation', (tester) async {
    final repository = _SessionRepositoryFake();
    await showScreen(tester, repository);
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('revokeOtherSessionsButton')));
    await tester.pumpAndSettle();
    expect(find.text('End all other sessions?'), findsOneWidget);
    await tester.tap(find.byKey(const Key('confirmRevokeSessionButton')));
    await tester.pumpAndSettle();
    expect(repository.revokedOthers, isTrue);
    expect(find.byKey(const Key('session-session-2')), findsNothing);
    expect(find.byKey(const Key('session-session-1')), findsOneWidget);
  });

  testWidgets('shows error and retries the list request', (tester) async {
    final repository = _SessionRepositoryFake()..failListCount = 1;
    await showScreen(tester, repository);
    await tester.pumpAndSettle();
    expect(find.text('Could not load active sessions.'), findsOneWidget);
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('session-session-1')), findsOneWidget);
  });

  testWidgets('Arabic dark layout stays readable at phone width',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await showScreen(
      tester,
      _SessionRepositoryFake(),
      locale: const Locale('ar'),
      themeMode: ThemeMode.dark,
    );
    await tester.pumpAndSettle();

    expect(find.text('إدارة الجلسات'), findsOneWidget);
    expect(find.text('هذا الجهاز • نشط الآن'), findsOneWidget);
    expect(
      Directionality.of(tester.element(find.text('إدارة الجلسات'))),
      TextDirection.rtl,
    );
    final card = tester.widget<Container>(
      find.byKey(const Key('session-session-1')),
    );
    expect((card.decoration! as BoxDecoration).color, StudyColors.darkSurface);
    expect(tester.takeException(), isNull);
  });
}

final class _SessionRepositoryFake implements SessionRepository {
  Completer<StudentSessionPage>? pendingList;
  int failListCount = 0;
  String? revokedId;
  bool revokedOthers = false;

  StudentSessionPage get page {
    final now = DateTime.now().toUtc();
    final items = [
      StudentSession(
        id: 'session-1',
        deviceName: 'Android phone',
        platform: 'android',
        osVersion: '15',
        approxLocation: null,
        lastActiveAt: now,
        expiresAt: now.add(const Duration(days: 30)),
        createdAt: now,
        isCurrent: true,
      ),
      if (revokedId == null && !revokedOthers)
        StudentSession(
          id: 'session-2',
          deviceName: 'Android tablet',
          platform: 'android',
          osVersion: '14',
          approxLocation: 'Cairo, Egypt',
          lastActiveAt: now.subtract(const Duration(hours: 2)),
          expiresAt: now.add(const Duration(days: 29)),
          createdAt: now,
          isCurrent: false,
        ),
    ];
    return StudentSessionPage(items: items, activeCount: items.length);
  }

  @override
  Future<StudentSessionPage> list() async {
    if (failListCount > 0) {
      failListCount--;
      throw StateError('Network unavailable');
    }
    return pendingList == null ? page : pendingList!.future;
  }

  @override
  Future<void> revoke(String sessionId) async => revokedId = sessionId;

  @override
  Future<void> revokeOthers() async => revokedOthers = true;
}
