import 'package:api_client/api_client.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:student_mobile/core/network/api_providers.dart';
import 'package:student_mobile/features/notifications/domain/notification_repository.dart';

final notificationRepositoryProvider = Provider<NotificationRepository>(
    (ref) => ApiNotificationRepository(ref.watch(apiClientProvider)));

final unreadNotificationCountProvider = FutureProvider.family<int, String>(
    (ref, userId) => ref.watch(notificationRepositoryProvider).unreadCount());

final class ApiNotificationRepository implements NotificationRepository {
  const ApiNotificationRepository(this._client);
  final ApiClient _client;

  @override
  Future<NotificationPageDto> list(
          {required String locale, required int offset}) =>
      _client.listNotifications(locale: locale, offset: offset);

  @override
  Future<int> unreadCount() => _client.getUnreadNotificationCount();

  @override
  Future<void> markRead(String id) => _client.markNotificationRead(id);

  @override
  Future<void> markAllRead() => _client.markAllNotificationsRead();

  @override
  Future<void> delete(String id) => _client.deleteNotification(id);
}
