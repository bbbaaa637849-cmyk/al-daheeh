import 'authentication.dart';

final class AdminAuthenticationResult {
  const AdminAuthenticationResult({
    required this.user,
    required this.accessToken,
    required this.tokenType,
    required this.expiresIn,
  });

  factory AdminAuthenticationResult.fromJson(Map<String, Object?> json) {
    final rawUser = json['user'];
    if (rawUser is! Map<String, Object?>) {
      throw const FormatException('Expected "user" to be a JSON object.');
    }
    return AdminAuthenticationResult(
      user: AuthenticatedUser.fromJson(rawUser),
      accessToken: _requiredString(json, 'access_token'),
      tokenType: _requiredString(json, 'token_type'),
      expiresIn: _requiredInt(json, 'expires_in'),
    );
  }

  final AuthenticatedUser user;
  final String accessToken;
  final String tokenType;
  final int expiresIn;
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
