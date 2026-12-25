final class NotificationDto {
  const NotificationDto(
      {required this.id,
      required this.type,
      required this.title,
      required this.body,
      required this.createdAt,
      required this.readAt});

  final String id;
  final String type;
  final String title;
  final String body;
  final DateTime createdAt;
  final DateTime? readAt;

  bool get isUnread => readAt == null;

  factory NotificationDto.fromJson(Map<String, Object?> json) =>
      NotificationDto(
        id: json['id'] as String,
        type: json['type'] as String,
        title: json['title'] as String,
        body: json['body'] as String,
        createdAt: DateTime.parse(json['created_at'] as String),
        readAt: json['read_at'] == null
            ? null
            : DateTime.parse(json['read_at'] as String),
      );
}

final class NotificationPageDto {
  const NotificationPageDto(
      {required this.items,
      required this.total,
      required this.unreadCount,
      required this.limit,
      required this.offset});

  final List<NotificationDto> items;
  final int total;
  final int unreadCount;
  final int limit;
  final int offset;

  factory NotificationPageDto.fromJson(Map<String, Object?> json) =>
      NotificationPageDto(
        items: (json['items'] as List<Object?>)
            .map((item) =>
                NotificationDto.fromJson(item as Map<String, Object?>))
            .toList(),
        total: json['total'] as int,
        unreadCount: json['unread_count'] as int,
        limit: json['limit'] as int,
        offset: json['offset'] as int,
      );
}

final class NotificationGroupDto {
  const NotificationGroupDto(
      {required this.id,
      required this.name,
      required this.memberIds,
      required this.createdAt});

  final String id;
  final String name;
  final List<String> memberIds;
  final DateTime createdAt;

  factory NotificationGroupDto.fromJson(Map<String, Object?> json) =>
      NotificationGroupDto(
        id: json['id'] as String,
        name: json['name'] as String,
        memberIds: (json['member_ids'] as List<Object?>).cast<String>(),
        createdAt: DateTime.parse(json['created_at'] as String),
      );
}

final class NotificationGroupPageDto {
  const NotificationGroupPageDto(
      {required this.items,
      required this.total,
      required this.limit,
      required this.offset});
  final List<NotificationGroupDto> items;
  final int total;
  final int limit;
  final int offset;

  factory NotificationGroupPageDto.fromJson(Map<String, Object?> json) =>
      NotificationGroupPageDto(
        items: (json['items'] as List<Object?>)
            .map((item) =>
                NotificationGroupDto.fromJson(item as Map<String, Object?>))
            .toList(),
        total: json['total'] as int,
        limit: json['limit'] as int,
        offset: json['offset'] as int,
      );
}

final class NotificationCampaignDto {
  const NotificationCampaignDto(
      {required this.id,
      required this.type,
      required this.audience,
      required this.groupId,
      this.targetEducationTrack,
      this.targetStage,
      this.targetGradeLevelId,
      this.targetStream,
      this.targetAcademicYear,
      required this.titleEn,
      required this.titleAr,
      required this.bodyEn,
      required this.bodyAr,
      required this.scheduledAt,
      required this.cancelledAt,
      required this.createdAt});
  final String id;
  final String type;
  final String audience;
  final String? groupId;
  final String? targetEducationTrack;
  final String? targetStage;
  final String? targetGradeLevelId;
  final String? targetStream;
  final String? targetAcademicYear;
  final String titleEn;
  final String? titleAr;
  final String bodyEn;
  final String? bodyAr;
  final DateTime scheduledAt;
  final DateTime? cancelledAt;
  final DateTime createdAt;

  factory NotificationCampaignDto.fromJson(Map<String, Object?> json) =>
      NotificationCampaignDto(
        id: json['id'] as String,
        type: json['type'] as String,
        audience: json['audience'] as String,
        groupId: json['group_id'] as String?,
        targetEducationTrack: json['target_education_track'] as String?,
        targetStage: json['target_stage'] as String?,
        targetGradeLevelId: json['target_grade_level_id'] as String?,
        targetStream: json['target_stream'] as String?,
        targetAcademicYear: json['target_academic_year'] as String?,
        titleEn: (json['title_en'] as String?) ?? '',
        titleAr: json['title_ar'] as String?,
        bodyEn: (json['body_en'] as String?) ?? '',
        bodyAr: json['body_ar'] as String?,
        scheduledAt: DateTime.parse(json['scheduled_at'] as String),
        cancelledAt: json['cancelled_at'] == null
            ? null
            : DateTime.parse(json['cancelled_at'] as String),
        createdAt: DateTime.parse(json['created_at'] as String),
      );
}

final class NotificationCampaignPageDto {
  const NotificationCampaignPageDto(
      {required this.items,
      required this.total,
      required this.limit,
      required this.offset});
  final List<NotificationCampaignDto> items;
  final int total;
  final int limit;
  final int offset;

  factory NotificationCampaignPageDto.fromJson(Map<String, Object?> json) =>
      NotificationCampaignPageDto(
        items: (json['items'] as List<Object?>)
            .map((item) =>
                NotificationCampaignDto.fromJson(item as Map<String, Object?>))
            .toList(),
        total: json['total'] as int,
        limit: json['limit'] as int,
        offset: json['offset'] as int,
      );
}
