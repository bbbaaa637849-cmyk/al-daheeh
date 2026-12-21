import 'dart:math' as math;

import 'package:calculator_engine/calculator_engine.dart';
import 'package:test/test.dart';

void main() {
  const calculator = ScientificCalculator();

  test('formatter preserves complete scientific exponents', () {
    const formatter = ValueFormatter();

    expect(formatter.formatReal(1.2e10, significantDigits: 10), '1.2e10');
    expect(formatter.formatReal(1.2e-10, significantDigits: 10), '1.2e-10');
  });

  group('parser and exact arithmetic', () {
    test(
        'honors precedence, parentheses, right-associative powers, and unary minus',
        () {
      expect(calculator.evaluate('2+3*4').display, '14');
      expect(calculator.evaluate('(2+3)*4').display, '20');
      expect(calculator.evaluate('2^3^2').display, '512');
      expect(calculator.evaluate('-2^2').display, '-4');
      expect(calculator.evaluate('(-2)^2').display, '4');
    });

    test('supports implicit multiplication and Arabic-Indic digits', () {
      expect(calculator.evaluate('2pi').value.realValue,
          closeTo(2 * math.pi, 1e-12));
      expect(calculator.evaluate('2(3+4)').display, '14');
      expect(calculator.evaluate('١٢+۳').display, '15');
    });

    test('keeps finite decimals and fractions exact', () {
      expect(calculator.evaluate('0.1+0.2').exactDisplay, '3/10');
      expect(calculator.evaluate('frac(1,3)+frac(1,6)').exactDisplay, '1/2');
      expect(calculator.evaluate('mixed(2,1,3)').exactDisplay, '7/3');
      expect(
        calculator
            .evaluate(
              'mixed(2,1,3)',
              config: const CalculationConfig(
                fractionDisplay: FractionDisplay.mixed,
              ),
            )
            .display,
        '2 1/3',
      );
      expect(calculator.evaluate('1e-3+2e-3').exactDisplay, '3/1000');
    });

    test('supports percentage, factorial, combinations, and permutations', () {
      expect(calculator.evaluate('200*10%').display, '20');
      expect(calculator.evaluate('6!').display, '720');
      expect(calculator.evaluate('ncr(10,3)').display, '120');
      expect(calculator.evaluate('npr(10,3)').display, '720');
    });
  });

  group('scientific functions', () {
    test('evaluates exact and approximate roots and powers', () {
      expect(calculator.evaluate('sqrt(frac(9,16))').display, '3/4');
      expect(
          calculator.evaluate('cbrt(-8)').value.realValue, closeTo(-2, 1e-12));
      expect(
          calculator.evaluate('root(32,5)').value.realValue, closeTo(2, 1e-12));
      expect(calculator.evaluate('2^-3').display, '1/8');
    });

    test('uses explicit degree and radian configurations', () {
      expect(
          calculator.evaluate('sin(30)').value.realValue, closeTo(0.5, 1e-12));
      expect(
          calculator.evaluate('cos(180)').value.realValue, closeTo(-1, 1e-12));
      expect(
          calculator.evaluate('asin(0.5)').value.realValue, closeTo(30, 1e-10));
      expect(
        calculator
            .evaluate(
              'sin(pi/2)',
              config: const CalculationConfig(angleUnit: AngleUnit.radians),
            )
            .value
            .realValue,
        closeTo(1, 1e-12),
      );
      expect(calculator.evaluate('rad(180)').value.realValue,
          closeTo(math.pi, 1e-12));
      expect(
          calculator.evaluate('deg(pi)').value.realValue, closeTo(180, 1e-10));
    });

    test('supports logarithmic and hyperbolic functions', () {
      expect(
          calculator.evaluate('log(1000)').value.realValue, closeTo(3, 1e-12));
      expect(
          calculator.evaluate('log(8,2)').value.realValue, closeTo(3, 1e-12));
      expect(calculator.evaluate('ln(e)').value.realValue, closeTo(1, 1e-12));
      expect(calculator.evaluate('sinh(0)').value.realValue, 0);
      expect(calculator.evaluate('cosh(0)').value.realValue, 1);
      expect(calculator.evaluate('asinh(0)').value.realValue, 0);
      expect(calculator.evaluate('atanh(0.5)').value.realValue,
          closeTo(0.549306144334, 1e-12));
    });

    test('provides reviewed constants', () {
      expect(calculator.evaluate('c').display, '299792458');
      expect(calculator.evaluate('g').value.realValue, closeTo(9.80665, 1e-12));
      expect(calculator.evaluate('phi').value.realValue,
          closeTo(1.61803398875, 1e-12));
    });
  });

  group('complex domain', () {
    const complex = CalculationConfig(allowComplex: true);

    test('performs complex arithmetic and powers', () {
      final sum = calculator.evaluate('(2+3i)+(4-5i)', config: complex);
      expect(sum.value.complexValue.real, closeTo(6, 1e-12));
      expect(sum.value.complexValue.imaginary, closeTo(-2, 1e-12));
      final product = calculator.evaluate('(1+i)*(1-i)', config: complex);
      expect(product.value.complexValue.real, closeTo(2, 1e-12));
      expect(product.value.complexValue.imaginary, closeTo(0, 1e-12));
      final power = calculator.evaluate('i^2', config: complex);
      expect(power.value.complexValue.real, closeTo(-1, 1e-12));
    });

    test('handles negative square roots only in complex mode', () {
      expect(
        () => calculator.evaluate('sqrt(-9)'),
        throwsA(
          isA<CalculationException>().having(
            (error) => error.code,
            'code',
            CalculationErrorCode.domain,
          ),
        ),
      );
      final result = calculator.evaluate('sqrt(-9)', config: complex);
      expect(result.value.complexValue.real, closeTo(0, 1e-12));
      expect(result.value.complexValue.imaginary, closeTo(3, 1e-12));
      expect(result.display, '3i');
    });

    test('supports complex projections and conjugation', () {
      expect(
          calculator.evaluate('re(2+3i)', config: complex).value.realValue, 2);
      expect(
          calculator.evaluate('im(2+3i)', config: complex).value.realValue, 3);
      expect(
          calculator.evaluate('conj(2+3i)', config: complex).display, '2 - 3i');
    });
  });

  group('validated errors', () {
    test('rejects division by zero and invalid expressions', () {
      expect(
        () => calculator.evaluate('1/0'),
        throwsA(
          isA<CalculationException>().having(
            (error) => error.code,
            'code',
            CalculationErrorCode.divisionByZero,
          ),
        ),
      );
      expect(
        () => calculator.evaluate('2+*3'),
        throwsA(isA<CalculationException>()),
      );
      expect(
        () => calculator.evaluate('unknown(2)'),
        throwsA(
          isA<CalculationException>().having(
            (error) => error.code,
            'code',
            CalculationErrorCode.unsupported,
          ),
        ),
      );
    });

    test('rejects invalid domains and combinatorics', () {
      expect(() => calculator.evaluate('tan(90)'),
          throwsA(isA<CalculationException>()));
      expect(() => calculator.evaluate('log(-1)'),
          throwsA(isA<CalculationException>()));
      expect(() => calculator.evaluate('ncr(3,4)'),
          throwsA(isA<CalculationException>()));
      expect(() => calculator.evaluate('frac(1,0)'),
          throwsA(isA<CalculationException>()));
    });
  });

  test('rational identities remain exact across a table of values', () {
    for (var numerator = -20; numerator <= 20; numerator += 1) {
      for (var denominator = 1; denominator <= 12; denominator += 1) {
        final value =
            Rational(BigInt.from(numerator), BigInt.from(denominator));
        expect(value + -value, Rational(BigInt.zero));
        if (numerator != 0) {
          expect(value / value, Rational(BigInt.one));
        }
      }
    }
  });
}
