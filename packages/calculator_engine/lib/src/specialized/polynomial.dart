import 'dart:math' as math;

import 'package:calculator_engine/src/errors.dart';
import 'package:calculator_engine/src/numeric/complex.dart';

final class PolynomialSolver {
  const PolynomialSolver();

  List<Complex> solve(List<double> input) {
    if (input.length < 2 ||
        input.length > 6 ||
        input.any((value) => !value.isFinite)) {
      throw const CalculationException(
        CalculationErrorCode.invalidEquation,
        'Polynomial coefficients must define a degree from one through five.',
      );
    }
    final coefficients = input.toList();
    while (coefficients.length > 1 && coefficients.first.abs() < 1e-15) {
      coefficients.removeAt(0);
    }
    if (coefficients.length < 2) {
      throw const CalculationException(
        CalculationErrorCode.invalidEquation,
        'The leading polynomial coefficient cannot be zero.',
      );
    }
    final degree = coefficients.length - 1;
    if (degree == 1) {
      return [Complex(-coefficients[1] / coefficients[0], 0)];
    }
    if (degree == 2) return _quadratic(coefficients);
    return _durandKerner(coefficients);
  }

  List<double> parseCoefficients(String source) {
    try {
      final values = source
          .split(RegExp(r'[,;\s]+'))
          .where((value) => value.isNotEmpty)
          .map(double.parse)
          .toList(growable: false);
      if (values.length < 2) throw const FormatException();
      return values;
    } on FormatException {
      throw const CalculationException(
        CalculationErrorCode.invalidEquation,
        'Enter polynomial coefficients from highest degree to constant.',
      );
    }
  }

  List<Complex> _quadratic(List<double> coefficients) {
    final a = coefficients[0];
    final b = coefficients[1];
    final c = coefficients[2];
    final discriminant = b * b - 4 * a * c;
    if (discriminant >= 0) {
      final root = math.sqrt(discriminant);
      final first = (-b + root) / (2 * a);
      final second = (-b - root) / (2 * a);
      return _sort([Complex(first, 0), Complex(second, 0)]);
    }
    final imaginary = math.sqrt(-discriminant) / (2 * a.abs());
    final real = -b / (2 * a);
    return _sort([Complex(real, imaginary), Complex(real, -imaginary)]);
  }

  List<Complex> _durandKerner(List<double> coefficients) {
    final degree = coefficients.length - 1;
    final leading = coefficients.first;
    final normalized = [for (final value in coefficients) value / leading];
    final radius =
        1 + normalized.skip(1).map((value) => value.abs()).reduce(math.max);
    var roots = [
      for (var index = 0; index < degree; index += 1)
        Complex(
          radius * math.cos(2 * math.pi * index / degree + 0.17),
          radius * math.sin(2 * math.pi * index / degree + 0.17),
        ),
    ];
    for (var iteration = 0; iteration < 2000; iteration += 1) {
      var maximumChange = 0.0;
      final next = <Complex>[];
      for (var index = 0; index < degree; index += 1) {
        var denominator = Complex.one;
        for (var other = 0; other < degree; other += 1) {
          if (index != other) denominator *= roots[index] - roots[other];
        }
        if (denominator.magnitude < 1e-18) {
          denominator += const Complex(1e-12, 1e-12);
        }
        final updated =
            roots[index] - _evaluate(normalized, roots[index]) / denominator;
        maximumChange =
            math.max(maximumChange, (updated - roots[index]).magnitude);
        next.add(updated);
      }
      roots = next;
      if (maximumChange < 1e-12) {
        return _sort([
          for (final root in roots)
            Complex(
              root.real.abs() < 1e-10 ? 0 : root.real,
              root.imaginary.abs() < 1e-10 ? 0 : root.imaginary,
            ),
        ]);
      }
    }
    throw const CalculationException(
      CalculationErrorCode.convergence,
      'Polynomial root iteration did not converge.',
    );
  }

  Complex _evaluate(List<double> coefficients, Complex value) {
    var result = Complex.zero;
    for (final coefficient in coefficients) {
      result = result * value + Complex(coefficient, 0);
    }
    return result;
  }

  List<Complex> _sort(List<Complex> roots) {
    roots.sort((left, right) {
      final realOrder = left.real.compareTo(right.real);
      return realOrder != 0
          ? realOrder
          : left.imaginary.compareTo(right.imaginary);
    });
    return List<Complex>.unmodifiable(roots);
  }
}
