import 'dart:math' as math;

import 'package:calculator_engine/src/errors.dart';

final class OneVariableStatistics {
  const OneVariableStatistics({
    required this.count,
    required this.sum,
    required this.mean,
    required this.median,
    required this.populationVariance,
    required this.populationStandardDeviation,
    required this.sampleVariance,
    required this.sampleStandardDeviation,
    required this.minimum,
    required this.maximum,
  });

  final int count;
  final double sum;
  final double mean;
  final double median;
  final double populationVariance;
  final double populationStandardDeviation;
  final double? sampleVariance;
  final double? sampleStandardDeviation;
  final double minimum;
  final double maximum;
}

final class LinearRegression {
  const LinearRegression({
    required this.slope,
    required this.intercept,
    required this.correlation,
  });

  final double slope;
  final double intercept;
  final double correlation;

  double predict(double x) => slope * x + intercept;
}

final class StatisticsEngine {
  const StatisticsEngine();

  OneVariableStatistics oneVariable(List<double> input) {
    final values = _values(input, minimumCount: 1);
    final sorted = values.toList()..sort();
    final count = values.length;
    final sum = _compensatedSum(values);
    final mean = sum / count;
    final squaredDeviations = _compensatedSum([
      for (final value in values) (value - mean) * (value - mean),
    ]);
    final populationVariance = squaredDeviations / count;
    final sampleVariance = count > 1 ? squaredDeviations / (count - 1) : null;
    final middle = count ~/ 2;
    final median = count.isOdd
        ? sorted[middle]
        : (sorted[middle - 1] + sorted[middle]) / 2;
    return OneVariableStatistics(
      count: count,
      sum: sum,
      mean: mean,
      median: median,
      populationVariance: populationVariance,
      populationStandardDeviation: math.sqrt(populationVariance),
      sampleVariance: sampleVariance,
      sampleStandardDeviation:
          sampleVariance == null ? null : math.sqrt(sampleVariance),
      minimum: sorted.first,
      maximum: sorted.last,
    );
  }

  LinearRegression linearRegression(List<double> xInput, List<double> yInput) {
    final x = _values(xInput, minimumCount: 2);
    final y = _values(yInput, minimumCount: 2);
    if (x.length != y.length) {
      throw const CalculationException(
        CalculationErrorCode.invalidDimensions,
        'Regression requires the same number of x and y values.',
      );
    }
    final xMean = _compensatedSum(x) / x.length;
    final yMean = _compensatedSum(y) / y.length;
    var covariance = 0.0;
    var xVariance = 0.0;
    var yVariance = 0.0;
    for (var index = 0; index < x.length; index += 1) {
      final xDelta = x[index] - xMean;
      final yDelta = y[index] - yMean;
      covariance += xDelta * yDelta;
      xVariance += xDelta * xDelta;
      yVariance += yDelta * yDelta;
    }
    if (xVariance == 0 || yVariance == 0) {
      throw const CalculationException(
        CalculationErrorCode.domain,
        'Regression requires variation in both datasets.',
      );
    }
    final slope = covariance / xVariance;
    return LinearRegression(
      slope: slope,
      intercept: yMean - slope * xMean,
      correlation: covariance / math.sqrt(xVariance * yVariance),
    );
  }

  List<double> parseDataset(String source) {
    try {
      return _values(
        source
            .split(RegExp(r'[,;\s]+'))
            .where((value) => value.isNotEmpty)
            .map(double.parse)
            .toList(),
        minimumCount: 1,
      );
    } on FormatException {
      throw const CalculationException(
        CalculationErrorCode.invalidExpression,
        'Enter finite numbers separated by commas or spaces.',
      );
    }
  }

  List<double> _values(List<double> input, {required int minimumCount}) {
    if (input.length < minimumCount ||
        input.length > 10000 ||
        input.any((value) => !value.isFinite)) {
      throw CalculationException(
        CalculationErrorCode.invalidArgument,
        'Statistics require between $minimumCount and 10000 finite values.',
      );
    }
    return List<double>.unmodifiable(input);
  }

  double _compensatedSum(List<double> values) {
    var sum = 0.0;
    var compensation = 0.0;
    for (final value in values) {
      final adjusted = value - compensation;
      final next = sum + adjusted;
      compensation = (next - sum) - adjusted;
      sum = next;
    }
    return sum;
  }
}
