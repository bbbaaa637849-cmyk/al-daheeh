import 'package:api_client/api_client.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:student_mobile/features/notifications/data/api_notification_repository.dart';
import 'package:student_mobile/l10n/generated/app_localizations.dart';
import 'package:study_design_system/design_system.dart';

final class NotificationCenterScreen extends ConsumerStatefulWidget {
  const NotificationCenterScreen({super.key, required this.userId});

  final String userId;

  @override
  ConsumerState<NotificationCenterScreen> createState() =>
      _NotificationCenterScreenState();
}

final class _NotificationCenterScreenState
    extends ConsumerState<NotificationCenterScreen> {
  final _items = <NotificationDto>[];
  var _offset = 0;
  var _total = 0;
  var _unread = 0;
  var _loading = false;
  var _loaded = false;
  String? _error;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_loaded) {
      _loaded = true;
      _load(reset: true);
    }
  }

  Future<void> _load({bool reset = false}) async {
    if (_loading) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final page = await ref.read(notificationRepositoryProvider).list(
            locale: Localizations.localeOf(context).languageCode,
            offset: reset ? 0 : _offset,
          );
      if (!mounted) return;
      setState(() {
        if (reset) _items.clear();
        _items.addAll(page.items);
        _offset = _items.length;
        _total = page.total;
        _unread = page.unreadCount;
      });
      ref.invalidate(unreadNotificationCountProvider(widget.userId));
    } on Object {
      if (mounted) {
        setState(() =>
            _error = AppLocalizations.of(context).notificationsLoadFailed);
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _act(Future<void> Function() action) async {
    try {
      await action();
      if (mounted) await _load(reset: true);
    } on Object {
      if (mounted) {
        setState(() =>
            _error = AppLocalizations.of(context).notificationsActionFailed);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l.notificationsTitle), actions: [
        if (_unread > 0)
          TextButton(
              onPressed: () => _act(
                  () => ref.read(notificationRepositoryProvider).markAllRead()),
              child: Text(l.notificationsReadAll)),
      ]),
      body: RefreshIndicator(
        onRefresh: () => _load(reset: true),
        child:
            ListView(physics: const AlwaysScrollableScrollPhysics(), children: [
          if (_loading && _items.isEmpty)
            StudyStateView(
                icon: Icons.notifications_none_outlined,
                title: l.notificationsTitle,
                loading: true),
          if (_error != null)
            StudyStateView(
                icon: Icons.cloud_off_outlined,
                title: _error!,
                actionLabel: l.retry,
                onAction: () => _load(reset: true)),
          if (!_loading && _error == null && _items.isEmpty)
            StudyStateView(
                icon: Icons.notifications_none_outlined,
                title: l.notificationsEmpty),
          for (final item in _items)
            Card(
                margin: const EdgeInsetsDirectional.fromSTEB(12, 6, 12, 6),
                child: ListTile(
                  key: Key('notification-${item.id}'),
                  leading: Icon(item.isUnread
                      ? Icons.notifications_active_outlined
                      : Icons.notifications_none),
                  title: Text(item.title,
                      style: item.isUnread
                          ? const TextStyle(fontWeight: FontWeight.bold)
                          : null),
                  subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(item.body),
                        Text(MaterialLocalizations.of(context)
                            .formatMediumDate(item.createdAt.toLocal())),
                      ]),
                  onTap: item.isUnread
                      ? () => _act(() => ref
                          .read(notificationRepositoryProvider)
                          .markRead(item.id))
                      : null,
                  trailing: PopupMenuButton<String>(
                    tooltip: l.notificationsActions,
                    onSelected: (value) => _act(() => value == 'read'
                        ? ref
                            .read(notificationRepositoryProvider)
                            .markRead(item.id)
                        : ref
                            .read(notificationRepositoryProvider)
                            .delete(item.id)),
                    itemBuilder: (_) => [
                      if (item.isUnread)
                        PopupMenuItem(
                            value: 'read',
                            child: Text(l.notificationsMarkRead)),
                      PopupMenuItem(
                          value: 'delete', child: Text(l.notificationsDelete)),
                    ],
                  ),
                )),
          if (_items.length < _total)
            Center(
                child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: OutlinedButton(
                      onPressed: _loading ? null : () => _load(),
                      child: Text(l.notificationsMore),
                    ))),
          if (_loading && _items.isNotEmpty) const LinearProgressIndicator(),
        ]),
      ),
    );
  }
}
