import 'dart:convert';

import 'package:api_client/api_client.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:test/test.dart';

void main() {
  test('serializes and parses an authenticated polynomial solve', () async {
    final transport = MockClient((request) async {
      expect(request.url.path, '/api/v1/calculator/polynomials/solve');
      expect(request.headers['Authorization'], 'Bearer access-token');
      expect(
        jsonDecode(request.body),
        {
          'coefficients': ['1', '-5', '6'],
          'variable': 'x',
        },
      );
      return http.Response(
        jsonEncode({
          'variable': 'x',
          'degree': 2,
          'solutions': [
            {'exact': '2', 'real': 2, 'imaginary': 0},
            {'exact': '3', 'real': 3.0, 'imaginary': 0.0},
          ],
        }),
        200,
      );
    });
    final client = ApiClient(
      baseUri: Uri.parse('http://localhost:8000/api/v1'),
      httpClient: transport,
    )..setAccessToken('access-token');

    final result = await client.solvePolynomial(
      coefficients: ['1', '-5', '6'],
    );

    expect(result.degree, 2);
    expect(result.solutions.map((value) => value.exact), ['2', '3']);
    client.close();
  });

  test('serializes and parses an authenticated linear solve', () async {
    final transport = MockClient((request) async {
      expect(request.url.path, '/api/v1/calculator/linear-systems/solve');
      expect(
        jsonDecode(request.body),
        {
          'coefficients': [
            ['2', '1'],
            ['1', '-1'],
          ],
          'constants': ['5', '1'],
          'variables': ['x', 'y'],
        },
      );
      return http.Response(
        jsonEncode({
          'solutions': [
            {
              'variable': 'x',
              'value': {'exact': '2', 'real': 2, 'imaginary': 0},
            },
            {
              'variable': 'y',
              'value': {'exact': '1', 'real': 1, 'imaginary': 0},
            },
          ],
        }),
        200,
      );
    });
    final client = ApiClient(
      baseUri: Uri.parse('http://localhost:8000/api/v1'),
      httpClient: transport,
    )..setAccessToken('access-token');

    final result = await client.solveLinearSystem(
      coefficients: [
        ['2', '1'],
        ['1', '-1'],
      ],
      constants: ['5', '1'],
      variables: ['x', 'y'],
    );

    expect(result.solutions[0].variable, 'x');
    expect(result.solutions[0].value.real, 2);
    client.close();
  });

  test('rejects malformed symbolic values', () {
    expect(
      () => SymbolicValueDto.fromJson({
        'exact': '2',
        'real': 'not-a-number',
        'imaginary': 0,
      }),
      throwsFormatException,
    );
  });
}
