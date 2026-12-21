enum CalculatorMode {
  basic,
  scientific,
  fractions,
  complex,
  statistics,
  equations,
  polynomial,
  matrices,
  vectors,
  numerical,
}

final class CalculatorCapability {
  const CalculatorCapability({
    required this.id,
    required this.mode,
    required this.functions,
  });

  final String id;
  final CalculatorMode mode;
  final Set<String> functions;
}

final class CalculatorCapabilityRegistry {
  const CalculatorCapabilityRegistry();

  static const capabilities = <CalculatorCapability>[
    CalculatorCapability(
      id: 'basic-expression',
      mode: CalculatorMode.basic,
      functions: {'+', '-', '*', '/', '%', '^', 'parentheses'},
    ),
    CalculatorCapability(
      id: 'scientific-expression',
      mode: CalculatorMode.scientific,
      functions: {
        'sqrt',
        'cbrt',
        'root',
        'sin',
        'cos',
        'tan',
        'asin',
        'acos',
        'atan',
        'sinh',
        'cosh',
        'tanh',
        'asinh',
        'acosh',
        'atanh',
        'log',
        'ln',
        'factorial',
        'ncr',
        'npr',
        'pi',
        'e',
        'phi',
        'c',
        'g',
        'na',
      },
    ),
    CalculatorCapability(
      id: 'exact-fractions',
      mode: CalculatorMode.fractions,
      functions: {'frac', 'mixed', 'decimal-conversion'},
    ),
    CalculatorCapability(
      id: 'complex-arithmetic',
      mode: CalculatorMode.complex,
      functions: {
        'i',
        '+',
        '-',
        '*',
        '/',
        '^',
        'sqrt',
        're',
        'im',
        'arg',
        'conj'
      },
    ),
    CalculatorCapability(
      id: 'one-variable-and-regression',
      mode: CalculatorMode.statistics,
      functions: {
        'mean',
        'median',
        'variance',
        'standard-deviation',
        'linear-regression'
      },
    ),
    CalculatorCapability(
      id: 'linear-systems',
      mode: CalculatorMode.equations,
      functions: {'linear-system-1-to-6'},
    ),
    CalculatorCapability(
      id: 'polynomial-roots',
      mode: CalculatorMode.polynomial,
      functions: {'degree-1-to-5', 'real-roots', 'complex-roots'},
    ),
    CalculatorCapability(
      id: 'matrix-operations',
      mode: CalculatorMode.matrices,
      functions: {
        'add',
        'subtract',
        'multiply',
        'determinant',
        'inverse',
        'transpose'
      },
    ),
    CalculatorCapability(
      id: 'vector-operations',
      mode: CalculatorMode.vectors,
      functions: {'add', 'subtract', 'dot', 'cross-3d', 'magnitude'},
    ),
    CalculatorCapability(
      id: 'numerical-methods',
      mode: CalculatorMode.numerical,
      functions: {'derivative', 'simpson-integral', 'bisection-root'},
    ),
  ];

  bool supportsMode(CalculatorMode mode) =>
      capabilities.any((capability) => capability.mode == mode);
}
