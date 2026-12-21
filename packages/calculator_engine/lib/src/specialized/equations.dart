import 'package:calculator_engine/src/errors.dart';

final class LinearEquationSolution {
  const LinearEquationSolution(this.values);
  final List<double> values;
}

final class LinearEquationSolver {
  const LinearEquationSolver();

  LinearEquationSolution solve(
    List<List<double>> coefficients,
    List<double> constants,
  ) {
    if (coefficients.isEmpty ||
        coefficients.length > 6 ||
        coefficients.any((row) => row.length != coefficients.length) ||
        constants.length != coefficients.length ||
        coefficients.expand((row) => row).any((value) => !value.isFinite) ||
        constants.any((value) => !value.isFinite)) {
      throw const CalculationException(
        CalculationErrorCode.invalidEquation,
        'Enter a square linear system containing between one and six equations.',
      );
    }
    final size = coefficients.length;
    final augmented = [
      for (var row = 0; row < size; row += 1)
        [...coefficients[row], constants[row]],
    ];
    for (var pivot = 0; pivot < size; pivot += 1) {
      var selected = pivot;
      for (var row = pivot + 1; row < size; row += 1) {
        if (augmented[row][pivot].abs() > augmented[selected][pivot].abs()) {
          selected = row;
        }
      }
      if (augmented[selected][pivot].abs() < 1e-12) {
        throw const CalculationException(
          CalculationErrorCode.invalidEquation,
          'The equation system does not have one unique solution.',
        );
      }
      final temporary = augmented[pivot];
      augmented[pivot] = augmented[selected];
      augmented[selected] = temporary;
      final pivotValue = augmented[pivot][pivot];
      for (var column = pivot; column <= size; column += 1) {
        augmented[pivot][column] /= pivotValue;
      }
      for (var row = 0; row < size; row += 1) {
        if (row == pivot) continue;
        final factor = augmented[row][pivot];
        for (var column = pivot; column <= size; column += 1) {
          augmented[row][column] -= factor * augmented[pivot][column];
        }
      }
    }
    return LinearEquationSolution(
      List<double>.unmodifiable([
        for (var row = 0; row < size; row += 1)
          augmented[row][size].abs() < 1e-12 ? 0 : augmented[row][size],
      ]),
    );
  }

  List<List<double>> parseRows(String source) {
    try {
      final rows = source
          .split(';')
          .map(
            (row) => row
                .split(',')
                .map((value) => double.parse(value.trim()))
                .toList(growable: false),
          )
          .toList(growable: false);
      if (rows.isEmpty || rows.any((row) => row.length != rows.length + 1)) {
        throw const FormatException();
      }
      return rows;
    } on FormatException {
      throw const CalculationException(
        CalculationErrorCode.invalidEquation,
        'Enter each augmented equation as coefficients and a constant; separate equations with semicolons.',
      );
    }
  }
}
