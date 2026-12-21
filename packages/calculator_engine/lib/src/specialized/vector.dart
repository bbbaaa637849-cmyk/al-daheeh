import 'dart:math' as math;

import 'package:calculator_engine/src/errors.dart';
import 'package:calculator_engine/src/evaluation/formatter.dart';

final class MathVector {
  MathVector(List<double> values) : values = _validate(values);

  factory MathVector.parse(String source) {
    try {
      return MathVector(
        source.split(',').map((value) => double.parse(value.trim())).toList(),
      );
    } on FormatException {
      throw const CalculationException(
        CalculationErrorCode.invalidExpression,
        'Enter vector components separated by commas.',
      );
    }
  }

  final List<double> values;
  int get dimension => values.length;
  double get magnitude => math.sqrt(dot(this));

  MathVector operator +(MathVector other) {
    _requireSameDimension(other);
    return MathVector([
      for (var index = 0; index < dimension; index += 1)
        values[index] + other.values[index],
    ]);
  }

  MathVector operator -(MathVector other) {
    _requireSameDimension(other);
    return MathVector([
      for (var index = 0; index < dimension; index += 1)
        values[index] - other.values[index],
    ]);
  }

  double dot(MathVector other) {
    _requireSameDimension(other);
    var sum = 0.0;
    for (var index = 0; index < dimension; index += 1) {
      sum += values[index] * other.values[index];
    }
    return sum.abs() < 1e-12 ? 0 : sum;
  }

  MathVector cross(MathVector other) {
    if (dimension != 3 || other.dimension != 3) {
      throw const CalculationException(
        CalculationErrorCode.invalidDimensions,
        'The cross product is defined here only for 3D vectors.',
      );
    }
    return MathVector([
      values[1] * other.values[2] - values[2] * other.values[1],
      values[2] * other.values[0] - values[0] * other.values[2],
      values[0] * other.values[1] - values[1] * other.values[0],
    ]);
  }

  String format({int significantDigits = 10}) {
    final formatter = const ValueFormatter();
    return '⟨${values.map((value) => formatter.formatReal(value, significantDigits: significantDigits)).join(', ')}⟩';
  }

  void _requireSameDimension(MathVector other) {
    if (dimension != other.dimension) {
      throw const CalculationException(
        CalculationErrorCode.invalidDimensions,
        'Vector operations require equal dimensions.',
      );
    }
  }

  static List<double> _validate(List<double> values) {
    if ((values.length != 2 && values.length != 3) ||
        values.any((value) => !value.isFinite)) {
      throw const CalculationException(
        CalculationErrorCode.invalidDimensions,
        'Vectors must contain exactly two or three finite components.',
      );
    }
    return List<double>.unmodifiable(values);
  }
}
