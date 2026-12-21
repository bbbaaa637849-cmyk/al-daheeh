import 'package:api_client/api_client.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:student_mobile/features/notifications/data/api_notification_repository.dart';
import 'package:student_mobile/features/notifications/domain/notification_repository.dart';
import 'package:student_mobile/features/notifications/presentation/notification_center_screen.dart';
import 'package:student_mobile/l10n/generated/app_localizations.dart';

void main() {
  testWidgets('loads private page, marks read, deletes and paginates',
      (tester) async {
    final repository = _FakeNotifications();
    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();
    expect(find.text('First notice'), findsOneWidget);
    expect(find.text('Load more'), findsOneWidget);
    await tester.tap(find.text('First notice'));
    await tester.pumpAndSettle();
    expect(repository.readIds, ['first']);
    await tester.tap(find.text('Load more'));
    await tester.pumpAndSettle();
    expect(find.text('Second notice'), findsOneWidget);
    await tester.tap(find.byTooltip('Notification actions').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete').last);
    await tester.pumpAndSettle();
    expect(repository.deletedIds, ['first']);
    expect(find.text('First notice'), findsNothing);
  });

  testWidgets('Arabic empty inbox follows RTL', (tester) async {
    final repository = _FakeNotifications()..items.clear();
    await tester.pumpWidget(_app(repository, locale: const Locale('ar')));
    await tester.pumpAndSettle();
    expect(find.text('لا توجد إشعارات بعد.'), findsOneWidget);
    expect(
        tester
            .widget<Directionality>(find.byType(Directionality).first)
            .textDirection,
        TextDirection.rtl);
  });
}

Widget _app(_FakeNotifications repository,
        {Locale locale = const Locale('en')}) =>
    ProviderScope(
        overrides: [
          notificationRepositoryProvider.overrideWithValue(repository)
        ],
        child: MaterialApp(
            locale: locale,
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            home: const NotificationCenterScreen(userId: 'student-1')));

final class _FakeNotifications implements NotificationRepository {
  final items = <NotificationDto>[
    NotificationDto(
        id: 'first',
        type: 'system',
        title: 'First notice',
        body: 'Hello',
        createdAt: DateTime.utc(2026, 10, 30),
        readAt: null),
    NotificationDto(
        id: 'second',
        type: 'new_content',
        title: 'Second notice',
        body: 'New lesson',
        createdAt: DateTime.utc(2026, 10, 29),
        readAt: null),
  ];
  final readIds = <String>[];
  final deletedIds = <String>[];

  @override
  Future<NotificationPageDto> list(
          {required String locale, required int offset}) async =>
      NotificationPageDto(
          items: items.skip(offset).take(1).toList(),
          total: items.length,
          unreadCount: items.where((item) => item.isUnread).length,
          limit: 1,
          offset: offset);

  @override
  Future<int> unreadCount() async =>
      items.where((item) => item.isUnread).length;

  @override
  Future<void> markRead(String id) async {
    readIds.add(id);
    final index = items.indexWhere((item) => item.id == id);
    final old = items[index];
    items[index] = NotificationDto(
        id: old.id,
        type: old.type,
        title: old.title,
        body: old.body,
        createdAt: old.createdAt,
        readAt: DateTime.utc(2026, 10, 30));
  }

  @override
  Future<void> markAllRead() async {
    for (final item in items.toList()) {
      await markRead(item.id);
    }
  }

  @override
  Future<void> delete(String id) async {
    deletedIds.add(id);
    items.removeWhere((item) => item.id == id);
  }
}
