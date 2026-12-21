import 'dart:math' as math;

import 'package:calculator_engine/src/config.dart';
import 'package:calculator_engine/src/errors.dart';
import 'package:calculator_engine/src/evaluation/formatter.dart';
import 'package:calculator_engine/src/numeric/complex.dart';
import 'package:calculator_engine/src/numeric/rational.dart';
import 'package:calculator_engine/src/parser/ast.dart';
import 'package:calculator_engine/src/parser/parser.dart';
import 'package:calculator_engine/src/result.dart';
import 'package:calculator_engine/src/tokenizer/tokens.dart';

final class ScientificCalculator {
  const ScientificCalculator();

  CalculationResult evaluate(
    String expression, {
    CalculationConfig config = const CalculationConfig(),
  }) {
    final node = ExpressionParser(expression).parse();
    final value = _Evaluator(config).evaluate(node);
    return const ValueFormatter().result(value, config);
  }
}

final class _Evaluator {
  const _Evaluator(this.config);

  final CalculationConfig config;

  CalcNumber evaluate(ExpressionNode node) {
    return switch (node) {
      NumberNode() => ExactNumber(_parseFiniteDecimal(node.raw, node.position)),
      IdentifierNode() => _identifier(node),
      UnaryNode() => _unary(node),
      BinaryNode() => _binary(node),
      PostfixNode() => _postfix(node),
      CallNode() => _call(node),
    };
  }

  CalcNumber _identifier(IdentifierNode node) {
    final variable = config.variables[node.name];
    if (variable != null) return RealNumber(_finite(variable));
    return switch (node.name) {
      'pi' => const RealNumber(math.pi),
      'e' => const RealNumber(math.e),
      'phi' => const RealNumber(1.6180339887498948),
      'c' => const RealNumber(299792458),
      'g' => const RealNumber(9.80665),
      'na' => const RealNumber(6.02214076e23),
      'i' when config.allowComplex => const ComplexNumber(Complex.i),
      'i' => throw CalculationException(
          CalculationErrorCode.domain,
          'The imaginary unit is available only in complex mode.',
          position: node.position,
        ),
      _ => throw CalculationException(
          CalculationErrorCode.invalidExpression,
          'Unknown constant or variable "${node.name}".',
          position: node.position,
        ),
    };
  }

  CalcNumber _unary(UnaryNode node) {
    final value = evaluate(node.operand);
    if (node.operatorKind == TokenKind.plus) return value;
    return switch (value) {
      ExactNumber() => ExactNumber(-value.value),
      RealNumber() => RealNumber(-value.value),
      ComplexNumber() => ComplexNumber(-value.value),
    };
  }

  CalcNumber _binary(BinaryNode node) {
    final left = evaluate(node.left);
    final right = evaluate(node.right);
    return switch (node.operatorKind) {
      TokenKind.plus => _add(left, right),
      TokenKind.minus => _subtract(left, right),
      TokenKind.multiply => _multiply(left, right),
      TokenKind.divide => _divide(left, right),
      TokenKind.power => _power(left, right),
      _ => throw CalculationException(
          CalculationErrorCode.unsupported,
          'This binary operator is not implemented.',
          position: node.position,
        ),
    };
  }

  CalcNumber _postfix(PostfixNode node) {
    final value = evaluate(node.operand);
    if (node.operatorKind == TokenKind.percent) {
      return _divide(value, ExactNumber(Rational.fromInt(100)));
    }
    final integer = _requiredInteger(value, 'Factorial');
    if (integer < BigInt.zero || integer > BigInt.from(1000)) {
      throw const CalculationException(
        CalculationErrorCode.domain,
        'Factorial requires an integer from 0 through 1000.',
      );
    }
    var result = BigInt.one;
    for (var factor = BigInt.two; factor <= integer; factor += BigInt.one) {
      result *= factor;
    }
    return ExactNumber(Rational(result));
  }

  CalcNumber _call(CallNode node) {
    final arguments = node.arguments.map(evaluate).toList(growable: false);
    switch (node.name) {
      case 'sqrt':
        _arity(node, arguments, 1);
        return _sqrt(arguments[0]);
      case 'cbrt':
        _arity(node, arguments, 1);
        return _root(arguments[0], 3);
      case 'root':
        _arity(node, arguments, 2);
        return _root(
            arguments[0], _requiredSmallInteger(arguments[1], 'Root degree'));
      case 'abs':
        _arity(node, arguments, 1);
        return switch (arguments[0]) {
          ExactNumber(:final value) => ExactNumber(value.abs()),
          RealNumber(:final value) => RealNumber(value.abs()),
          ComplexNumber(:final value) => RealNumber(value.magnitude),
        };
      case 'sin':
      case 'cos':
      case 'tan':
        _arity(node, arguments, 1);
        return _trigonometric(node.name, arguments[0]);
      case 'asin':
      case 'acos':
      case 'atan':
        _arity(node, arguments, 1);
        return _inverseTrigonometric(node.name, arguments[0]);
      case 'sinh':
      case 'cosh':
      case 'tanh':
        _arity(node, arguments, 1);
        return _hyperbolic(node.name, arguments[0]);
      case 'asinh':
      case 'acosh':
      case 'atanh':
        _arity(node, arguments, 1);
        return _inverseHyperbolic(node.name, arguments[0]);
      case 'ln':
        _arity(node, arguments, 1);
        return _logarithm(arguments[0], math.e);
      case 'log':
        if (arguments.length != 1 && arguments.length != 2) {
          _invalidArguments(node, 'log accepts a value and an optional base.');
        }
        return _logarithm(
          arguments[0],
          arguments.length == 2 ? _requiredReal(arguments[1]) : 10,
        );
      case 'exp':
        _arity(node, arguments, 1);
        if (arguments[0] case ComplexNumber(:final value)) {
          return ComplexNumber(value.exp());
        }
        return RealNumber(_finite(math.exp(_requiredReal(arguments[0]))));
      case 'floor':
        _arity(node, arguments, 1);
        if (arguments[0] case ExactNumber(:final value)) {
          return ExactNumber(Rational(value.floor()));
        }
        return ExactNumber(
            Rational(BigInt.from(_requiredReal(arguments[0]).floor())));
      case 'ceil':
        _arity(node, arguments, 1);
        if (arguments[0] case ExactNumber(:final value)) {
          return ExactNumber(Rational(value.ceil()));
        }
        return ExactNumber(
            Rational(BigInt.from(_requiredReal(arguments[0]).ceil())));
      case 'ncr':
      case 'comb':
        _arity(node, arguments, 2);
        return ExactNumber(Rational(_combination(arguments[0], arguments[1])));
      case 'npr':
      case 'perm':
        _arity(node, arguments, 2);
        return ExactNumber(Rational(_permutation(arguments[0], arguments[1])));
      case 'frac':
        _arity(node, arguments, 2);
        return ExactNumber(
          Rational(
            _requiredInteger(arguments[0], 'Fraction numerator'),
            _requiredInteger(arguments[1], 'Fraction denominator'),
          ),
        );
      case 'mixed':
        _arity(node, arguments, 3);
        final whole =
            _requiredInteger(arguments[0], 'Mixed fraction whole part');
        final numerator =
            _requiredInteger(arguments[1], 'Mixed fraction numerator');
        final denominator =
            _requiredInteger(arguments[2], 'Mixed fraction denominator');
        final signedNumerator =
            whole.isNegative ? -numerator.abs() : numerator.abs();
        return ExactNumber(
            Rational(whole * denominator + signedNumerator, denominator));
      case 'rad':
        _arity(node, arguments, 1);
        return RealNumber(_finite(_requiredReal(arguments[0]) * math.pi / 180));
      case 'deg':
        _arity(node, arguments, 1);
        return RealNumber(_finite(_requiredReal(arguments[0]) * 180 / math.pi));
      case 're':
      case 'im':
      case 'arg':
      case 'conj':
        _arity(node, arguments, 1);
        final complex = arguments[0].complexValue;
        return switch (node.name) {
          're' => RealNumber(complex.real),
          'im' => RealNumber(complex.imaginary),
          'arg' => RealNumber(complex.argument),
          _ => ComplexNumber(complex.conjugate),
        };
      default:
        throw CalculationException(
          CalculationErrorCode.unsupported,
          'Function "${node.name}" is not implemented.',
          position: node.position,
        );
    }
  }

  CalcNumber _add(CalcNumber left, CalcNumber right) {
    if (left is ComplexNumber || right is ComplexNumber) {
      return ComplexNumber(left.complexValue + right.complexValue);
    }
    if (left is ExactNumber && right is ExactNumber) {
      return ExactNumber(left.value + right.value);
    }
    return RealNumber(_finite(left.realValue + right.realValue));
  }

  CalcNumber _subtract(CalcNumber left, CalcNumber right) {
    if (left is ComplexNumber || right is ComplexNumber) {
      return ComplexNumber(left.complexValue - right.complexValue);
    }
    if (left is ExactNumber && right is ExactNumber) {
      return ExactNumber(left.value - right.value);
    }
    return RealNumber(_finite(left.realValue - right.realValue));
  }

  CalcNumber _multiply(CalcNumber left, CalcNumber right) {
    if (left is ComplexNumber || right is ComplexNumber) {
      return ComplexNumber(left.complexValue * right.complexValue);
    }
    if (left is ExactNumber && right is ExactNumber) {
      return ExactNumber(left.value * right.value);
    }
    return RealNumber(_finite(left.realValue * right.realValue));
  }

  CalcNumber _divide(CalcNumber left, CalcNumber right) {
    if (right.complexValue.magnitude == 0) {
      throw const CalculationException(
        CalculationErrorCode.divisionByZero,
        'Division by zero is undefined.',
      );
    }
    if (left is ComplexNumber || right is ComplexNumber) {
      return ComplexNumber(left.complexValue / right.complexValue);
    }
    if (left is ExactNumber && right is ExactNumber) {
      return ExactNumber(left.value / right.value);
    }
    return RealNumber(_finite(left.realValue / right.realValue));
  }

  CalcNumber _power(CalcNumber base, CalcNumber exponent) {
    if (base is ComplexNumber || exponent is ComplexNumber) {
      if (!config.allowComplex) {
        throw const CalculationException(
          CalculationErrorCode.domain,
          'Complex powers require complex mode.',
        );
      }
      return ComplexNumber(base.complexValue.pow(exponent.complexValue));
    }
    if (exponent is ExactNumber && exponent.value.isInteger) {
      final exponentValue = exponent.value.numerator;
      if (exponentValue.abs() > BigInt.from(10000)) {
        throw const CalculationException(
          CalculationErrorCode.overflow,
          'The exponent is too large.',
        );
      }
      final integerExponent = exponentValue.toInt();
      if (base is ExactNumber) {
        return ExactNumber(base.value.powInt(integerExponent));
      }
      return RealNumber(
          _finite(math.pow(base.realValue, integerExponent).toDouble()));
    }
    final realBase = base.realValue;
    final realExponent = exponent.realValue;
    if (realBase < 0) {
      if (!config.allowComplex) {
        throw const CalculationException(
          CalculationErrorCode.domain,
          'A negative base with a non-integer exponent is outside the real domain.',
        );
      }
      return ComplexNumber(
        Complex(realBase, 0).pow(Complex(realExponent, 0)),
      );
    }
    return RealNumber(_finite(math.pow(realBase, realExponent).toDouble()));
  }

  CalcNumber _sqrt(CalcNumber value) {
    if (value is ComplexNumber) return ComplexNumber(value.value.sqrt());
    if (value.realValue < 0) {
      if (!config.allowComplex) {
        throw const CalculationException(
          CalculationErrorCode.domain,
          'A negative square root is outside the real domain.',
        );
      }
      return ComplexNumber(Complex(value.realValue, 0).sqrt());
    }
    if (value is ExactNumber) {
      final numerator = Rational.exactSquareRoot(value.value.numerator);
      final denominator = Rational.exactSquareRoot(value.value.denominator);
      if (numerator != null && denominator != null) {
        return ExactNumber(Rational(numerator, denominator));
      }
    }
    return RealNumber(_finite(math.sqrt(value.realValue)));
  }

  CalcNumber _root(CalcNumber value, int degree) {
    if (degree == 0 || degree.abs() > 1000) {
      throw const CalculationException(
        CalculationErrorCode.domain,
        'Root degree must be a non-zero integer with magnitude at most 1000.',
      );
    }
    if (degree < 0) {
      return _divide(ExactNumber(Rational.fromInt(1)), _root(value, -degree));
    }
    if (value.realValue < 0 && degree.isEven) {
      if (!config.allowComplex) {
        throw const CalculationException(
          CalculationErrorCode.domain,
          'An even root of a negative number is outside the real domain.',
        );
      }
      return ComplexNumber(
        Complex(value.realValue, 0).pow(Complex(1 / degree, 0)),
      );
    }
    final sign = value.realValue < 0 ? -1 : 1;
    return RealNumber(
      _finite(sign * math.pow(value.realValue.abs(), 1 / degree).toDouble()),
    );
  }

  CalcNumber _trigonometric(String name, CalcNumber value) {
    if (value is ComplexNumber) {
      return ComplexNumber(
        switch (name) {
          'sin' => value.value.sin(),
          'cos' => value.value.cos(),
          _ => value.value.tan(),
        },
      );
    }
    final radians = config.angleUnit == AngleUnit.degrees
        ? value.realValue * math.pi / 180
        : value.realValue;
    final result = switch (name) {
      'sin' => math.sin(radians),
      'cos' => math.cos(radians),
      _ => math.tan(radians),
    };
    if (name == 'tan' && math.cos(radians).abs() < 1e-14) {
      throw const CalculationException(
        CalculationErrorCode.domain,
        'Tangent is undefined at this angle.',
      );
    }
    return RealNumber(_finite(result));
  }

  CalcNumber _inverseTrigonometric(String name, CalcNumber value) {
    final input = _requiredReal(value);
    if ((name == 'asin' || name == 'acos') && (input < -1 || input > 1)) {
      throw const CalculationException(
        CalculationErrorCode.domain,
        'Inverse sine and cosine require a value from -1 through 1.',
      );
    }
    final radians = switch (name) {
      'asin' => math.asin(input),
      'acos' => math.acos(input),
      _ => math.atan(input),
    };
    return RealNumber(
      _finite(
        config.angleUnit == AngleUnit.degrees
            ? radians * 180 / math.pi
            : radians,
      ),
    );
  }

  CalcNumber _hyperbolic(String name, CalcNumber value) {
    if (value is ComplexNumber) {
      final positive = value.value.exp();
      final negative = (-value.value).exp();
      return ComplexNumber(
        switch (name) {
          'sinh' => (positive - negative) / const Complex(2, 0),
          'cosh' => (positive + negative) / const Complex(2, 0),
          _ => (positive - negative) / (positive + negative),
        },
      );
    }
    final input = value.realValue;
    final positive = math.exp(input);
    final negative = math.exp(-input);
    return RealNumber(
      _finite(
        switch (name) {
          'sinh' => (positive - negative) / 2,
          'cosh' => (positive + negative) / 2,
          _ => (positive - negative) / (positive + negative),
        },
      ),
    );
  }

  CalcNumber _inverseHyperbolic(String name, CalcNumber value) {
    final input = _requiredReal(value);
    if (name == 'acosh' && input < 1) {
      throw const CalculationException(
        CalculationErrorCode.domain,
        'Inverse hyperbolic cosine requires a value of at least 1.',
      );
    }
    if (name == 'atanh' && input.abs() >= 1) {
      throw const CalculationException(
        CalculationErrorCode.domain,
        'Inverse hyperbolic tangent requires a value between -1 and 1.',
      );
    }
    final result = switch (name) {
      'asinh' => math.log(input + math.sqrt(input * input + 1)),
      'acosh' => math.log(input + math.sqrt(input * input - 1)),
      _ => 0.5 * math.log((1 + input) / (1 - input)),
    };
    return RealNumber(_finite(result));
  }

  CalcNumber _logarithm(CalcNumber value, double base) {
    if (base <= 0 || base == 1) {
      throw const CalculationException(
        CalculationErrorCode.domain,
        'A logarithm base must be positive and cannot equal 1.',
      );
    }
    if (value is ComplexNumber || value.realValue <= 0) {
      if (!config.allowComplex) {
        throw const CalculationException(
          CalculationErrorCode.domain,
          'A real logarithm requires a positive value.',
        );
      }
      final logarithm = value.complexValue.log();
      return ComplexNumber(logarithm / Complex(math.log(base), 0));
    }
    return RealNumber(_finite(math.log(value.realValue) / math.log(base)));
  }

  BigInt _combination(CalcNumber nValue, CalcNumber rValue) {
    final n = _requiredInteger(nValue, 'Combination n');
    var r = _requiredInteger(rValue, 'Combination r');
    if (n < BigInt.zero || r < BigInt.zero || r > n || n > BigInt.from(10000)) {
      throw const CalculationException(
        CalculationErrorCode.domain,
        'Combinations require integers with 0 ≤ r ≤ n ≤ 10000.',
      );
    }
    if (r > n - r) r = n - r;
    var result = BigInt.one;
    for (var index = BigInt.one; index <= r; index += BigInt.one) {
      result = result * (n - r + index) ~/ index;
    }
    return result;
  }

  BigInt _permutation(CalcNumber nValue, CalcNumber rValue) {
    final n = _requiredInteger(nValue, 'Permutation n');
    final r = _requiredInteger(rValue, 'Permutation r');
    if (n < BigInt.zero || r < BigInt.zero || r > n || n > BigInt.from(10000)) {
      throw const CalculationException(
        CalculationErrorCode.domain,
        'Permutations require integers with 0 ≤ r ≤ n ≤ 10000.',
      );
    }
    var result = BigInt.one;
    for (var index = BigInt.zero; index < r; index += BigInt.one) {
      result *= n - index;
    }
    return result;
  }

  void _arity(CallNode node, List<CalcNumber> values, int expected) {
    if (values.length != expected) {
      _invalidArguments(node, '${node.name} requires $expected argument(s).');
    }
  }

  Never _invalidArguments(CallNode node, String message) {
    throw CalculationException(
      CalculationErrorCode.invalidArgument,
      message,
      position: node.position,
    );
  }

  BigInt _requiredInteger(CalcNumber value, String label) {
    if (value is ExactNumber && value.value.isInteger) {
      return value.value.numerator;
    }
    if (value is! ComplexNumber && Rational.closeToInteger(value.realValue)) {
      return BigInt.from(value.realValue.round());
    }
    throw CalculationException(
      CalculationErrorCode.domain,
      '$label requires an integer.',
    );
  }

  int _requiredSmallInteger(CalcNumber value, String label) {
    final integer = _requiredInteger(value, label);
    if (integer.abs() > BigInt.from(1000000)) {
      throw CalculationException(
        CalculationErrorCode.domain,
        '$label is outside the supported range.',
      );
    }
    return integer.toInt();
  }

  double _requiredReal(CalcNumber value) {
    if (value is ComplexNumber && !value.value.isReal) {
      throw const CalculationException(
        CalculationErrorCode.domain,
        'This operation requires a real value.',
      );
    }
    return value.realValue;
  }

  double _finite(double value) {
    if (!value.isFinite) {
      throw const CalculationException(
        CalculationErrorCode.overflow,
        'The result is outside the supported numeric range.',
      );
    }
    return value.abs() < 1e-15 ? 0 : value;
  }

  Rational _parseFiniteDecimal(String raw, int position) {
    final parts = raw.toLowerCase().split('e');
    final mantissa = parts[0];
    final exponent = parts.length == 2 ? int.parse(parts[1]) : 0;
    final decimalParts = mantissa.split('.');
    final fractionDigits =
        decimalParts.length == 2 ? decimalParts[1].length : 0;
    final digits = decimalParts.join();
    if (digits.length + exponent.abs() > 10000) {
      throw CalculationException(
        CalculationErrorCode.overflow,
        'The numeric literal is too large.',
        position: position,
      );
    }
    final scale = fractionDigits - exponent;
    return scale >= 0
        ? Rational(BigInt.parse(digits), BigInt.from(10).pow(scale))
        : Rational(BigInt.parse(digits) * BigInt.from(10).pow(-scale));
  }
}
