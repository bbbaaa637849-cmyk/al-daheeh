import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:student_mobile/features/notifications/presentation/notification_center_screen.dart';
import 'package:student_mobile/features/sessions/domain/session_entities.dart';
import 'package:student_mobile/features/sessions/presentation/session_controller.dart';
import 'package:student_mobile/l10n/generated/app_localizations.dart';
import 'package:study_design_system/design_system.dart';

final class ManageSessionsScreen extends ConsumerStatefulWidget {
  const ManageSessionsScreen({super.key, required this.userId});

  final String userId;

  @override
  ConsumerState<ManageSessionsScreen> createState() =>
      _ManageSessionsScreenState();
}

final class _ManageSessionsScreenState
    extends ConsumerState<ManageSessionsScreen> {
  var _busy = false;
  OverlayEntry? _toast;
  Timer? _toastTimer;

  @override
  void dispose() {
    _toastTimer?.cancel();
    _toast?.remove();
    _toast?.dispose();
    super.dispose();
  }

  Future<bool> _confirm(String title, String message) async =>
      await showDialog<bool>(
        context: context,
        builder: (_) => _RevokeDialog(title: title, message: message),
      ) ??
      false;

  Future<void> _revoke(StudentSession session) async {
    if (_busy || session.isCurrent) return;
    final l10n = AppLocalizations.of(context);
    if (!await _confirm(
          l10n.endSessionQuestion(session.deviceName),
          l10n.endSessionExplanation,
        ) ||
        !mounted) {
      return;
    }
    setState(() => _busy = true);
    try {
      await ref.read(sessionControllerProvider.notifier).revoke(session.id);
      if (mounted) _showSuccess(l10n.sessionRevoked);
    } on Object {
      if (mounted) _showFailure();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _revokeOthers() async {
    if (_busy) return;
    final l10n = AppLocalizations.of(context);
    if (!await _confirm(
          l10n.endOtherSessionsQuestion,
          l10n.endOtherSessionsExplanation,
        ) ||
        !mounted) {
      return;
    }
    setState(() => _busy = true);
    try {
      await ref.read(sessionControllerProvider.notifier).revokeOthers();
      if (mounted) _showSuccess(l10n.otherSessionsRevoked);
    } on Object {
      if (mounted) _showFailure();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _showSuccess(String message) {
    _hideToast();
    _toast = OverlayEntry(
      builder: (overlayContext) {
        final palette = StudyPalette.of(overlayContext);
        final dark = Theme.of(overlayContext).brightness == Brightness.dark;
        return Positioned(
          top: MediaQuery.paddingOf(overlayContext).top + StudySpace.sm,
          left: StudySpace.lg,
          right: StudySpace.lg,
          child: Center(
            child: Material(
              color: dark ? StudyColors.darkSurface : palette.softTurquoise,
              elevation: StudyElevation.floating,
              borderRadius: BorderRadius.circular(StudyRadius.dialog),
              child: Container(
                padding: const EdgeInsetsDirectional.symmetric(
                  horizontal: StudySpace.lg,
                  vertical: StudySpace.sm,
                ),
                decoration: BoxDecoration(
                  border: Border.all(color: palette.turquoise),
                  borderRadius: BorderRadius.circular(StudyRadius.dialog),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.check_circle, color: palette.turquoise),
                    const SizedBox(width: StudySpace.xs),
                    Flexible(child: Text(message)),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
    Overlay.of(context).insert(_toast!);
    _toastTimer = Timer(const Duration(seconds: 3), _hideToast);
  }

  void _hideToast() {
    _toastTimer?.cancel();
    _toast?.remove();
    _toast?.dispose();
    _toast = null;
  }

  void _showFailure() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(AppLocalizations.of(context).sessionActionFailed)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final sessions = ref.watch(sessionControllerProvider);
    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        title: Text(l10n.manageSessionsTitle),
        actions: [
          IconButton(
            tooltip: l10n.notificationsTitle,
            icon: const Icon(Icons.notifications_outlined),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => NotificationCenterScreen(userId: widget.userId),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: sessions.when(
              loading: () => const _LoadingSessions(),
              error: (error, stackTrace) => StudyStateView(
                icon: Icons.devices_other_outlined,
                title: l10n.sessionsLoadFailed,
                actionLabel: l10n.retry,
                onAction: () => ref.invalidate(sessionControllerProvider),
              ),
              data: (page) {
                StudentSession? current;
                final others = <StudentSession>[];
                for (final session in page.items) {
                  if (session.isCurrent) {
                    current = session;
                  } else {
                    others.add(session);
                  }
                }
                return Column(
                  children: [
                    Expanded(
                      child: RefreshIndicator(
                        onRefresh: () =>
                            ref.refresh(sessionControllerProvider.future),
                        child: ListView(
                          padding: const EdgeInsetsDirectional.fromSTEB(
                            StudySpace.md,
                            StudySpace.md,
                            StudySpace.md,
                            StudySpace.lg,
                          ),
                          children: [
                            _SecurityNotice(text: l10n.sessionsSecurityNotice),
                            const SizedBox(height: StudySpace.xl),
                            if (current != null) ...[
                              _SectionTitle(text: l10n.currentDeviceSection),
                              const SizedBox(height: StudySpace.sm),
                              _SessionCard(session: current),
                              const SizedBox(height: StudySpace.xl),
                            ],
                            _SectionTitle(
                              text: l10n.otherDevicesCount(others.length),
                            ),
                            const SizedBox(height: StudySpace.sm),
                            if (others.isEmpty)
                              _EmptySessions(text: l10n.onlyCurrentSession)
                            else
                              for (final session in others) ...[
                                _SessionCard(
                                  session: session,
                                  busy: _busy,
                                  onRevoke: () => _revoke(session),
                                ),
                                const SizedBox(height: StudySpace.sm),
                              ],
                          ],
                        ),
                      ),
                    ),
                    if (others.isNotEmpty)
                      Padding(
                        padding: const EdgeInsetsDirectional.fromSTEB(
                          StudySpace.md,
                          StudySpace.sm,
                          StudySpace.md,
                          StudySpace.md,
                        ),
                        child: _DangerButton(
                          key: const Key('revokeOtherSessionsButton'),
                          label: l10n.revokeOtherSessions,
                          fullWidth: true,
                          onPressed: _busy ? null : _revokeOthers,
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

final class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) =>
      Text(text, style: Theme.of(context).textTheme.titleLarge);
}

final class _SecurityNotice extends StatelessWidget {
  const _SecurityNotice({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    final palette = StudyPalette.of(context);
    return Container(
      padding: const EdgeInsetsDirectional.all(StudySpace.md),
      decoration: BoxDecoration(
        color: palette.softBlue,
        borderRadius: BorderRadius.circular(StudyRadius.control),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.shield_outlined, color: palette.info),
          const SizedBox(width: StudySpace.sm),
          Expanded(child: Text(text)),
        ],
      ),
    );
  }
}

final class _LoadingSessions extends StatelessWidget {
  const _LoadingSessions();

  @override
  Widget build(BuildContext context) => ListView(
        padding: const EdgeInsetsDirectional.all(StudySpace.md),
        children: const [
          _SkeletonCard(height: 84),
          SizedBox(height: StudySpace.xl),
          _SkeletonCard(height: 136, current: true),
          SizedBox(height: StudySpace.xl),
          _SkeletonCard(height: 112),
          SizedBox(height: StudySpace.sm),
          _SkeletonCard(height: 112),
        ],
      );
}

final class _SkeletonCard extends StatelessWidget {
  const _SkeletonCard({required this.height, this.current = false});
  final double height;
  final bool current;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      key: Key(current ? 'currentSessionSkeleton' : 'sessionSkeleton'),
      height: height,
      padding: const EdgeInsetsDirectional.all(StudySpace.md),
      decoration: BoxDecoration(
        color: Theme.of(context).cardTheme.color,
        border: Border.all(
          color: current
              ? StudyPalette.of(context).turquoise
              : scheme.outlineVariant,
          width: current ? 2 : 1,
        ),
        borderRadius: BorderRadius.circular(StudyRadius.control),
      ),
      child: Row(
        children: [
          CircleAvatar(backgroundColor: scheme.surfaceContainerHigh),
          const SizedBox(width: StudySpace.md),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: const [
                _SkeletonLine(width: 180),
                SizedBox(height: StudySpace.sm),
                _SkeletonLine(width: 110),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

final class _SkeletonLine extends StatelessWidget {
  const _SkeletonLine({required this.width});
  final double width;

  @override
  Widget build(BuildContext context) => Container(
        width: width,
        height: 12,
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surfaceContainerHigh,
          borderRadius: BorderRadius.circular(StudyRadius.control),
        ),
      );
}

final class _EmptySessions extends StatelessWidget {
  const _EmptySessions({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsetsDirectional.all(StudySpace.lg),
      decoration: BoxDecoration(
        color: Theme.of(context).cardTheme.color,
        border: Border.all(color: scheme.outlineVariant),
        borderRadius: BorderRadius.circular(StudyRadius.control),
      ),
      child: Column(
        children: [
          Icon(Icons.devices_other_outlined, color: scheme.onSurfaceVariant),
          const SizedBox(height: StudySpace.sm),
          Text(text, textAlign: TextAlign.center),
        ],
      ),
    );
  }
}

final class _SessionCard extends StatelessWidget {
  const _SessionCard({this.busy = false, this.onRevoke, required this.session});
  final StudentSession session;
  final bool busy;
  final VoidCallback? onRevoke;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final palette = StudyPalette.of(context);
    final dark = theme.brightness == Brightness.dark;
    final location = session.approxLocation?.trim();
    final inlineAction = !session.isCurrent &&
        MediaQuery.sizeOf(context).width >= 380 &&
        MediaQuery.textScalerOf(context).scale(1) <= 1.2;
    return Container(
      key: Key('session-${session.id}'),
      padding: const EdgeInsetsDirectional.all(StudySpace.md),
      decoration: BoxDecoration(
        color: theme.cardTheme.color,
        borderRadius: BorderRadius.circular(StudyRadius.control),
        border: Border.all(
          color: session.isCurrent
              ? StudyColors.turquoise
              : scheme.outlineVariant.withValues(alpha: dark ? 0.5 : 0.8),
          width: session.isCurrent ? 2 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: session.isCurrent && dark
                ? StudyColors.turquoise.withValues(alpha: 0.24)
                : scheme.shadow.withValues(alpha: dark ? 0.10 : 0.12),
            blurRadius: session.isCurrent ? 16 : 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: session.isCurrent
                      ? palette.softTurquoise
                      : scheme.surfaceContainerHigh,
                  borderRadius: BorderRadius.circular(StudyRadius.control),
                ),
                child: Icon(
                  _deviceIcon(session),
                  color: session.isCurrent
                      ? palette.turquoise
                      : scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(width: StudySpace.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      session.deviceName,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium,
                    ),
                    const SizedBox(height: StudySpace.xxs),
                    Text(
                      _systemLabel(session),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    if (location != null && location.isNotEmpty)
                      Text(
                        location,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    if (!session.isCurrent)
                      Text(
                        _relativeTime(context, session.lastActiveAt),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                  ],
                ),
              ),
              if (inlineAction) ...[
                const SizedBox(width: StudySpace.xs),
                Padding(
                  padding: const EdgeInsetsDirectional.only(top: StudySpace.md),
                  child: SizedBox(
                    width: 120,
                    child: _DangerButton(
                      label: l10n.revokeSession,
                      onPressed: busy ? null : onRevoke,
                    ),
                  ),
                ),
              ],
            ],
          ),
          if (session.isCurrent || !inlineAction) ...[
            const SizedBox(height: StudySpace.sm),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: session.isCurrent
                  ? Container(
                      padding: const EdgeInsetsDirectional.symmetric(
                        horizontal: StudySpace.sm,
                        vertical: StudySpace.xxs,
                      ),
                      decoration: BoxDecoration(
                        color: palette.softTurquoise,
                        borderRadius: BorderRadius.circular(StudyRadius.dialog),
                      ),
                      child: Text(
                        l10n.currentDeviceActive,
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: dark
                              ? scheme.onSurface
                              : StudyColors.sessionLightCurrentLabel,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    )
                  : _DangerButton(
                      label: l10n.revokeSession,
                      onPressed: busy ? null : onRevoke,
                    ),
            ),
          ],
        ],
      ),
    );
  }

  IconData _deviceIcon(StudentSession session) {
    final name = session.deviceName.toLowerCase();
    if (name.contains('ipad') || name.contains('tablet')) {
      return Icons.tablet_android_outlined;
    }
    return switch (session.platform) {
      'android' => Icons.phone_android_outlined,
      'ios' => Icons.phone_iphone_outlined,
      'windows' || 'macos' || 'linux' || 'web' => Icons.laptop_outlined,
      _ => Icons.devices_other_outlined,
    };
  }

  String _platformLabel(String platform) => switch (platform) {
        'android' => 'Android',
        'ios' => 'iOS',
        'windows' => 'Windows',
        'macos' => 'macOS',
        'linux' => 'Linux',
        'web' => 'Web',
        _ => platform,
      };

  String _systemLabel(StudentSession session) {
    final version = session.osVersion.trim();
    if (version.isEmpty) return _platformLabel(session.platform);
    if (RegExp(r'^\d').hasMatch(version)) {
      return '${_platformLabel(session.platform)} $version';
    }
    return version;
  }

  String _relativeTime(BuildContext context, DateTime value) {
    final l10n = AppLocalizations.of(context);
    final elapsed = DateTime.now().toUtc().difference(value.toUtc());
    if (elapsed.inMinutes < 1) return l10n.sessionLastActiveNow;
    if (elapsed.inHours < 1) {
      return l10n.sessionLastActiveMinutes(elapsed.inMinutes);
    }
    if (elapsed.inDays < 1) {
      return l10n.sessionLastActiveHours(elapsed.inHours);
    }
    return l10n.sessionLastActiveDays(elapsed.inDays);
  }
}

final class _DangerButton extends StatelessWidget {
  const _DangerButton({
    super.key,
    required this.label,
    this.onPressed,
    this.fullWidth = false,
  });
  final String label;
  final VoidCallback? onPressed;
  final bool fullWidth;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final danger =
        dark ? StudyColors.darkError : StudyColors.sessionLightDanger;
    final button = OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        foregroundColor: danger,
        backgroundColor:
            dark ? Colors.transparent : StudyColors.sessionLightDangerSurface,
        side: BorderSide(color: danger),
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: StudySpace.md,
          vertical: StudySpace.sm,
        ),
      ),
      child: Text(label, textAlign: TextAlign.center),
    );
    return fullWidth ? SizedBox(width: double.infinity, child: button) : button;
  }
}

final class _RevokeDialog extends StatelessWidget {
  const _RevokeDialog({required this.title, required this.message});
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    return AlertDialog(
      title: Column(
        children: [
          CircleAvatar(
            radius: 38,
            backgroundColor: scheme.errorContainer,
            child: Icon(Icons.gpp_bad_outlined, color: scheme.error, size: 42),
          ),
          const SizedBox(height: StudySpace.md),
          Text(title, textAlign: TextAlign.center),
        ],
      ),
      content: Text(message, textAlign: TextAlign.center),
      actionsPadding: const EdgeInsetsDirectional.fromSTEB(
        StudySpace.lg,
        0,
        StudySpace.lg,
        StudySpace.lg,
      ),
      actions: [
        Row(
          children: [
            Expanded(
              child: FilledButton(
                key: const Key('confirmRevokeSessionButton'),
                onPressed: () => Navigator.pop(context, true),
                style: FilledButton.styleFrom(
                  backgroundColor: scheme.error,
                  foregroundColor: scheme.onError,
                ),
                child: Text(l10n.confirmEndSession),
              ),
            ),
            const SizedBox(width: StudySpace.sm),
            Expanded(
              child: OutlinedButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text(l10n.cancel),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
