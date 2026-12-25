import 'package:api_client/api_client.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:student_admin/features/notifications/data/api_admin_notification_repository.dart';
import 'package:student_admin/features/notifications/domain/admin_notification_repository.dart';
import 'package:student_admin/features/notifications/presentation/admin_notifications_screen.dart';
import 'package:student_admin/l10n/generated/app_localizations.dart';

void main() {
  testWidgets('admin can schedule an announcement and confirm cancellation', (
    tester,
  ) async {
    final repository = _FakeAdminNotifications();
    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();
    await tester.tap(find.text('New announcement'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'English title'),
      'Exam update',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'English message'),
      'Read chapter two',
    );
    await tester.ensureVisible(find.text('Schedule notification'));
    await tester.tap(find.text('Schedule notification'));
    await tester.pumpAndSettle();
    expect(repository.created, 1);
    expect(find.text('Exam update'), findsOneWidget);
    await tester.tap(find.byTooltip('Cancel announcement'));
    await tester.pumpAndSettle();
    expect(repository.cancelled, 0);
    await tester.tap(find.text('Cancel announcement').last);
    await tester.pumpAndSettle();
    expect(repository.cancelled, 1);
  });

  testWidgets('admin can create a selected-student group in Arabic RTL', (
    tester,
  ) async {
    final repository = _FakeAdminNotifications();
    await tester.pumpWidget(_app(repository, locale: const Locale('ar')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('مجموعات الطلاب'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('مجموعة جديدة'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'اسم المجموعة'),
      'Class A',
    );
    await tester.tap(find.byType(CheckboxListTile).first);
    await tester.tap(find.text('حفظ المجموعة'));
    await tester.pumpAndSettle();
    expect(repository.groupsCreated, 1);
    expect(find.text('Class A'), findsOneWidget);
    expect(
      tester
          .widget<Directionality>(find.byType(Directionality).first)
          .textDirection,
      TextDirection.rtl,
    );
  });
}

Widget _app(
  _FakeAdminNotifications repository, {
  Locale locale = const Locale('en'),
}) => ProviderScope(
  overrides: [
    adminNotificationRepositoryProvider.overrideWithValue(repository),
  ],
  child: MaterialApp(
    locale: locale,
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    home: const AdminNotificationsScreen(),
  ),
);

final class _FakeAdminNotifications implements AdminNotificationRepository {
  final campaignsData = <NotificationCampaignDto>[];
  final groupsData = <NotificationGroupDto>[];
  var created = 0;
  var cancelled = 0;
  var groupsCreated = 0;

  @override
  Future<NotificationCampaignPageDto> campaigns({required int offset}) async =>
      NotificationCampaignPageDto(
        items: campaignsData.skip(offset).toList(),
        total: campaignsData.length,
        limit: 25,
        offset: offset,
      );

  @override
  Future<NotificationGroupPageDto> groups({required int offset}) async =>
      NotificationGroupPageDto(
        items: groupsData.skip(offset).toList(),
        total: groupsData.length,
        limit: 25,
        offset: offset,
      );

  @override
  Future<NotificationGroupDto> saveGroup({
    String? id,
    required String name,
    required List<String> memberIds,
  }) async {
    groupsCreated += 1;
    final group = NotificationGroupDto(
      id: id ?? 'group-1',
      name: name,
      memberIds: memberIds,
      createdAt: DateTime.utc(2026, 10, 30),
    );
    groupsData.add(group);
    return group;
  }

  @override
  Future<NotificationCampaignDto> createCampaign({
    required String type,
    required String audience,
    String? groupId,
    String? targetEducationTrack,
    String? targetStage,
    String? targetGradeLevelId,
    String? targetStream,
    String? targetAcademicYear,
    String? titleEn,
    String? titleAr,
    String? bodyEn,
    String? bodyAr,
    required DateTime scheduledAt,
  }) async {
    created += 1;
    final campaign = NotificationCampaignDto(
      id: 'campaign-1',
      type: type,
      audience: audience,
      groupId: groupId,
      targetEducationTrack: targetEducationTrack,
      targetStage: targetStage,
      targetGradeLevelId: targetGradeLevelId,
      targetStream: targetStream,
      targetAcademicYear: targetAcademicYear,
      titleEn: titleEn ?? '',
      titleAr: titleAr,
      bodyEn: bodyEn ?? '',
      bodyAr: bodyAr,
      scheduledAt: DateTime.now().add(const Duration(days: 1)),
      cancelledAt: null,
      createdAt: DateTime.now(),
    );
    campaignsData.add(campaign);
    return campaign;
  }

  @override
  Future<NotificationCampaignDto> cancelCampaign(String id) async {
    cancelled += 1;
    final old = campaignsData.single;
    final campaign = NotificationCampaignDto(
      id: old.id,
      type: old.type,
      audience: old.audience,
      groupId: old.groupId,
      targetEducationTrack: old.targetEducationTrack,
      targetStage: old.targetStage,
      targetGradeLevelId: old.targetGradeLevelId,
      targetStream: old.targetStream,
      targetAcademicYear: old.targetAcademicYear,
      titleEn: old.titleEn,
      titleAr: old.titleAr,
      bodyEn: old.bodyEn,
      bodyAr: old.bodyAr,
      scheduledAt: old.scheduledAt,
      cancelledAt: DateTime.now(),
      createdAt: old.createdAt,
    );
    campaignsData[0] = campaign;
    return campaign;
  }

  @override
  Future<AdminUserPageDto> students({String? query, String? cursor}) async =>
      AdminUserPageDto(
        items: [
          AuthenticatedUser(
            id: 'student-1',
            email: 'student@example.com',
            displayName: 'Student',
            status: 'active',
            roles: ['student'],
            preferredUiLocale: 'en',
            preferredContentLocale: 'en',
            avatarUpdatedAt: null,
            createdAt: DateTime.utc(2026, 10, 30),
            updatedAt: DateTime.utc(2026, 10, 30),
          ),
        ],
        nextCursor: null,
      );
}
