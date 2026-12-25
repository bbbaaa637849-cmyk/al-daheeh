import 'package:api_client/api_client.dart';

abstract interface class AdminNotificationRepository {
  Future<NotificationCampaignPageDto> campaigns({required int offset});
  Future<NotificationGroupPageDto> groups({required int offset});
  Future<NotificationGroupDto> saveGroup({
    String? id,
    required String name,
    required List<String> memberIds,
  });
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
  });
  Future<NotificationCampaignDto> cancelCampaign(String id);
  Future<AdminUserPageDto> students({String? query, String? cursor});
}
