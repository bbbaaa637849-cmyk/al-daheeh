import 'dart:math' as math;

import 'package:calculator_engine/calculator_engine.dart';
import 'package:test/test.dart';

void main() {
  group('matrices', () {
    test('adds, subtracts, multiplies, transposes, and calculates determinant',
        () {
      final a = Matrix.parse('1,2;3,4');
      final b = Matrix.parse('5,6;7,8');
      expect((a + b).values, [
        [6, 8],
        [10, 12]
      ]);
      expect((b - a).values, [
        [4, 4],
        [4, 4]
      ]);
      expect((a * b).values, [
        [19, 22],
        [43, 50]
      ]);
      expect(a.transpose().values, [
        [1, 3],
        [2, 4]
      ]);
      expect(a.determinant(), closeTo(-2, 1e-12));
    });

    test('calculates inverses and detects invalid matrices', () {
      final inverse = Matrix.parse('4,7;2,6').inverse();
      expect(inverse.at(0, 0), closeTo(0.6, 1e-12));
      expect(inverse.at(0, 1), closeTo(-0.7, 1e-12));
      expect(inverse.at(1, 0), closeTo(-0.2, 1e-12));
      expect(inverse.at(1, 1), closeTo(0.4, 1e-12));
      expect(
        () => Matrix.parse('1,2;2,4').inverse(),
        throwsA(
          isA<CalculationException>().having(
            (error) => error.code,
            'code',
            CalculationErrorCode.singularMatrix,
          ),
        ),
      );
      expect(() => Matrix.parse('1,2;3'), throwsA(isA<CalculationException>()));
      expect(
        () => Matrix.parse('1,2,3;4,5,6').determinant(),
        throwsA(isA<CalculationException>()),
      );
      expect(
        () => Matrix.parse('1,2') * Matrix.parse('1,2'),
        throwsA(isA<CalculationException>()),
      );
    });
  });

  group('vectors', () {
    test('supports 2D/3D arithmetic, dot, cross, and magnitude', () {
      final a = MathVector.parse('1,2,3');
      final b = MathVector.parse('4,5,6');
      expect((a + b).values, [5, 7, 9]);
      expect(a.dot(b), 32);
      expect(a.cross(b).values, [-3, 6, -3]);
      expect(MathVector.parse('3,4').magnitude, 5);
    });

    test('rejects invalid vector dimensions', () {
      expect(() => MathVector.parse('1'), throwsA(isA<CalculationException>()));
      expect(
        () => MathVector.parse('1,2').cross(MathVector.parse('3,4')),
        throwsA(isA<CalculationException>()),
      );
      expect(
        () => MathVector.parse('1,2') + MathVector.parse('1,2,3'),
        throwsA(isA<CalculationException>()),
      );
    });
  });

  group('statistics', () {
    const statistics = StatisticsEngine();

    test('calculates one-variable descriptive statistics', () {
      final result = statistics.oneVariable([1, 2, 3, 4]);
      expect(result.count, 4);
      expect(result.sum, 10);
      expect(result.mean, 2.5);
      expect(result.median, 2.5);
      expect(result.populationVariance, closeTo(1.25, 1e-12));
      expect(result.sampleVariance, closeTo(5 / 3, 1e-12));
      expect(result.minimum, 1);
      expect(result.maximum, 4);
    });

    test('calculates linear regression and validates datasets', () {
      final result = statistics.linearRegression([1, 2, 3], [3, 5, 7]);
      expect(result.slope, closeTo(2, 1e-12));
      expect(result.intercept, closeTo(1, 1e-12));
      expect(result.correlation, closeTo(1, 1e-12));
      expect(result.predict(4), closeTo(9, 1e-12));
      expect(
        () => statistics.linearRegression([1, 2], [1]),
        throwsA(isA<CalculationException>()),
      );
      expect(
        () => statistics.linearRegression([1, 1], [2, 3]),
        throwsA(isA<CalculationException>()),
      );
    });
  });

  group('equations and polynomials', () {
    test('solves bounded linear systems and rejects non-unique systems', () {
      final solution = const LinearEquationSolver().solve(
        [
          [2, 1],
          [1, -1]
        ],
        [5, 1],
      );
      expect(solution.values[0], closeTo(2, 1e-12));
      expect(solution.values[1], closeTo(1, 1e-12));
      expect(
        () => const LinearEquationSolver().solve(
          [
            [1, 2],
            [2, 4]
          ],
          [3, 6],
        ),
        throwsA(
          isA<CalculationException>().having(
            (error) => error.code,
            'code',
            CalculationErrorCode.invalidEquation,
          ),
        ),
      );
    });

    test('solves real and complex polynomial roots through degree five', () {
      const solver = PolynomialSolver();
      final quadratic = solver.solve([1, -5, 6]);
      expect(quadratic.map((root) => root.real), [2, 3]);
      final complex = solver.solve([1, 0, 1]);
      expect(complex[0].real, closeTo(0, 1e-12));
      expect(complex[0].imaginary.abs(), closeTo(1, 1e-12));
      final cubic = solver.solve([1, -6, 11, -6]);
      expect(
          cubic.map((root) => root.real),
          everyElement(
              anyOf(closeTo(1, 1e-8), closeTo(2, 1e-8), closeTo(3, 1e-8))));
      expect(
        () => solver.solve([0, 0]),
        throwsA(isA<CalculationException>()),
      );
    });
  });

  group('numerical calculations', () {
    const numerical = NumericalCalculator();

    test('calculates derivatives, Simpson integrals, and bracketed roots', () {
      expect(numerical.derivative('x^2', at: 3), closeTo(6, 1e-6));
      expect(
        numerical.integrate('sin(x)', lower: 0, upper: math.pi),
        closeTo(2, 1e-9),
      );
      expect(
        numerical.findRoot('x^2-2', lower: 1, upper: 2),
        closeTo(math.sqrt(2), 1e-9),
      );
    });

    test('validates numerical intervals and convergence assumptions', () {
      expect(
        () => numerical.integrate('x', lower: 0, upper: 1, intervals: 3),
        throwsA(isA<CalculationException>()),
      );
      expect(
        () => numerical.findRoot('x^2+1', lower: -1, upper: 1),
        throwsA(isA<CalculationException>()),
      );
      expect(
        () => numerical.derivative('sqrt(x)', at: -1),
        throwsA(isA<CalculationException>()),
      );
    });
  });

  test('capability registry exposes only implemented modes', () {
    const registry = CalculatorCapabilityRegistry();
    for (final mode in CalculatorMode.values) {
      expect(registry.supportsMode(mode), isTrue);
    }
    expect(CalculatorCapabilityRegistry.capabilities, hasLength(10));
  });
}
