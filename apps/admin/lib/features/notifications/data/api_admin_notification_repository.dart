import 'package:api_client/api_client.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:student_admin/core/api_providers.dart';
import 'package:student_admin/features/notifications/domain/admin_notification_repository.dart';

final adminNotificationRepositoryProvider =
    Provider<AdminNotificationRepository>(
      (ref) => ApiAdminNotificationRepository(ref.watch(apiClientProvider)),
    );

final class ApiAdminNotificationRepository
    implements AdminNotificationRepository {
  const ApiAdminNotificationRepository(this._client);
  final ApiClient _client;

  @override
  Future<NotificationCampaignPageDto> campaigns({required int offset}) =>
      _client.listNotificationCampaigns(offset: offset);

  @override
  Future<NotificationGroupPageDto> groups({required int offset}) =>
      _client.listNotificationGroups(offset: offset);

  @override
  Future<NotificationGroupDto> saveGroup({
    String? id,
    required String name,
    required List<String> memberIds,
  }) => _client.saveNotificationGroup(id: id, name: name, memberIds: memberIds);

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
  }) => _client.createNotificationCampaign(
    type: type,
    audience: audience,
    groupId: groupId,
    targetEducationTrack: targetEducationTrack,
    targetStage: targetStage,
    targetGradeLevelId: targetGradeLevelId,
    targetStream: targetStream,
    targetAcademicYear: targetAcademicYear,
    titleEn: titleEn,
    titleAr: titleAr,
    bodyEn: bodyEn,
    bodyAr: bodyAr,
    scheduledAt: scheduledAt,
  );

  @override
  Future<NotificationCampaignDto> cancelCampaign(String id) =>
      _client.cancelNotificationCampaign(id);

  @override
  Future<AdminUserPageDto> students({String? query, String? cursor}) => _client
      .listAdminUsers(role: 'student', query: query, cursor: cursor, limit: 50);
}
