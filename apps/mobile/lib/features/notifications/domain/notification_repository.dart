import 'package:api_client/api_client.dart';

abstract interface class NotificationRepository {
  Future<NotificationPageDto> list(
      {required String locale, required int offset});
  Future<int> unreadCount();
  Future<void> markRead(String id);
  Future<void> markAllRead();
  Future<void> delete(String id);
}
