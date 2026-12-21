import 'dart:math' as math;

import 'package:calculator_engine/src/errors.dart';

final class Rational implements Comparable<Rational> {
  factory Rational(BigInt numerator, [BigInt? denominator]) {
    final resolvedDenominator = denominator ?? BigInt.one;
    if (resolvedDenominator == BigInt.zero) {
      throw const CalculationException(
        CalculationErrorCode.divisionByZero,
        'A fraction denominator cannot be zero.',
      );
    }
    if (numerator == BigInt.zero) return Rational._(BigInt.zero, BigInt.one);
    final sign = resolvedDenominator.isNegative ? -BigInt.one : BigInt.one;
    final divisor = numerator.gcd(resolvedDenominator);
    return Rational._(
      numerator ~/ divisor * sign,
      resolvedDenominator.abs() ~/ divisor,
    );
  }

  const Rational._(this.numerator, this.denominator);

  factory Rational.fromInt(int value) => Rational(BigInt.from(value));

  final BigInt numerator;
  final BigInt denominator;

  bool get isInteger => denominator == BigInt.one;
  bool get isNegative => numerator.isNegative;
  double get toDouble => numerator.toDouble() / denominator.toDouble();

  Rational operator +(Rational other) => Rational(
        numerator * other.denominator + other.numerator * denominator,
        denominator * other.denominator,
      );

  Rational operator -(Rational other) => Rational(
        numerator * other.denominator - other.numerator * denominator,
        denominator * other.denominator,
      );

  Rational operator -() => Rational(-numerator, denominator);

  Rational operator *(Rational other) => Rational(
        numerator * other.numerator,
        denominator * other.denominator,
      );

  Rational operator /(Rational other) {
    if (other.numerator == BigInt.zero) {
      throw const CalculationException(
        CalculationErrorCode.divisionByZero,
        'Division by zero is undefined.',
      );
    }
    return Rational(
      numerator * other.denominator,
      denominator * other.numerator,
    );
  }

  Rational powInt(int exponent) {
    if (exponent == 0) return Rational(BigInt.one);
    if (exponent < 0) {
      if (numerator == BigInt.zero) {
        throw const CalculationException(
          CalculationErrorCode.divisionByZero,
          'Zero cannot be raised to a negative power.',
        );
      }
      return Rational(
        denominator.pow(-exponent),
        numerator.pow(-exponent),
      );
    }
    return Rational(numerator.pow(exponent), denominator.pow(exponent));
  }

  Rational abs() => isNegative ? -this : this;

  BigInt floor() =>
      numerator ~/ denominator -
      (isNegative && numerator.remainder(denominator) != BigInt.zero
          ? BigInt.one
          : BigInt.zero);

  BigInt ceil() =>
      numerator ~/ denominator +
      (!isNegative && numerator.remainder(denominator) != BigInt.zero
          ? BigInt.one
          : BigInt.zero);

  @override
  int compareTo(Rational other) =>
      (numerator * other.denominator).compareTo(other.numerator * denominator);

  @override
  bool operator ==(Object other) =>
      other is Rational &&
      numerator == other.numerator &&
      denominator == other.denominator;

  @override
  int get hashCode => Object.hash(numerator, denominator);

  @override
  String toString() => isInteger ? '$numerator' : '$numerator/$denominator';

  String toMixedString() {
    if (isInteger) return '$numerator';
    final whole = numerator ~/ denominator;
    final remainder = numerator.abs().remainder(denominator);
    if (whole == BigInt.zero) return toString();
    return '$whole $remainder/$denominator';
  }

  static BigInt? exactSquareRoot(BigInt value) {
    if (value.isNegative) return null;
    if (value < BigInt.two) return value;
    var estimate = BigInt.one << ((value.bitLength + 1) ~/ 2);
    while (true) {
      final next = (estimate + value ~/ estimate) >> 1;
      if (next >= estimate) {
        return estimate * estimate == value ? estimate : null;
      }
      estimate = next;
    }
  }

  static bool closeToInteger(double value, {double tolerance = 1e-12}) =>
      (value - value.round()).abs() <= tolerance * math.max(1, value.abs());
}
