import 'dart:typed_data';

import 'package:api_client/api_client.dart';
import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:student_mobile/core/preferences/theme_mode_controller.dart';
import 'package:student_mobile/features/auth/domain/auth_validation.dart';
import 'package:student_mobile/features/auth/domain/student_profile.dart';
import 'package:student_mobile/features/auth/presentation/auth_controller.dart';
import 'package:student_mobile/features/auth/presentation/password_reset_screen.dart';
import 'package:student_mobile/features/onboarding/presentation/onboarding_controller.dart';
import 'package:student_mobile/features/sessions/presentation/manage_sessions_screen.dart';
import 'package:student_mobile/l10n/generated/app_localizations.dart';
import 'package:study_design_system/design_system.dart';

final class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key, required this.user});

  final StudentProfile user;

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

final class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  late final TextEditingController _displayNameController;
  late String _uiLocale;
  late String _contentLocale;
  var _saving = false;
  var _changingLocale = false;
  var _uploadingAvatar = false;
  Uint8List? _avatarBytes;

  @override
  void initState() {
    super.initState();
    _displayNameController =
        TextEditingController(text: widget.user.displayName);
    _uiLocale = widget.user.preferredUiLocale;
    _contentLocale = widget.user.preferredContentLocale;
    if (widget.user.avatarUpdatedAt != null) _loadAvatar();
  }

  @override
  void didUpdateWidget(ProfileScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.user != widget.user) {
      _displayNameController.text = widget.user.displayName;
      _uiLocale = widget.user.preferredUiLocale;
      _contentLocale = widget.user.preferredContentLocale;
      if (oldWidget.user.avatarUpdatedAt != widget.user.avatarUpdatedAt &&
          !_uploadingAvatar) {
        _loadAvatar();
      }
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_changingLocale) {
      _uiLocale = Localizations.localeOf(context).languageCode;
    }
  }

  @override
  void dispose() {
    _displayNameController.dispose();
    super.dispose();
  }

  Future<bool> _updateProfile({
    required String displayName,
    required String preferredUiLocale,
    required String preferredContentLocale,
  }) async {
    setState(() => _saving = true);
    try {
      await ref.read(authControllerProvider.notifier).updateProfile(
            displayName: displayName,
            preferredUiLocale: preferredUiLocale,
            preferredContentLocale: preferredContentLocale,
          );
      _displayNameController.text = displayName;
      _uiLocale = preferredUiLocale;
      _contentLocale = preferredContentLocale;
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context).profileUpdated)),
        );
      }
      return true;
    } on Object {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context).profileUpdateFailed),
          ),
        );
      }
      return false;
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _changeUiLocale(String locale) async {
    if (_changingLocale || locale == _uiLocale) return;
    final previous = _uiLocale;
    setState(() {
      _uiLocale = locale;
      _changingLocale = true;
    });
    try {
      await ref
          .read(onboardingControllerProvider.notifier)
          .selectLocale(locale);
    } on Object {
      // The server remains the source of the signed-in account preference.
    }
    final saved = await _updateProfile(
      displayName: _displayNameController.text.trim(),
      preferredUiLocale: locale,
      preferredContentLocale: _contentLocale,
    );
    if (!saved && mounted) {
      setState(() => _uiLocale = previous);
      try {
        await ref
            .read(onboardingControllerProvider.notifier)
            .selectLocale(previous);
      } on Object {
        // The next profile restore will still use the server preference.
      }
    }
    if (mounted) setState(() => _changingLocale = false);
  }

  Future<void> _openProfileEditor() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (sheetContext) => _EditProfileSheet(
        initialDisplayName: _displayNameController.text,
        initialContentLocale: _contentLocale,
        onSave: (displayName, contentLocale) async {
          final saved = await _updateProfile(
            displayName: displayName,
            preferredUiLocale: _uiLocale,
            preferredContentLocale: contentLocale,
          );
          if (saved && sheetContext.mounted) {
            Navigator.of(sheetContext).pop();
          }
          return saved;
        },
      ),
    );
  }

  Future<void> _openPasswordReset() async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => PasswordResetScreen(initialEmail: widget.user.email),
      ),
    );
    if (changed == true && mounted) {
      await ref.read(authControllerProvider.notifier).logout();
    }
  }

  Future<void> _loadAvatar() async {
    try {
      final bytes = await ref.read(authRepositoryProvider).loadAvatar();
      if (mounted) setState(() => _avatarBytes = bytes);
    } on Object {
      // The initials remain a safe fallback when the protected image cannot
      // be loaded, for example while the device is temporarily offline.
    }
  }

  Future<void> _chooseAvatar() async {
    final l10n = AppLocalizations.of(context);
    final file = await openFile(
      acceptedTypeGroups: const [
        XTypeGroup(
          label: 'Images',
          extensions: ['png', 'jpg', 'jpeg'],
          mimeTypes: ['image/png', 'image/jpeg'],
        ),
      ],
    );
    if (file == null || !mounted) return;
    final bytes = await file.readAsBytes();
    if (bytes.length > 5 * 1024 * 1024) {
      _showMessage(l10n.profilePhotoTooLarge);
      return;
    }
    final extension = file.name.split('.').last.toLowerCase();
    final contentType = switch (extension) {
      'png' => 'image/png',
      'jpg' || 'jpeg' => 'image/jpeg',
      _ => null,
    };
    if (contentType == null) {
      _showMessage(l10n.profilePhotoInvalid);
      return;
    }
    setState(() => _uploadingAvatar = true);
    try {
      await ref.read(authControllerProvider.notifier).uploadAvatar(
            filename: file.name,
            contentType: contentType,
            bytes: bytes,
          );
      if (mounted) {
        setState(() => _avatarBytes = bytes);
        _showMessage(l10n.profileUpdated);
      }
    } on ApiException catch (error) {
      if (!mounted) return;
      final code = error.problem?.code;
      _showMessage(
        code == 'upload_too_large'
            ? l10n.profilePhotoTooLarge
            : code == 'invalid_avatar'
                ? l10n.profilePhotoInvalid
                : l10n.profilePhotoUploadFailed,
      );
    } on Object {
      if (mounted) _showMessage(l10n.profilePhotoUploadFailed);
    } finally {
      if (mounted) setState(() => _uploadingAvatar = false);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  void _openSessionSecurity() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ManageSessionsScreen(userId: widget.user.id),
      ),
    );
  }

  Future<void> _confirmDeleteAccount() async {
    final l10n = AppLocalizations.of(context);
    final passwordController = TextEditingController();
    final password = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.deleteAccountAction),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l10n.deleteAccountWarning),
            const SizedBox(height: StudySpace.md),
            TextField(
              key: const Key('deleteAccountPasswordField'),
              controller: passwordController,
              obscureText: true,
              decoration: InputDecoration(labelText: l10n.passwordLabel),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            key: const Key('confirmDeleteAccountButton'),
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(dialogContext).colorScheme.error,
              foregroundColor: Theme.of(dialogContext).colorScheme.onError,
            ),
            onPressed: () {
              final value = passwordController.text;
              if (value.isNotEmpty) {
                Navigator.of(dialogContext).pop(value);
              }
            },
            child: Text(l10n.confirm),
          ),
        ],
      ),
    );
    passwordController.dispose();
    if (password == null || !mounted) return;
    setState(() => _saving = true);
    try {
      await ref.read(authControllerProvider.notifier).deleteAccount(
            currentPassword: password,
          );
    } on ApiException catch (error) {
      if (!mounted) return;
      final message = error.statusCode == 401
          ? l10n.deleteAccountWrongPassword
          : l10n.deleteAccountFailed;
      _showMessage(message);
    } on Object {
      if (mounted) _showMessage(l10n.deleteAccountFailed);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final storedThemeMode = ref.watch(themeModeProvider);

    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        title: Text(l10n.profileSettingsTitle),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: ListView(
              padding: const EdgeInsetsDirectional.only(
                bottom: StudySpace.xxl,
              ),
              children: [
                _ProfileIdentityHero(
                  user: widget.user,
                  editLabel: l10n.editProfile,
                  roleLabel: widget.user.roles
                      .map((role) =>
                          role == 'admin' ? l10n.adminRole : l10n.studentRole)
                      .join(' • '),
                  onEdit: _saving ? null : _openProfileEditor,
                  avatarBytes: _avatarBytes,
                  avatarLabel: l10n.changeProfilePhoto,
                  uploadingAvatar: _uploadingAvatar,
                  onAvatarTap: _uploadingAvatar ? null : _chooseAvatar,
                ),
                Padding(
                  padding: const EdgeInsetsDirectional.symmetric(
                    horizontal: StudySpace.lg,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _ProfileSectionTitle(
                        key: const Key('profileLanguageSection'),
                        label: l10n.languageDirection,
                      ),
                      const SizedBox(height: StudySpace.sm),
                      _LanguageSelector(
                        selectedLocale: _uiLocale,
                        enabled: !_saving && !_changingLocale,
                        englishLabel: 'English (LTR)',
                        arabicLabel: 'العربية (RTL)',
                        onSelected: _changeUiLocale,
                      ),
                      const SizedBox(height: StudySpace.xl),
                      _ProfileSectionTitle(
                        key: const Key('profileAppearanceSection'),
                        label: l10n.appearance,
                      ),
                      const SizedBox(height: StudySpace.sm),
                      _AppearanceSelector(
                        selectedMode: storedThemeMode,
                        lightLabel: l10n.lightMode,
                        darkLabel: l10n.darkMode,
                        systemLabel: l10n.systemMode,
                        onSelected: (mode) =>
                            ref.read(themeModeProvider.notifier).select(mode),
                      ),
                      const SizedBox(height: StudySpace.xl),
                      _ProfileSectionTitle(
                        key: const Key('profileSecuritySection'),
                        label: l10n.accountSecurity,
                      ),
                      const SizedBox(height: StudySpace.sm),
                      _SecurityCard(
                        passwordLabel: l10n.changePassword,
                        sessionLabel: l10n.sessionSecurity,
                        onPassword: _openPasswordReset,
                        onSession: _openSessionSecurity,
                      ),
                      const SizedBox(height: StudySpace.xl),
                      OutlinedButton.icon(
                        key: const Key('logoutButton'),
                        onPressed: _saving
                            ? null
                            : () => ref
                                .read(authControllerProvider.notifier)
                                .logout(),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Theme.of(context).colorScheme.error,
                          side: BorderSide(
                            color: Theme.of(context).colorScheme.error,
                          ),
                          minimumSize: const Size.fromHeight(54),
                        ),
                        icon: const Icon(Icons.logout),
                        label: Text(l10n.logout),
                      ),
                      const SizedBox(height: StudySpace.sm),
                      TextButton.icon(
                        key: const Key('deleteAccountButton'),
                        onPressed: _saving ? null : _confirmDeleteAccount,
                        style: TextButton.styleFrom(
                          foregroundColor: Theme.of(context).colorScheme.error,
                          minimumSize: const Size.fromHeight(48),
                        ),
                        icon: const Icon(Icons.delete_forever_outlined),
                        label: Text(l10n.deleteAccountAction),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

final class _ProfileIdentityHero extends StatelessWidget {
  const _ProfileIdentityHero({
    required this.user,
    required this.editLabel,
    required this.roleLabel,
    required this.onEdit,
    required this.avatarBytes,
    required this.avatarLabel,
    required this.uploadingAvatar,
    required this.onAvatarTap,
  });

  final StudentProfile user;
  final String editLabel;
  final String roleLabel;
  final VoidCallback? onEdit;
  final Uint8List? avatarBytes;
  final String avatarLabel;
  final bool uploadingAvatar;
  final VoidCallback? onAvatarTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = StudyPalette.of(context);
    final dark = theme.brightness == Brightness.dark;
    final initial = user.displayName.trim().isEmpty
        ? '?'
        : user.displayName.trim().characters.first.toUpperCase();
    return SizedBox(
      key: const Key('profileIdentityCard'),
      height: 228,
      child: Stack(
        alignment: AlignmentDirectional.topCenter,
        children: [
          Container(
            height: 126,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: AlignmentDirectional.centerStart,
                end: AlignmentDirectional.centerEnd,
                colors: dark
                    ? [StudyColors.darkSurface, StudyColors.darkBorder]
                    : [palette.info, palette.turquoise],
              ),
              borderRadius: const BorderRadius.vertical(
                bottom: Radius.circular(StudyRadius.dialog),
              ),
            ),
          ),
          PositionedDirectional(
            top: StudySpace.lg,
            start: StudySpace.lg,
            end: StudySpace.lg,
            child: Card(
              margin: EdgeInsets.zero,
              elevation: StudyElevation.floating,
              child: Padding(
                padding: const EdgeInsetsDirectional.all(StudySpace.md),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Semantics(
                          label: avatarLabel,
                          button: true,
                          child: Tooltip(
                            message: avatarLabel,
                            child: InkWell(
                              key: const Key('changeProfilePhotoButton'),
                              onTap: onAvatarTap,
                              customBorder: const CircleBorder(),
                              child: Stack(
                                clipBehavior: Clip.none,
                                children: [
                                  CircleAvatar(
                                    radius: 38,
                                    backgroundColor: palette.cyan,
                                    foregroundImage: avatarBytes == null
                                        ? null
                                        : MemoryImage(avatarBytes!),
                                    child: avatarBytes == null
                                        ? Text(
                                            initial,
                                            style: theme
                                                .textTheme.headlineMedium
                                                ?.copyWith(color: Colors.white),
                                          )
                                        : null,
                                  ),
                                  PositionedDirectional(
                                    end: -2,
                                    bottom: -2,
                                    child: CircleAvatar(
                                      radius: 13,
                                      backgroundColor:
                                          theme.colorScheme.primary,
                                      foregroundColor:
                                          theme.colorScheme.onPrimary,
                                      child: uploadingAvatar
                                          ? const SizedBox.square(
                                              dimension: 13,
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2,
                                              ),
                                            )
                                          : const Icon(
                                              Icons.camera_alt_outlined,
                                              size: 15,
                                            ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: StudySpace.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                user.displayName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.titleLarge,
                              ),
                              const SizedBox(height: StudySpace.xxs),
                              Text(roleLabel,
                                  style: theme.textTheme.bodyMedium),
                              Text(
                                user.email,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                textDirection: TextDirection.ltr,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: StudySpace.sm),
                    FilledButton.tonalIcon(
                      key: const Key('editProfileButton'),
                      onPressed: onEdit,
                      icon: const Icon(Icons.edit_outlined, size: 19),
                      label: Text(editLabel),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

final class _ProfileSectionTitle extends StatelessWidget {
  const _ProfileSectionTitle({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) => Text(
        label,
        style: Theme.of(context).textTheme.titleLarge,
      );
}

final class _LanguageSelector extends StatelessWidget {
  const _LanguageSelector({
    required this.selectedLocale,
    required this.enabled,
    required this.englishLabel,
    required this.arabicLabel,
    required this.onSelected,
  });

  final String selectedLocale;
  final bool enabled;
  final String englishLabel;
  final String arabicLabel;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      height: 58,
      padding: const EdgeInsetsDirectional.all(4),
      decoration: BoxDecoration(
        border: Border.all(color: scheme.outlineVariant),
        borderRadius: BorderRadius.circular(StudyRadius.dialog),
        color: scheme.surfaceContainerLow,
      ),
      child: Row(
        // Keep the visual mapping stable in both locales: English on the
        // left and Arabic on the right, matching the profile reference.
        textDirection: TextDirection.ltr,
        children: [
          Expanded(
            child: _LanguageSegment(
              key: const Key('profileLanguageEnglish'),
              label: englishLabel,
              selected: selectedLocale == 'en',
              enabled: enabled,
              onTap: () => onSelected('en'),
            ),
          ),
          Expanded(
            child: _LanguageSegment(
              key: const Key('profileLanguageArabic'),
              label: arabicLabel,
              selected: selectedLocale == 'ar',
              enabled: enabled,
              onTap: () => onSelected('ar'),
            ),
          ),
        ],
      ),
    );
  }
}

final class _LanguageSegment extends StatelessWidget {
  const _LanguageSegment({
    super.key,
    required this.label,
    required this.selected,
    required this.enabled,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: selected
            ? (dark ? StudyColors.darkNavy : scheme.secondary)
            : Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(StudyRadius.control + 8),
          side: BorderSide(
            color: selected && dark ? StudyColors.cyan : Colors.transparent,
            width: 2,
          ),
        ),
        child: InkWell(
          onTap: enabled ? onTap : null,
          borderRadius: BorderRadius.circular(StudyRadius.control + 8),
          child: Row(
            // The check stays before the label visually instead of jumping
            // across it when the whole application switches to RTL.
            textDirection: TextDirection.ltr,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (selected) ...[
                Icon(Icons.check,
                    size: 20,
                    color: dark ? StudyColors.cyan : scheme.onSecondary),
                const SizedBox(width: StudySpace.xs),
              ],
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        color: selected
                            ? (dark ? StudyColors.cyan : scheme.onSecondary)
                            : scheme.onSurface,
                      ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

final class _AppearanceSelector extends StatelessWidget {
  const _AppearanceSelector({
    required this.selectedMode,
    required this.lightLabel,
    required this.darkLabel,
    required this.systemLabel,
    required this.onSelected,
  });

  final ThemeMode selectedMode;
  final String lightLabel;
  final String darkLabel;
  final String systemLabel;
  final ValueChanged<ThemeMode> onSelected;

  @override
  Widget build(BuildContext context) => Column(children: [
        Row(children: [
          Expanded(
            child: _AppearanceCard(
              key: const Key('themeLightButton'),
              label: lightLabel,
              icon: Icons.light_mode_outlined,
              selected: selectedMode == ThemeMode.light,
              onTap: () => onSelected(ThemeMode.light),
            ),
          ),
          const SizedBox(width: StudySpace.md),
          Expanded(
            child: _AppearanceCard(
              key: const Key('themeDarkButton'),
              label: darkLabel,
              icon: Icons.dark_mode_outlined,
              selected: selectedMode == ThemeMode.dark,
              onTap: () => onSelected(ThemeMode.dark),
            ),
          ),
        ]),
        const SizedBox(height: StudySpace.sm),
        OutlinedButton.icon(
          key: const Key('themeSystemButton'),
          onPressed: () => onSelected(ThemeMode.system),
          icon: Icon(selectedMode == ThemeMode.system
              ? Icons.check_circle_rounded
              : Icons.brightness_auto_outlined),
          label: Text(systemLabel),
          style: OutlinedButton.styleFrom(
            foregroundColor: selectedMode == ThemeMode.system
                ? StudyPalette.of(context).turquoise
                : Theme.of(context).colorScheme.onSurfaceVariant,
            side: BorderSide(
                color: selectedMode == ThemeMode.system
                    ? StudyPalette.of(context).turquoise
                    : Theme.of(context).colorScheme.outlineVariant),
          ),
        ),
      ]);
}

final class _AppearanceCard extends StatelessWidget {
  const _AppearanceCard({
    super.key,
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final palette = StudyPalette.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: dark && selected
            ? StudyColors.darkNavy
            : scheme.surfaceContainerLow,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(StudyRadius.control),
          side: BorderSide(
            color: selected ? palette.turquoise : scheme.outlineVariant,
            width: selected ? 2.5 : 1,
          ),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(StudyRadius.control),
          child: SizedBox(
            height: 112,
            child: Stack(
              children: [
                Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(icon,
                          size: 35,
                          color: selected
                              ? palette.turquoise
                              : scheme.onSurfaceVariant),
                      const SizedBox(height: StudySpace.xs),
                      Text(
                        label,
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(
                                color: selected
                                    ? palette.turquoise
                                    : scheme.onSurface),
                      ),
                    ],
                  ),
                ),
                if (selected)
                  PositionedDirectional(
                    top: StudySpace.xs,
                    end: StudySpace.xs,
                    child: CircleAvatar(
                      radius: 11,
                      backgroundColor: palette.turquoise,
                      foregroundColor: StudyColors.darkNavy,
                      child: const Icon(Icons.check, size: 15),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

final class _SecurityCard extends StatelessWidget {
  const _SecurityCard({
    required this.passwordLabel,
    required this.sessionLabel,
    required this.onPassword,
    required this.onSession,
  });

  final String passwordLabel;
  final String sessionLabel;
  final VoidCallback onPassword;
  final VoidCallback onSession;

  @override
  Widget build(BuildContext context) => Card(
        margin: EdgeInsets.zero,
        elevation: StudyElevation.raised,
        child: Column(
          children: [
            ListTile(
              key: const Key('changePasswordButton'),
              leading: const Icon(Icons.key_outlined),
              title: Text(passwordLabel),
              trailing: const Icon(Icons.arrow_forward_ios, size: 17),
              onTap: onPassword,
            ),
            const Divider(indent: StudySpace.md, endIndent: StudySpace.md),
            ListTile(
              key: const Key('sessionSecurityButton'),
              leading: const Icon(Icons.devices_outlined),
              title: Text(sessionLabel),
              trailing: const Icon(Icons.arrow_forward_ios, size: 17),
              onTap: onSession,
            ),
          ],
        ),
      );
}

final class _EditProfileSheet extends StatefulWidget {
  const _EditProfileSheet({
    required this.initialDisplayName,
    required this.initialContentLocale,
    required this.onSave,
  });

  final String initialDisplayName;
  final String initialContentLocale;
  final Future<bool> Function(String displayName, String contentLocale) onSave;

  @override
  State<_EditProfileSheet> createState() => _EditProfileSheetState();
}

final class _EditProfileSheetState extends State<_EditProfileSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _displayName =
      TextEditingController(text: widget.initialDisplayName);
  late String _contentLocale = widget.initialContentLocale;
  var _busy = false;

  @override
  void dispose() {
    _displayName.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _busy = true);
    await widget.onSave(_displayName.text.trim(), _contentLocale);
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: EdgeInsetsDirectional.fromSTEB(
        StudySpace.lg,
        StudySpace.sm,
        StudySpace.lg,
        MediaQuery.viewInsetsOf(context).bottom + StudySpace.lg,
      ),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l10n.editProfile,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: StudySpace.lg),
              TextFormField(
                key: const Key('profileDisplayName'),
                controller: _displayName,
                enabled: !_busy,
                decoration: InputDecoration(labelText: l10n.displayNameLabel),
                validator: (value) {
                  final issue = validateDisplayName(value ?? '');
                  if (issue == null) return null;
                  if (issue == AuthValidationIssue.required) {
                    return l10n.requiredField;
                  }
                  return l10n.displayNameLength;
                },
              ),
              const SizedBox(height: StudySpace.md),
              _ProfileLocaleField(
                label: l10n.contentLanguage,
                value: _contentLocale,
                enabled: !_busy,
                onChanged: (value) => setState(() => _contentLocale = value),
              ),
              const SizedBox(height: StudySpace.lg),
              FilledButton.icon(
                key: const Key('saveProfileButton'),
                onPressed: _busy ? null : _save,
                icon: _busy
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.save_outlined),
                label: Text(l10n.saveProfile),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

final class _ProfileLocaleField extends StatelessWidget {
  const _ProfileLocaleField({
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
    final l10n = AppLocalizations.of(context);
    return DropdownButtonFormField<String>(
      initialValue: value,
      decoration: InputDecoration(labelText: label),
      items: [
        DropdownMenuItem(value: 'en', child: Text(l10n.englishLanguage)),
        DropdownMenuItem(value: 'ar', child: Text(l10n.arabicLanguage)),
      ],
      onChanged: enabled
          ? (value) {
              if (value != null) onChanged(value);
            }
          : null,
    );
  }
}
