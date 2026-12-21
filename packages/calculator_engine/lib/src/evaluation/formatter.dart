import 'dart:math' as math;

import 'package:calculator_engine/src/config.dart';
import 'package:calculator_engine/src/numeric/complex.dart';
import 'package:calculator_engine/src/result.dart';

final class ValueFormatter {
  const ValueFormatter();

  CalculationResult result(CalcNumber value, CalculationConfig config) {
    final exact = value is ExactNumber
        ? (config.fractionDisplay == FractionDisplay.mixed
            ? value.value.toMixedString()
            : value.value.toString())
        : null;
    final decimal = switch (value) {
      ExactNumber() => _real(value.realValue, config, forceDecimal: true),
      RealNumber() => _real(value.value, config, forceDecimal: true),
      ComplexNumber() => _complex(value.value, config),
    };
    final display = switch (config.displayMode) {
      DisplayMode.decimal => decimal,
      DisplayMode.scientific => value is ComplexNumber
          ? _complex(value.value, config, scientific: true)
          : _real(value.realValue, config, scientific: true),
      DisplayMode.automatic => exact ?? decimal,
    };
    return CalculationResult(
      value: value,
      display: display,
      decimalDisplay: decimal,
      exactDisplay: exact,
    );
  }

  String formatReal(double value, {int significantDigits = 12}) => _real(
        value,
        CalculationConfig(significantDigits: significantDigits),
        forceDecimal: true,
      );

  String formatComplex(Complex value, {int significantDigits = 12}) => _complex(
        value,
        CalculationConfig(significantDigits: significantDigits),
      );

  String _complex(
    Complex value,
    CalculationConfig config, {
    bool scientific = false,
  }) {
    final real = value.real.abs() < 1e-12 ? 0.0 : value.real;
    final imaginary = value.imaginary.abs() < 1e-12 ? 0.0 : value.imaginary;
    if (imaginary == 0) {
      return _real(real, config, forceDecimal: true, scientific: scientific);
    }
    final imaginaryMagnitude = _real(
      imaginary.abs(),
      config,
      forceDecimal: true,
      scientific: scientific,
    );
    final imaginaryPart =
        imaginaryMagnitude == '1' ? 'i' : '${imaginaryMagnitude}i';
    if (real == 0) return imaginary < 0 ? '-$imaginaryPart' : imaginaryPart;
    return '${_real(real, config, forceDecimal: true, scientific: scientific)} '
        '${imaginary < 0 ? '-' : '+'} $imaginaryPart';
  }

  String _real(
    double value,
    CalculationConfig config, {
    bool forceDecimal = false,
    bool scientific = false,
  }) {
    if (!value.isFinite) return value.toString();
    final normalized = value.abs() < 1e-15 ? 0.0 : value;
    if (scientific ||
        (!forceDecimal &&
            normalized != 0 &&
            (normalized.abs() >= math.pow(10, config.significantDigits) ||
                normalized.abs() < 1e-9))) {
      return _trimScientific(
        normalized.toStringAsExponential(config.significantDigits - 1),
      );
    }
    return _trimDecimal(
        normalized.toStringAsPrecision(config.significantDigits));
  }

  String _trimDecimal(String value) {
    if (value.contains('e') || value.contains('E')) {
      return _trimScientific(value);
    }
    if (!value.contains('.')) return value;
    return value
        .replaceFirst(RegExp(r'0+$'), '')
        .replaceFirst(RegExp(r'\.$'), '');
  }

  String _trimScientific(String value) {
    final parts = value.toLowerCase().split('e');
    final mantissa = _trimDecimal(parts[0]);
    final exponent = int.parse(parts[1]);
    return '${mantissa}e$exponent';
  }
}
