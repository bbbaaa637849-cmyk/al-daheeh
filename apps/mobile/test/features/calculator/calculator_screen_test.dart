import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:student_mobile/features/calculator/domain/calculator_repository.dart';
import 'package:student_mobile/features/calculator/presentation/calculator_providers.dart';
import 'package:student_mobile/features/calculator/presentation/calculator_screen.dart';
import 'package:student_mobile/l10n/generated/app_localizations.dart';

void main() {
  testWidgets('evaluates local expressions and records session history',
      (tester) async {
    await _pump(tester);

    await tester.enterText(
      find.byKey(const Key('calculatorExpressionField')),
      '2+3*4',
    );
    await tester.tap(find.byKey(const Key('calculatorEvaluate')));
    await tester.pump();

    expect(find.text('14'), findsOneWidget);
    await tester.tap(find.byKey(const Key('calculatorHistoryButton')));
    await tester.pumpAndSettle();
    expect(find.text('2+3*4'), findsAtLeastNWidgets(1));
    expect(find.text('History is kept only for this open app session.'),
        findsOneWidget);
  });

  testWidgets('shows a localized division by zero error', (tester) async {
    await _pump(tester);
    await tester.enterText(
      find.byKey(const Key('calculatorExpressionField')),
      '1/0',
    );

    await tester.tap(find.byKey(const Key('calculatorEvaluate')));
    await tester.pump();

    expect(find.text('Division by zero is undefined.'), findsOneWidget);
  });

  testWidgets('physical keypad, shift, alpha, clear and answer keys are real',
      (tester) async {
    await _pump(tester);

    expect(find.byKey(const Key('physicalCalculatorBody')), findsOneWidget);
    expect(find.byKey(const Key('calculatorLcdDisplay')), findsOneWidget);
    expect(find.byKey(const Key('calculatorShiftKey')), findsOneWidget);
    expect(find.byKey(const Key('calculatorAlphaKey')), findsOneWidget);
    expect(find.byKey(const Key('calculatorKey-sin(')), findsOneWidget);

    await tester.tap(find.byKey(const Key('calculatorShiftKey')));
    await tester.pump();
    expect(find.byKey(const Key('calculatorKey-asin(')), findsOneWidget);
    await tester.tap(find.byKey(const Key('calculatorKey-asin(')));
    await tester.pump();
    expect(
      tester
          .widget<TextField>(
            find.byKey(const Key('calculatorExpressionField')),
          )
          .controller!
          .text,
      'asin(',
    );

    await tester.tap(find.byKey(const Key('calculatorKey-AC')));
    await tester.tap(find.byKey(const Key('calculatorKey-7')));
    await tester.tap(find.byKey(const Key('calculatorKey-+')));
    await tester.tap(find.byKey(const Key('calculatorKey-8')));
    await tester.tap(find.byKey(const Key('calculatorEvaluate')));
    await tester.pump();
    expect(find.text('15'), findsOneWidget);

    await tester.tap(find.byKey(const Key('calculatorKey-AC')));
    await tester.tap(find.byKey(const Key('calculatorKey-Ans')));
    await tester.tap(find.byKey(const Key('calculatorKey-×')));
    await tester.tap(find.byKey(const Key('calculatorKey-2')));
    await tester.tap(find.byKey(const Key('calculatorEvaluate')));
    await tester.pump();
    expect(find.text('30'), findsOneWidget);

    await tester.tap(find.byKey(const Key('calculatorAlphaKey')));
    await tester.pump();
    expect(find.byKey(const Key('calculatorKey-pi')), findsOneWidget);
  });

  testWidgets('matrix mode performs real matrix addition', (tester) async {
    await _pump(tester);
    await _chooseMode(tester, 'Matrices');

    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), '1,2;3,4');
    await tester.enterText(fields.at(1), '5,6;7,8');
    await tester.tap(find.byKey(const Key('matrixCalculate')));
    await tester.pump();

    expect(find.text('[6, 8]\n[10, 12]'), findsOneWidget);
  });

  testWidgets('polynomial mode uses the typed exact solver repository',
      (tester) async {
    await _pump(tester);
    await _chooseMode(tester, 'Polynomials');
    await tester.enterText(
      find.byKey(const Key('polynomialCoefficientsField')),
      '1, -5, 6',
    );

    await tester.tap(find.byKey(const Key('polynomialSolve')));
    await tester.pumpAndSettle();

    expect(find.text('x1 = 2\nx2 = 3'), findsOneWidget);
  });

  testWidgets('calculator honors Arabic right-to-left layout', (tester) async {
    await _pump(tester, locale: const Locale('ar'));

    expect(find.text('الآلة الحاسبة'), findsOneWidget);
    final directionality = tester.widget<Directionality>(
      find.byType(Directionality).first,
    );
    expect(directionality.textDirection, TextDirection.rtl);
  });

  testWidgets('physical scientific calculator keeps its visual baseline',
      (tester) async {
    await _pump(tester);
    await tester.runAsync(
      () => precacheImage(
        const AssetImage('assets/branding/al-daheeh-icon-v1.png'),
        tester.element(find.byType(CalculatorScreen)),
      ),
    );
    await tester.pumpAndSettle();

    await expectLater(
      find.byKey(const Key('physicalCalculatorBody')),
      matchesGoldenFile('goldens/physical_scientific_calculator.png'),
    );
  });
}

Future<void> _pump(WidgetTester tester, {Locale locale = const Locale('en')}) {
  tester.view.physicalSize = const Size(430, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  return tester.pumpWidget(
    ProviderScope(
      overrides: [
        calculatorRepositoryProvider.overrideWithValue(
          const _FakeCalculatorRepository(),
        ),
      ],
      child: MaterialApp(
        locale: locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        home: const CalculatorScreen(),
      ),
    ),
  );
}

Future<void> _chooseMode(WidgetTester tester, String label) async {
  await tester.tap(find.byKey(const Key('calculatorModeSelector')));
  await tester.pumpAndSettle();
  await tester.tap(find.text(label).last);
  await tester.pumpAndSettle();
}

final class _FakeCalculatorRepository implements CalculatorRepository {
  const _FakeCalculatorRepository();

  @override
  Future<List<NamedExactCalculatorValue>> solveLinearSystem({
    required List<List<String>> coefficients,
    required List<String> constants,
    required List<String> variables,
  }) async {
    return const [
      NamedExactCalculatorValue(
        variable: 'x',
        value: ExactCalculatorValue(exact: '2', real: 2, imaginary: 0),
      ),
      NamedExactCalculatorValue(
        variable: 'y',
        value: ExactCalculatorValue(exact: '1', real: 1, imaginary: 0),
      ),
    ];
  }

  @override
  Future<List<ExactCalculatorValue>> solvePolynomial({
    required List<String> coefficients,
    required String variable,
  }) async {
    expect(coefficients, ['1', '-5', '6']);
    expect(variable, 'x');
    return const [
      ExactCalculatorValue(exact: '2', real: 2, imaginary: 0),
      ExactCalculatorValue(exact: '3', real: 3, imaginary: 0),
    ];
  }
}
