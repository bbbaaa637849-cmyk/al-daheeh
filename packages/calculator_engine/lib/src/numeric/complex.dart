import 'dart:math' as math;

import 'package:calculator_engine/src/errors.dart';

final class Complex {
  const Complex(this.real, this.imaginary);

  static const zero = Complex(0, 0);
  static const one = Complex(1, 0);
  static const i = Complex(0, 1);

  final double real;
  final double imaginary;

  double get magnitude => math.sqrt(real * real + imaginary * imaginary);
  double get argument => math.atan2(imaginary, real);
  Complex get conjugate => Complex(real, -imaginary);
  bool get isReal => imaginary.abs() < 1e-12;

  Complex operator +(Complex other) =>
      Complex(real + other.real, imaginary + other.imaginary);
  Complex operator -(Complex other) =>
      Complex(real - other.real, imaginary - other.imaginary);
  Complex operator -() => Complex(-real, -imaginary);
  Complex operator *(Complex other) => Complex(
        real * other.real - imaginary * other.imaginary,
        real * other.imaginary + imaginary * other.real,
      );

  Complex operator /(Complex other) {
    final denominator =
        other.real * other.real + other.imaginary * other.imaginary;
    if (denominator == 0) {
      throw const CalculationException(
        CalculationErrorCode.divisionByZero,
        'Division by zero is undefined.',
      );
    }
    return Complex(
      (real * other.real + imaginary * other.imaginary) / denominator,
      (imaginary * other.real - real * other.imaginary) / denominator,
    );
  }

  Complex exp() {
    final scale = math.exp(real);
    return Complex(scale * math.cos(imaginary), scale * math.sin(imaginary));
  }

  Complex log() => Complex(math.log(magnitude), argument);

  Complex pow(Complex exponent) {
    if (magnitude == 0) {
      if (exponent.real > 0 && exponent.imaginary == 0) return zero;
      throw const CalculationException(
        CalculationErrorCode.domain,
        'This power of zero is undefined.',
      );
    }
    return (log() * exponent).exp();
  }

  Complex sqrt() {
    if (imaginary == 0 && real >= 0) return Complex(math.sqrt(real), 0);
    final rootMagnitude = math.sqrt(magnitude);
    final halfAngle = argument / 2;
    return Complex(
      rootMagnitude * math.cos(halfAngle),
      rootMagnitude * math.sin(halfAngle),
    );
  }

  Complex sin() => Complex(
        math.sin(real) * _cosh(imaginary),
        math.cos(real) * _sinh(imaginary),
      );
  Complex cos() => Complex(
        math.cos(real) * _cosh(imaginary),
        -math.sin(real) * _sinh(imaginary),
      );
  Complex tan() => sin() / cos();

  static double _sinh(double value) => (math.exp(value) - math.exp(-value)) / 2;
  static double _cosh(double value) => (math.exp(value) + math.exp(-value)) / 2;
}
