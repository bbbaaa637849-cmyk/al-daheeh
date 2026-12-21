import 'package:api_client/api_client.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:student_mobile/features/auth/domain/auth_validation.dart';
import 'package:student_mobile/features/auth/presentation/auth_controller.dart';
import 'package:student_mobile/l10n/generated/app_localizations.dart';

final class PasswordResetScreen extends ConsumerStatefulWidget {
  const PasswordResetScreen({super.key, this.initialEmail = ''});

  final String initialEmail;

  @override
  ConsumerState<PasswordResetScreen> createState() =>
      _PasswordResetScreenState();
}

final class _PasswordResetScreenState
    extends ConsumerState<PasswordResetScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _email =
      TextEditingController(text: widget.initialEmail);
  final _code = TextEditingController();
  final _password = TextEditingController();
  final _confirmation = TextEditingController();
  var _stage = 0;
  var _busy = false;
  var _obscure = true;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _code.dispose();
    _password.dispose();
    _confirmation.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (_stage == 0) {
        await ref
            .read(authRepositoryProvider)
            .requestPasswordReset(email: _email.text.trim());
        if (mounted) setState(() => _stage = 1);
      } else {
        await ref.read(authRepositoryProvider).confirmPasswordReset(
              email: _email.text.trim(),
              code: _code.text.trim(),
              password: _password.text,
              passwordConfirmation: _confirmation.text,
            );
        if (mounted) setState(() => _stage = 2);
      }
    } on Object catch (error) {
      if (mounted) {
        final l10n = AppLocalizations.of(context);
        setState(() => _error = switch (error) {
              ApiException(problem: final problem?)
                  when problem.code == 'invalid_reset_code' =>
                l10n.invalidResetCode,
              ApiException(statusCode: 503) => l10n.resetEmailUnavailable,
              _ => l10n.authenticationFailed,
            });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.resetPasswordTitle)),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: SingleChildScrollView(
              padding: const EdgeInsetsDirectional.all(24),
              child: _stage == 2
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Icon(Icons.check_circle_outline, size: 56),
                        const SizedBox(height: 16),
                        Text(l10n.resetPasswordSuccess,
                            textAlign: TextAlign.center),
                        const SizedBox(height: 24),
                        FilledButton(
                          key: const Key('resetBackToSignIn'),
                          onPressed: () => Navigator.of(context).pop(true),
                          child: Text(l10n.backToSignIn),
                        ),
                      ],
                    )
                  : Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            _stage == 0
                                ? l10n.resetPasswordIntro
                                : l10n.resetCodeSent,
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 24),
                          TextFormField(
                            key: const Key('resetEmail'),
                            controller: _email,
                            enabled: !_busy && _stage == 0,
                            keyboardType: TextInputType.emailAddress,
                            autofillHints: const [AutofillHints.email],
                            decoration:
                                InputDecoration(labelText: l10n.emailLabel),
                            validator: (value) =>
                                _issue(l10n, validateEmail(value ?? '')),
                          ),
                          if (_stage == 1) ...[
                            const SizedBox(height: 16),
                            TextFormField(
                              key: const Key('resetCode'),
                              controller: _code,
                              enabled: !_busy,
                              keyboardType: TextInputType.number,
                              autofillHints: const [AutofillHints.oneTimeCode],
                              decoration: InputDecoration(
                                  labelText: l10n.resetCodeLabel),
                              validator: (value) => RegExp(r'^[0-9]{10}$')
                                      .hasMatch(value?.trim() ?? '')
                                  ? null
                                  : l10n.resetCodeInvalidFormat,
                            ),
                            const SizedBox(height: 16),
                            TextFormField(
                              key: const Key('resetNewPassword'),
                              controller: _password,
                              enabled: !_busy,
                              obscureText: _obscure,
                              autofillHints: const [AutofillHints.newPassword],
                              decoration: InputDecoration(
                                labelText: l10n.newPasswordLabel,
                                helperText: l10n.passwordHelp,
                                suffixIcon: IconButton(
                                  tooltip: _obscure
                                      ? l10n.showPassword
                                      : l10n.hidePassword,
                                  onPressed: () =>
                                      setState(() => _obscure = !_obscure),
                                  icon: Icon(_obscure
                                      ? Icons.visibility_outlined
                                      : Icons.visibility_off_outlined),
                                ),
                              ),
                              validator: (value) => _issue(l10n,
                                  validateRegistrationPassword(value ?? '')),
                            ),
                            const SizedBox(height: 16),
                            TextFormField(
                              key: const Key('resetConfirmation'),
                              controller: _confirmation,
                              enabled: !_busy,
                              obscureText: _obscure,
                              autofillHints: const [AutofillHints.newPassword],
                              decoration: InputDecoration(
                                  labelText: l10n.confirmPasswordLabel),
                              validator: (value) => _issue(
                                l10n,
                                validatePasswordConfirmation(
                                    value ?? '', _password.text),
                              ),
                            ),
                          ],
                          if (_error case final error?) ...[
                            const SizedBox(height: 16),
                            Semantics(
                              liveRegion: true,
                              child: Text(error,
                                  style: TextStyle(
                                      color:
                                          Theme.of(context).colorScheme.error)),
                            ),
                          ],
                          const SizedBox(height: 24),
                          FilledButton(
                            key: const Key('resetSubmit'),
                            onPressed: _busy ? null : _submit,
                            child: _busy
                                ? const SizedBox.square(
                                    dimension: 20,
                                    child: CircularProgressIndicator(
                                        strokeWidth: 2))
                                : Text(_stage == 0
                                    ? l10n.sendResetCode
                                    : l10n.resetPasswordAction),
                          ),
                          if (_stage == 1)
                            TextButton(
                              key: const Key('requestAnotherResetCode'),
                              onPressed: _busy
                                  ? null
                                  : () => setState(() {
                                        _stage = 0;
                                        _code.clear();
                                        _error = null;
                                      }),
                              child: Text(l10n.requestAnotherResetCode),
                            ),
                        ],
                      ),
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

String? _issue(AppLocalizations l10n, AuthValidationIssue? issue) =>
    switch (issue) {
      null => null,
      AuthValidationIssue.required => l10n.requiredField,
      AuthValidationIssue.invalidEmail => l10n.invalidEmail,
      AuthValidationIssue.passwordTooShort => l10n.passwordTooShort,
      AuthValidationIssue.passwordTooLong => l10n.passwordTooLong,
      AuthValidationIssue.passwordWhitespace => l10n.passwordWhitespace,
      AuthValidationIssue.passwordMismatch => l10n.passwordMismatch,
      AuthValidationIssue.displayNameLength => l10n.displayNameLength,
    };
