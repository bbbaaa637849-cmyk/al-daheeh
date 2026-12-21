final class ApiProblem {
  const ApiProblem({
    required this.type,
    required this.title,
    required this.status,
    required this.code,
    required this.detail,
    required this.requestId,
  });

  factory ApiProblem.fromJson(Map<String, Object?> json) {
    return ApiProblem(
      type: _requiredString(json, 'type'),
      title: _requiredString(json, 'title'),
      status: _requiredInt(json, 'status'),
      code: _requiredString(json, 'code'),
      detail: _requiredString(json, 'detail'),
      requestId: _requiredString(json, 'request_id'),
    );
  }

  final String type;
  final String title;
  final int status;
  final String code;
  final String detail;
  final String requestId;
}

String _requiredString(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is! String) {
    throw FormatException('Expected "$key" to be a string.');
  }
  return value;
}

int _requiredInt(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is! int) {
    throw FormatException('Expected "$key" to be an integer.');
  }
  return value;
}
