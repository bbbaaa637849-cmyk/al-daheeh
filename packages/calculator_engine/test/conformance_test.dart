import 'dart:convert';
import 'dart:io';

import 'package:calculator_engine/calculator_engine.dart';
import 'package:test/test.dart';

void main() {
  final fixture = jsonDecode(
    File('../../contracts/fixtures/calculator_conformance.json')
        .readAsStringSync(),
  ) as Map<String, Object?>;

  test('polynomial roots conform to the shared cross-engine fixtures', () {
    for (final rawCase in fixture['polynomials']! as List<Object?>) {
      final testCase = rawCase! as Map<String, Object?>;
      final coefficients = (testCase['coefficients']! as List<Object?>)
          .map((value) => (value! as num).toDouble())
          .toList(growable: false);
      final expected = (testCase['real_roots']! as List<Object?>)
          .map((value) => (value! as num).toDouble())
          .toList(growable: false);

      final roots = const PolynomialSolver().solve(coefficients);

      expect(roots, hasLength(expected.length));
      for (var index = 0; index < roots.length; index += 1) {
        expect(roots[index].real, closeTo(expected[index], 1e-9));
      }
      expect(
          roots.map((root) => root.imaginary), everyElement(closeTo(0, 1e-9)));
    }
  });

  test('linear systems conform to the shared cross-engine fixtures', () {
    for (final rawCase in fixture['linear_systems']! as List<Object?>) {
      final testCase = rawCase! as Map<String, Object?>;
      final coefficients = (testCase['coefficients']! as List<Object?>)
          .map(
            (rawRow) => (rawRow! as List<Object?>)
                .map((value) => (value! as num).toDouble())
                .toList(growable: false),
          )
          .toList(growable: false);
      final constants = (testCase['constants']! as List<Object?>)
          .map((value) => (value! as num).toDouble())
          .toList(growable: false);
      final expected = (testCase['solution']! as List<Object?>)
          .map((value) => (value! as num).toDouble())
          .toList(growable: false);

      final solution = const LinearEquationSolver().solve(
        coefficients,
        constants,
      );

      expect(solution.values, hasLength(expected.length));
      for (var index = 0; index < solution.values.length; index += 1) {
        expect(solution.values[index], closeTo(expected[index], 1e-9));
      }
    }
  });
}
