import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:student_mobile/core/config/app_config.dart';
import 'package:student_mobile/features/health/domain/health_repository.dart';
import 'package:student_mobile/features/health/domain/service_health.dart';
import 'package:student_mobile/features/health/presentation/health_controller.dart';
import 'package:student_mobile/features/health/presentation/health_screen.dart';
import 'package:student_mobile/l10n/generated/app_localizations.dart';

void main() {
  final config = AppConfig(
    apiBaseUri:
        Uri(scheme: 'http', host: 'localhost', port: 8000, path: '/api/v1'),
  );

  testWidgets('Phase 1 health shell still shows the real service result',
      (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appConfigProvider.overrideWithValue(config),
          healthRepositoryProvider
              .overrideWithValue(const _HealthyRepository()),
        ],
        child: _localizedHealthApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Connected'), findsOneWidget);
    expect(find.text('Student Learning API, version 0.1.0'), findsOneWidget);
    expect(find.text('http://localhost:8000/api/v1'), findsOneWidget);
  });

  testWidgets('Phase 1 health shell renders Arabic right-to-left',
      (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appConfigProvider.overrideWithValue(config),
          healthRepositoryProvider
              .overrideWithValue(const _HealthyRepository()),
        ],
        child: _localizedHealthApp(locale: const Locale('ar')),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('متصل'), findsOneWidget);
    final directionality = tester.widget<Directionality>(
      find.byType(Directionality).first,
    );
    expect(directionality.textDirection, TextDirection.rtl);
  });

  testWidgets('Phase 1 shell keeps honest unavailable and retry states',
      (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appConfigProvider.overrideWithValue(config),
          healthRepositoryProvider
              .overrideWithValue(const _FailingRepository()),
        ],
        child: _localizedHealthApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Unavailable'), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);
  });
}

Widget _localizedHealthApp({Locale? locale}) {
  return MaterialApp(
    locale: locale,
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    home: const HealthScreen(),
  );
}

final class _HealthyRepository implements HealthRepository {
  const _HealthyRepository();

  @override
  Future<ServiceHealth> checkLiveness() async {
    return const ServiceHealth(
      service: 'Student Learning API',
      version: '0.1.0',
    );
  }
}

final class _FailingRepository implements HealthRepository {
  const _FailingRepository();

  @override
  Future<ServiceHealth> checkLiveness() async {
    throw StateError('Backend unavailable');
  }
}
