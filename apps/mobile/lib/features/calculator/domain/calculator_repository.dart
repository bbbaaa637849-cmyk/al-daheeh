final class ExactCalculatorValue {
  const ExactCalculatorValue({
    required this.exact,
    required this.real,
    required this.imaginary,
  });

  final String exact;
  final double real;
  final double imaginary;
}

final class NamedExactCalculatorValue {
  const NamedExactCalculatorValue(
      {required this.variable, required this.value});

  final String variable;
  final ExactCalculatorValue value;
}

abstract interface class CalculatorRepository {
  Future<List<ExactCalculatorValue>> solvePolynomial({
    required List<String> coefficients,
    required String variable,
  });

  Future<List<NamedExactCalculatorValue>> solveLinearSystem({
    required List<List<String>> coefficients,
    required List<String> constants,
    required List<String> variables,
  });
}
