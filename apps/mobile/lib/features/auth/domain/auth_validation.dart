enum AuthValidationIssue {
  required,
  invalidEmail,
  passwordTooShort,
  passwordTooLong,
  passwordWhitespace,
  passwordMismatch,
  displayNameLength,
}

final _emailPattern = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

AuthValidationIssue? validateEmail(String value) {
  final normalized = value.trim();
  if (normalized.isEmpty) return AuthValidationIssue.required;
  if (normalized.length > 320 || !_emailPattern.hasMatch(normalized)) {
    return AuthValidationIssue.invalidEmail;
  }
  return null;
}

AuthValidationIssue? validateLoginPassword(String value) {
  if (value.isEmpty) return AuthValidationIssue.required;
  if (value.length > 128) return AuthValidationIssue.passwordTooLong;
  return null;
}

AuthValidationIssue? validateRegistrationPassword(String value) {
  if (value.isEmpty) return AuthValidationIssue.required;
  if (value.length < 12) return AuthValidationIssue.passwordTooShort;
  if (value.length > 128) return AuthValidationIssue.passwordTooLong;
  if (value.trim() != value) return AuthValidationIssue.passwordWhitespace;
  return null;
}

AuthValidationIssue? validatePasswordConfirmation(
  String value,
  String password,
) {
  if (value.isEmpty) return AuthValidationIssue.required;
  if (value != password) return AuthValidationIssue.passwordMismatch;
  return null;
}

AuthValidationIssue? validateDisplayName(String value) {
  final normalized = value.trim().replaceAll(RegExp(r'\s+'), ' ');
  if (normalized.isEmpty) return AuthValidationIssue.required;
  if (normalized.length < 2 || normalized.length > 120) {
    return AuthValidationIssue.displayNameLength;
  }
  return null;
}
