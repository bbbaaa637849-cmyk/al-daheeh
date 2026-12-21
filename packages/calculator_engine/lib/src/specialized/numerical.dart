import 'dart:math' as math;

import 'package:calculator_engine/src/config.dart';
import 'package:calculator_engine/src/errors.dart';
import 'package:calculator_engine/src/evaluation/evaluator.dart';
import 'package:calculator_engine/src/result.dart';

final class NumericalCalculator {
  const NumericalCalculator({this.calculator = const ScientificCalculator()});

  final ScientificCalculator calculator;

  double derivative(
    String expression, {
    required double at,
    double? step,
    AngleUnit angleUnit = AngleUnit.radians,
  }) {
    final h = step ?? math.sqrt(2.220446049250313e-16) * math.max(1, at.abs());
    if (!h.isFinite || h <= 0) {
      throw const CalculationException(
        CalculationErrorCode.invalidArgument,
        'Derivative step must be a positive finite number.',
      );
    }
    final result = (_value(expression, at + h, angleUnit) -
            _value(expression, at - h, angleUnit)) /
        (2 * h);
    return _finite(result);
  }

  double integrate(
    String expression, {
    required double lower,
    required double upper,
    int intervals = 400,
    AngleUnit angleUnit = AngleUnit.radians,
  }) {
    if (!lower.isFinite ||
        !upper.isFinite ||
        intervals < 2 ||
        intervals > 10000 ||
        intervals.isOdd) {
      throw const CalculationException(
        CalculationErrorCode.invalidArgument,
        'Simpson integration requires finite bounds and 2–10000 even intervals.',
      );
    }
    if (lower == upper) return 0;
    final h = (upper - lower) / intervals;
    var sum = _value(expression, lower, angleUnit) +
        _value(expression, upper, angleUnit);
    for (var index = 1; index < intervals; index += 1) {
      sum += (index.isEven ? 2 : 4) *
          _value(expression, lower + index * h, angleUnit);
    }
    return _finite(sum * h / 3);
  }

  double findRoot(
    String expression, {
    required double lower,
    required double upper,
    double tolerance = 1e-10,
    int maximumIterations = 200,
    AngleUnit angleUnit = AngleUnit.radians,
  }) {
    if (!lower.isFinite ||
        !upper.isFinite ||
        lower >= upper ||
        tolerance <= 0 ||
        maximumIterations < 1 ||
        maximumIterations > 10000) {
      throw const CalculationException(
        CalculationErrorCode.invalidArgument,
        'Root finding requires ordered finite bounds and a positive tolerance.',
      );
    }
    var left = lower;
    var right = upper;
    var leftValue = _value(expression, left, angleUnit);
    final rightValue = _value(expression, right, angleUnit);
    if (leftValue == 0) return left;
    if (rightValue == 0) return right;
    if (leftValue.sign == rightValue.sign) {
      throw const CalculationException(
        CalculationErrorCode.invalidArgument,
        'The selected interval must bracket a sign-changing root.',
      );
    }
    for (var iteration = 0; iteration < maximumIterations; iteration += 1) {
      final middle = (left + right) / 2;
      final middleValue = _value(expression, middle, angleUnit);
      if (middleValue.abs() <= tolerance ||
          (right - left).abs() / 2 <= tolerance) {
        return middle;
      }
      if (middleValue.sign == leftValue.sign) {
        left = middle;
        leftValue = middleValue;
      } else {
        right = middle;
      }
    }
    throw const CalculationException(
      CalculationErrorCode.convergence,
      'Root finding did not converge within the iteration limit.',
    );
  }

  double _value(String expression, double x, AngleUnit angleUnit) {
    final result = calculator.evaluate(
      expression,
      config: CalculationConfig(
        angleUnit: angleUnit,
        displayMode: DisplayMode.decimal,
        variables: {'x': x},
      ),
    );
    if (result.value case ComplexNumber()) {
      throw const CalculationException(
        CalculationErrorCode.domain,
        'Numerical calculations require a real-valued expression.',
      );
    }
    return _finite(result.value.realValue);
  }

  double _finite(double value) {
    if (!value.isFinite) {
      throw const CalculationException(
        CalculationErrorCode.overflow,
        'The numerical result is not finite.',
      );
    }
    return value;
  }
}
