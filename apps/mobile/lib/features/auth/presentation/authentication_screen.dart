import 'package:api_client/api_client.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:student_mobile/features/auth/domain/auth_validation.dart';
import 'package:student_mobile/features/auth/presentation/auth_controller.dart';
import 'package:student_mobile/features/auth/presentation/password_reset_screen.dart';
import 'package:student_mobile/l10n/generated/app_localizations.dart';
import 'package:study_design_system/design_system.dart';

final class AuthenticationScreen extends ConsumerWidget {
  const AuthenticationScreen({super.key, this.initialTab = 0});

  final int initialTab;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final localizations = AppLocalizations.of(context);
    final sessionEnded = ref.watch(sessionEndedNoticeProvider);
    final scheme = Theme.of(context).colorScheme;
    return DefaultTabController(
      length: 2,
      initialIndex: initialTab,
      child: Scaffold(
        backgroundColor: scheme.surface,
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final compact = constraints.maxHeight < 700;
              final headerHeight = compact ? 176.0 : 226.0;
              return ColoredBox(
                color: scheme.surface,
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 620),
                    child: Stack(
                      children: [
                        Column(
                          children: [
                            _AuthenticationBrandHeader(
                              height: headerHeight,
                              compact: compact,
                            ),
                            Expanded(
                              child: ColoredBox(
                                color: scheme.surfaceContainerLowest,
                              ),
                            ),
                          ],
                        ),
                        PositionedDirectional(
                          top: headerHeight - 24,
                          start: 12,
                          end: 12,
                          bottom: 0,
                          child: Card(
                            key: const Key('authenticationFormCard'),
                            margin: EdgeInsets.zero,
                            elevation: StudyElevation.floating,
                            clipBehavior: Clip.antiAlias,
                            shape: RoundedRectangleBorder(
                              borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(StudyRadius.dialog),
                              ),
                              side: BorderSide(color: scheme.outlineVariant),
                            ),
                            child: Column(
                              children: [
                                if (sessionEnded)
                                  _SessionEndedNotice(
                                    message:
                                        localizations.sessionEndedBySecurity,
                                    onClose: () => ref
                                        .read(
                                            sessionEndedNoticeProvider.notifier)
                                        .state = false,
                                  ),
                                TabBar(
                                  key: const Key('authenticationTabs'),
                                  dividerHeight: 1,
                                  indicatorSize: TabBarIndicatorSize.tab,
                                  indicatorWeight: 3,
                                  tabs: [
                                    Tab(text: localizations.signIn),
                                    Tab(text: localizations.createAccount),
                                  ],
                                ),
                                const Expanded(
                                  child: TabBarView(
                                    children: [
                                      _LoginForm(),
                                      _RegistrationForm(),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

final class _AuthenticationBrandHeader extends StatelessWidget {
  const _AuthenticationBrandHeader({
    required this.height,
    required this.compact,
  });

  final double height;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = StudyPalette.of(context);
    return Container(
      key: const Key('authenticationBrandHeader'),
      width: double.infinity,
      height: height,
      padding: EdgeInsetsDirectional.fromSTEB(
        StudySpace.lg,
        compact ? StudySpace.sm : StudySpace.md,
        StudySpace.lg,
        32,
      ),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
          colors: [palette.info, palette.cyan, palette.turquoise],
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          ColorFiltered(
            colorFilter: const ColorFilter.mode(
              Colors.white,
              BlendMode.srcIn,
            ),
            child: Image.asset(
              'assets/branding/al-daheeh-icon-v1.png',
              key: const Key('authenticationBrandLogo'),
              width: compact ? 62 : 82,
              height: compact ? 62 : 82,
              fit: BoxFit.contain,
              semanticLabel: l10n.appTitle,
            ),
          ),
          const SizedBox(height: StudySpace.xs),
          Text(
            l10n.appTitle,
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                ),
          ),
          if (!compact) ...[
            const SizedBox(height: StudySpace.xxs),
            Text(
              l10n.authenticationTitle,
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: Colors.white.withValues(alpha: 0.9),
                    fontWeight: FontWeight.w700,
                  ),
            ),
          ],
        ],
      ),
    );
  }
}

final class _SessionEndedNotice extends StatelessWidget {
  const _SessionEndedNotice({
    required this.message,
    required this.onClose,
  });

  final String message;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) => Material(
        key: const Key('sessionEndedNotice'),
        color: Theme.of(context).colorScheme.errorContainer,
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(
            StudySpace.md,
            StudySpace.sm,
            StudySpace.xs,
            StudySpace.sm,
          ),
          child: Row(
            children: [
              const Icon(Icons.gpp_maybe_outlined),
              const SizedBox(width: StudySpace.sm),
              Expanded(child: Text(message)),
              IconButton(
                tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                onPressed: onClose,
                icon: const Icon(Icons.close),
              ),
            ],
          ),
        ),
      );
}

final class _LoginForm extends ConsumerStatefulWidget {
  const _LoginForm();

  @override
  ConsumerState<_LoginForm> createState() => _LoginFormState();
}

final class _LoginFormState extends ConsumerState<_LoginForm> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  var _submitting = false;
  var _obscurePassword = true;
  String? _error;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      await ref.read(authControllerProvider.notifier).login(
            email: _emailController.text.trim(),
            password: _passwordController.text,
          );
    } on Object catch (error) {
      if (mounted) {
        setState(() => _error = _localizedApiError(context, error));
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context);
    return SingleChildScrollView(
      padding: const EdgeInsetsDirectional.fromSTEB(20, 24, 20, 32),
      child: AutofillGroup(
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                key: const Key('loginEmail'),
                controller: _emailController,
                enabled: !_submitting,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.username],
                decoration: InputDecoration(
                  labelText: localizations.emailLabel,
                  prefixIcon: const Icon(Icons.email_outlined),
                ),
                validator: (value) => _validationMessage(
                  localizations,
                  validateEmail(value ?? ''),
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                key: const Key('loginPassword'),
                controller: _passwordController,
                enabled: !_submitting,
                obscureText: _obscurePassword,
                textInputAction: TextInputAction.done,
                autofillHints: const [AutofillHints.password],
                onFieldSubmitted: (_) => _submit(),
                decoration: InputDecoration(
                  labelText: localizations.passwordLabel,
                  prefixIcon: const Icon(Icons.lock_outline),
                  suffixIcon: IconButton(
                    tooltip: _obscurePassword
                        ? localizations.showPassword
                        : localizations.hidePassword,
                    onPressed: () => setState(
                      () => _obscurePassword = !_obscurePassword,
                    ),
                    icon: Icon(
                      _obscurePassword
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                    ),
                  ),
                ),
                validator: (value) => _validationMessage(
                  localizations,
                  validateLoginPassword(value ?? ''),
                ),
              ),
              if (_error case final error?) ...[
                const SizedBox(height: 16),
                _ErrorText(error),
              ],
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: TextButton(
                  key: const Key('forgotPassword'),
                  onPressed: _submitting
                      ? null
                      : () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => PasswordResetScreen(
                                initialEmail: _emailController.text.trim(),
                              ),
                            ),
                          ),
                  child: Text(localizations.forgotPassword),
                ),
              ),
              const SizedBox(height: 24),
              FilledButton(
                key: const Key('loginSubmit'),
                onPressed: _submitting ? null : _submit,
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                ),
                child: _submitting
                    ? const SizedBox.square(
                        dimension: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(localizations.loginAction),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

final class _RegistrationForm extends ConsumerStatefulWidget {
  const _RegistrationForm();

  @override
  ConsumerState<_RegistrationForm> createState() => _RegistrationFormState();
}

final class _RegistrationFormState extends ConsumerState<_RegistrationForm> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmationController = TextEditingController();
  var _submitting = false;
  var _obscurePassword = true;
  var _uiLocale = 'en';
  var _contentLocale = 'en';
  String? _error;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_nameController.text.isEmpty && _emailController.text.isEmpty) {
      final language = Localizations.localeOf(context).languageCode;
      _uiLocale = language == 'ar' ? 'ar' : 'en';
      _contentLocale = _uiLocale;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmationController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      await ref.read(authControllerProvider.notifier).register(
            email: _emailController.text.trim(),
            displayName: _nameController.text.trim(),
            password: _passwordController.text,
            passwordConfirmation: _confirmationController.text,
            preferredUiLocale: _uiLocale,
            preferredContentLocale: _contentLocale,
          );
    } on Object catch (error) {
      if (mounted) {
        setState(() => _error = _localizedApiError(context, error));
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context);
    return SingleChildScrollView(
      padding: const EdgeInsetsDirectional.fromSTEB(20, 24, 20, 32),
      child: AutofillGroup(
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                key: const Key('registrationName'),
                controller: _nameController,
                enabled: !_submitting,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.name],
                decoration: InputDecoration(
                  labelText: localizations.displayNameLabel,
                  prefixIcon: const Icon(Icons.person_outline),
                ),
                validator: (value) => _validationMessage(
                  localizations,
                  validateDisplayName(value ?? ''),
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                key: const Key('registrationEmail'),
                controller: _emailController,
                enabled: !_submitting,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.newUsername],
                decoration: InputDecoration(
                  labelText: localizations.emailLabel,
                  prefixIcon: const Icon(Icons.email_outlined),
                ),
                validator: (value) => _validationMessage(
                  localizations,
                  validateEmail(value ?? ''),
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                key: const Key('registrationPassword'),
                controller: _passwordController,
                enabled: !_submitting,
                obscureText: _obscurePassword,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.newPassword],
                decoration: InputDecoration(
                  labelText: localizations.passwordLabel,
                  helperText: localizations.passwordHelp,
                  prefixIcon: const Icon(Icons.lock_outline),
                  suffixIcon: IconButton(
                    tooltip: _obscurePassword
                        ? localizations.showPassword
                        : localizations.hidePassword,
                    onPressed: () => setState(
                      () => _obscurePassword = !_obscurePassword,
                    ),
                    icon: Icon(
                      _obscurePassword
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                    ),
                  ),
                ),
                validator: (value) => _validationMessage(
                  localizations,
                  validateRegistrationPassword(value ?? ''),
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                key: const Key('registrationConfirmation'),
                controller: _confirmationController,
                enabled: !_submitting,
                obscureText: _obscurePassword,
                textInputAction: TextInputAction.done,
                autofillHints: const [AutofillHints.newPassword],
                decoration: InputDecoration(
                  labelText: localizations.confirmPasswordLabel,
                  prefixIcon: const Icon(Icons.lock_reset_outlined),
                ),
                validator: (value) => _validationMessage(
                  localizations,
                  validatePasswordConfirmation(
                    value ?? '',
                    _passwordController.text,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              _LocaleField(
                key: const Key('registrationUiLocale'),
                label: localizations.uiLanguage,
                value: _uiLocale,
                enabled: !_submitting,
                onChanged: (value) => setState(() => _uiLocale = value),
              ),
              const SizedBox(height: 16),
              _LocaleField(
                key: const Key('registrationContentLocale'),
                label: localizations.contentLanguage,
                value: _contentLocale,
                enabled: !_submitting,
                onChanged: (value) => setState(() => _contentLocale = value),
              ),
              if (_error case final error?) ...[
                const SizedBox(height: 16),
                _ErrorText(error),
              ],
              const SizedBox(height: 24),
              FilledButton(
                key: const Key('registrationSubmit'),
                onPressed: _submitting ? null : _submit,
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                ),
                child: _submitting
                    ? const SizedBox.square(
                        dimension: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(localizations.createAccount),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

final class _LocaleField extends StatelessWidget {
  const _LocaleField({
    super.key,
    required this.label,
    required this.value,
    required this.enabled,
    required this.onChanged,
  });

  final String label;
  final String value;
  final bool enabled;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context);
    return DropdownButtonFormField<String>(
      initialValue: value,
      decoration: InputDecoration(labelText: label),
      items: [
        DropdownMenuItem(
            value: 'en', child: Text(localizations.englishLanguage)),
        DropdownMenuItem(
            value: 'ar', child: Text(localizations.arabicLanguage)),
      ],
      onChanged: enabled
          ? (value) {
              if (value != null) onChanged(value);
            }
          : null,
    );
  }
}

final class _ErrorText extends StatelessWidget {
  const _ErrorText(this.message);

  final String message;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: Text(
        message,
        style: TextStyle(color: Theme.of(context).colorScheme.error),
      ),
    );
  }
}

String? _validationMessage(
  AppLocalizations localizations,
  AuthValidationIssue? issue,
) {
  return switch (issue) {
    null => null,
    AuthValidationIssue.required => localizations.requiredField,
    AuthValidationIssue.invalidEmail => localizations.invalidEmail,
    AuthValidationIssue.passwordTooShort => localizations.passwordTooShort,
    AuthValidationIssue.passwordTooLong => localizations.passwordTooLong,
    AuthValidationIssue.passwordWhitespace => localizations.passwordWhitespace,
    AuthValidationIssue.passwordMismatch => localizations.passwordMismatch,
    AuthValidationIssue.displayNameLength => localizations.displayNameLength,
  };
}

String _localizedApiError(BuildContext context, Object error) {
  final localizations = AppLocalizations.of(context);
  if (error is ApiException) {
    return switch (error.problem?.code) {
      'invalid_credentials' => localizations.invalidCredentials,
      'email_already_registered' => localizations.emailAlreadyRegistered,
      _ => localizations.authenticationFailed,
    };
  }
  return localizations.authenticationFailed;
}
