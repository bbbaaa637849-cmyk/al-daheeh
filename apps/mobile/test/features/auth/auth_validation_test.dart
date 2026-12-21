import 'package:flutter_test/flutter_test.dart';
import 'package:student_mobile/features/auth/domain/auth_validation.dart';

void main() {
  test('email validation rejects malformed input', () {
    expect(validateEmail('student@example.com'), isNull);
    expect(validateEmail('not-an-email'), AuthValidationIssue.invalidEmail);
    expect(validateEmail(''), AuthValidationIssue.required);
  });

  test('registration password validation matches backend boundaries', () {
    expect(
      validateRegistrationPassword('short'),
      AuthValidationIssue.passwordTooShort,
    );
    expect(
      validateRegistrationPassword(' leading whitespace password'),
      AuthValidationIssue.passwordWhitespace,
    );
    expect(validateRegistrationPassword('long enough password'), isNull);
  });

  test('confirmation and display name validation reject invalid values', () {
    expect(
      validatePasswordConfirmation('different', 'long enough password'),
      AuthValidationIssue.passwordMismatch,
    );
    expect(validateDisplayName('A'), AuthValidationIssue.displayNameLength);
    expect(validateDisplayName('Student Name'), isNull);
  });
}
