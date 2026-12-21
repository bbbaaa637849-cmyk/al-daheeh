import 'api_problem.dart';

final class ApiException implements Exception {
  const ApiException._({
    required this.message,
    this.statusCode,
    this.problem,
    this.cause,
  });

  factory ApiException.response({
    required int statusCode,
    ApiProblem? problem,
  }) {
    return ApiException._(
      message: problem?.detail ?? 'The server rejected the request.',
      statusCode: statusCode,
      problem: problem,
    );
  }

  factory ApiException.network(String message, Object cause) {
    return ApiException._(message: message, cause: cause);
  }

  final String message;
  final int? statusCode;
  final ApiProblem? problem;
  final Object? cause;

  @override
  String toString() => 'ApiException: $message';
}
