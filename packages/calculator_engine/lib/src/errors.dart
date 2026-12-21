enum CalculationErrorCode {
  invalidExpression,
  divisionByZero,
  domain,
  overflow,
  invalidArgument,
  invalidDimensions,
  singularMatrix,
  invalidEquation,
  convergence,
  unsupported,
}

final class CalculationException implements Exception {
  const CalculationException(this.code, this.message, {this.position});

  final CalculationErrorCode code;
  final String message;
  final int? position;

  @override
  String toString() => message;
}
