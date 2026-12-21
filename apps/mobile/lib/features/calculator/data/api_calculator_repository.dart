import 'package:api_client/api_client.dart';
import 'package:student_mobile/features/calculator/domain/calculator_repository.dart';

final class ApiCalculatorRepository implements CalculatorRepository {
  const ApiCalculatorRepository(this._client);

  final ApiClient _client;

  @override
  Future<List<ExactCalculatorValue>> solvePolynomial({
    required List<String> coefficients,
    required String variable,
  }) async {
    final result = await _client.solvePolynomial(
      coefficients: coefficients,
      variable: variable,
    );
    return result.solutions.map(_value).toList(growable: false);
  }

  @override
  Future<List<NamedExactCalculatorValue>> solveLinearSystem({
    required List<List<String>> coefficients,
    required List<String> constants,
    required List<String> variables,
  }) async {
    final result = await _client.solveLinearSystem(
      coefficients: coefficients,
      constants: constants,
      variables: variables,
    );
    return result.solutions
        .map(
          (item) => NamedExactCalculatorValue(
            variable: item.variable,
            value: _value(item.value),
          ),
        )
        .toList(growable: false);
  }

  ExactCalculatorValue _value(SymbolicValueDto value) {
    return ExactCalculatorValue(
      exact: value.exact,
      real: value.real,
      imaginary: value.imaginary,
    );
  }
}
