import 'package:calculator_engine/src/errors.dart';
import 'package:calculator_engine/src/evaluation/formatter.dart';

final class Matrix {
  Matrix(List<List<double>> values)
      : _values = _validateAndCopy(values),
        rows = values.length,
        columns = values.isEmpty ? 0 : values.first.length;

  factory Matrix.parse(String source) {
    try {
      final rows = source
          .trim()
          .split(';')
          .map(
            (row) => row
                .split(',')
                .map((value) => double.parse(value.trim()))
                .toList(growable: false),
          )
          .toList(growable: false);
      return Matrix(rows);
    } on FormatException {
      throw const CalculationException(
        CalculationErrorCode.invalidExpression,
        'Enter matrix rows separated by semicolons and values by commas.',
      );
    }
  }

  final List<List<double>> _values;
  final int rows;
  final int columns;

  double at(int row, int column) => _values[row][column];
  List<List<double>> get values => _values
      .map((row) => List<double>.unmodifiable(row))
      .toList(growable: false);

  Matrix operator +(Matrix other) {
    _requireSameDimensions(other);
    return Matrix([
      for (var row = 0; row < rows; row += 1)
        [
          for (var column = 0; column < columns; column += 1)
            at(row, column) + other.at(row, column)
        ],
    ]);
  }

  Matrix operator -(Matrix other) {
    _requireSameDimensions(other);
    return Matrix([
      for (var row = 0; row < rows; row += 1)
        [
          for (var column = 0; column < columns; column += 1)
            at(row, column) - other.at(row, column)
        ],
    ]);
  }

  Matrix operator *(Matrix other) {
    if (columns != other.rows) {
      throw const CalculationException(
        CalculationErrorCode.invalidDimensions,
        'Matrix multiplication requires the left columns to match the right rows.',
      );
    }
    return Matrix([
      for (var row = 0; row < rows; row += 1)
        [
          for (var column = 0; column < other.columns; column += 1)
            _dot(row, other, column),
        ],
    ]);
  }

  Matrix scale(double scalar) => Matrix([
        for (final row in _values) [for (final value in row) value * scalar],
      ]);

  Matrix transpose() => Matrix([
        for (var column = 0; column < columns; column += 1)
          [for (var row = 0; row < rows; row += 1) at(row, column)],
      ]);

  double determinant() {
    _requireSquare();
    final working = values.map((row) => row.toList()).toList();
    var determinant = 1.0;
    for (var pivot = 0; pivot < rows; pivot += 1) {
      final pivotRow = _largestPivotRow(working, pivot, pivot);
      if (working[pivotRow][pivot].abs() < 1e-12) return 0;
      if (pivotRow != pivot) {
        final temporary = working[pivot];
        working[pivot] = working[pivotRow];
        working[pivotRow] = temporary;
        determinant = -determinant;
      }
      final pivotValue = working[pivot][pivot];
      determinant *= pivotValue;
      for (var row = pivot + 1; row < rows; row += 1) {
        final factor = working[row][pivot] / pivotValue;
        for (var column = pivot + 1; column < columns; column += 1) {
          working[row][column] -= factor * working[pivot][column];
        }
      }
    }
    return _normalize(determinant);
  }

  Matrix inverse() {
    _requireSquare();
    final size = rows;
    final augmented = [
      for (var row = 0; row < size; row += 1)
        [
          ..._values[row],
          for (var column = 0; column < size; column += 1)
            row == column ? 1.0 : 0.0,
        ],
    ];
    for (var pivot = 0; pivot < size; pivot += 1) {
      final pivotRow = _largestPivotRow(augmented, pivot, pivot);
      if (augmented[pivotRow][pivot].abs() < 1e-12) {
        throw const CalculationException(
          CalculationErrorCode.singularMatrix,
          'A singular matrix does not have an inverse.',
        );
      }
      final temporary = augmented[pivot];
      augmented[pivot] = augmented[pivotRow];
      augmented[pivotRow] = temporary;
      final pivotValue = augmented[pivot][pivot];
      for (var column = 0; column < size * 2; column += 1) {
        augmented[pivot][column] /= pivotValue;
      }
      for (var row = 0; row < size; row += 1) {
        if (row == pivot) continue;
        final factor = augmented[row][pivot];
        for (var column = 0; column < size * 2; column += 1) {
          augmented[row][column] -= factor * augmented[pivot][column];
        }
      }
    }
    return Matrix([
      for (var row = 0; row < size; row += 1)
        [
          for (var column = size; column < size * 2; column += 1)
            _normalize(augmented[row][column]),
        ],
    ]);
  }

  String format({int significantDigits = 10}) {
    final formatter = const ValueFormatter();
    return _values
        .map(
          (row) =>
              '[${row.map((value) => formatter.formatReal(value, significantDigits: significantDigits)).join(', ')}]',
        )
        .join('\n');
  }

  double _dot(int row, Matrix other, int column) {
    var result = 0.0;
    for (var index = 0; index < columns; index += 1) {
      result += at(row, index) * other.at(index, column);
    }
    return _normalize(result);
  }

  void _requireSameDimensions(Matrix other) {
    if (rows != other.rows || columns != other.columns) {
      throw const CalculationException(
        CalculationErrorCode.invalidDimensions,
        'Matrix addition and subtraction require equal dimensions.',
      );
    }
  }

  void _requireSquare() {
    if (rows != columns) {
      throw const CalculationException(
        CalculationErrorCode.invalidDimensions,
        'This operation requires a square matrix.',
      );
    }
  }

  static int _largestPivotRow(
    List<List<double>> values,
    int startRow,
    int column,
  ) {
    var selected = startRow;
    for (var row = startRow + 1; row < values.length; row += 1) {
      if (values[row][column].abs() > values[selected][column].abs()) {
        selected = row;
      }
    }
    return selected;
  }

  static double _normalize(double value) => value.abs() < 1e-12 ? 0 : value;

  static List<List<double>> _validateAndCopy(List<List<double>> values) {
    if (values.isEmpty ||
        values.first.isEmpty ||
        values.length > 10 ||
        values.first.length > 10) {
      throw const CalculationException(
        CalculationErrorCode.invalidDimensions,
        'Matrices must contain between 1×1 and 10×10 values.',
      );
    }
    final width = values.first.length;
    if (values.any(
        (row) => row.length != width || row.any((value) => !value.isFinite))) {
      throw const CalculationException(
        CalculationErrorCode.invalidDimensions,
        'Matrix rows must have equal length and contain finite numbers.',
      );
    }
    return values
        .map((row) => List<double>.unmodifiable(row))
        .toList(growable: false);
  }
}
