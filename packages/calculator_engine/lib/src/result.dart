import 'package:calculator_engine/src/numeric/complex.dart';
import 'package:calculator_engine/src/numeric/rational.dart';

sealed class CalcNumber {
  const CalcNumber();

  double get realValue;
  Complex get complexValue;
}

final class ExactNumber extends CalcNumber {
  const ExactNumber(this.value);
  final Rational value;

  @override
  double get realValue => value.toDouble;
  @override
  Complex get complexValue => Complex(value.toDouble, 0);
}

final class RealNumber extends CalcNumber {
  const RealNumber(this.value);
  final double value;

  @override
  double get realValue => value;
  @override
  Complex get complexValue => Complex(value, 0);
}

final class ComplexNumber extends CalcNumber {
  const ComplexNumber(this.value);
  final Complex value;

  @override
  double get realValue => value.real;
  @override
  Complex get complexValue => value;
}

final class CalculationResult {
  const CalculationResult({
    required this.value,
    required this.display,
    required this.decimalDisplay,
    required this.exactDisplay,
  });

  final CalcNumber value;
  final String display;
  final String decimalDisplay;
  final String? exactDisplay;
}
