import 'authentication.dart';

final class AdminInventoryDto {
  const AdminInventoryDto({
    required this.totalStudents,
    required this.activeStudents,
    required this.subjects,
    required this.books,
    required this.summaries,
    required this.questions,
    required this.quizzes,
    required this.completedQuizzes,
    required this.studyDurationSeconds,
    required this.indexedAiSources,
  });

  factory AdminInventoryDto.fromJson(Map<String, Object?> json) =>
      AdminInventoryDto(
        totalStudents: _integer(json, 'total_students'),
        activeStudents: _integer(json, 'active_students'),
        subjects: _integer(json, 'subjects'),
        books: _integer(json, 'books'),
        summaries: _integer(json, 'summaries'),
        questions: _integer(json, 'questions'),
        quizzes: _integer(json, 'quizzes'),
        completedQuizzes: _integer(json, 'completed_quizzes'),
        studyDurationSeconds: _integer(json, 'study_duration_seconds'),
        indexedAiSources: _integer(json, 'indexed_ai_sources'),
      );

  final int totalStudents;
  final int activeStudents;
  final int subjects;
  final int books;
  final int summaries;
  final int questions;
  final int quizzes;
  final int completedQuizzes;
  final int studyDurationSeconds;
  final int indexedAiSources;
}

final class AdminDailyActivityDto {
  const AdminDailyActivityDto({
    required this.day,
    required this.readingUpdates,
    required this.quizSubmissions,
    required this.aiResponses,
    required this.studyDurationSeconds,
  });

  factory AdminDailyActivityDto.fromJson(Map<String, Object?> json) =>
      AdminDailyActivityDto(
        day: DateTime.parse(_string(json, 'day')),
        readingUpdates: _integer(json, 'reading_updates'),
        quizSubmissions: _integer(json, 'quiz_submissions'),
        aiResponses: _integer(json, 'ai_responses'),
        studyDurationSeconds: _integer(json, 'study_duration_seconds'),
      );

  final DateTime day;
  final int readingUpdates;
  final int quizSubmissions;
  final int aiResponses;
  final int studyDurationSeconds;
}

final class AdminAuditEventDto {
  const AdminAuditEventDto({
    required this.id,
    required this.actorId,
    required this.action,
    required this.route,
    required this.targetId,
    required this.occurredAt,
  });

  factory AdminAuditEventDto.fromJson(Map<String, Object?> json) =>
      AdminAuditEventDto(
        id: _string(json, 'id'),
        actorId: _string(json, 'actor_id'),
        action: _string(json, 'action'),
        route: _string(json, 'route'),
        targetId: _nullableString(json, 'target_id'),
        occurredAt: DateTime.parse(_string(json, 'occurred_at')),
      );

  final String id;
  final String actorId;
  final String action;
  final String route;
  final String? targetId;
  final DateTime occurredAt;
}

final class AdminDashboardDto {
  const AdminDashboardDto({
    required this.generatedAt,
    required this.activeWindowStart,
    required this.inventory,
    required this.dailyActivity,
    required this.recentActivity,
  });

  factory AdminDashboardDto.fromJson(Map<String, Object?> json) =>
      AdminDashboardDto(
        generatedAt: DateTime.parse(_string(json, 'generated_at')),
        activeWindowStart: DateTime.parse(_string(json, 'active_window_start')),
        inventory: AdminInventoryDto.fromJson(_object(json, 'inventory')),
        dailyActivity: _objects(json, 'daily_activity')
            .map(AdminDailyActivityDto.fromJson)
            .toList(growable: false),
        recentActivity: _objects(json, 'recent_activity')
            .map(AdminAuditEventDto.fromJson)
            .toList(growable: false),
      );

  final DateTime generatedAt;
  final DateTime activeWindowStart;
  final AdminInventoryDto inventory;
  final List<AdminDailyActivityDto> dailyActivity;
  final List<AdminAuditEventDto> recentActivity;
}

final class AdminUserPageDto {
  const AdminUserPageDto({required this.items, required this.nextCursor});

  factory AdminUserPageDto.fromJson(Map<String, Object?> json) =>
      AdminUserPageDto(
        items: _objects(json, 'items')
            .map(AuthenticatedUser.fromJson)
            .toList(growable: false),
        nextCursor: _nullableString(json, 'next_cursor'),
      );

  final List<AuthenticatedUser> items;
  final String? nextCursor;
}

String _string(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is! String) {
    throw FormatException('Expected "$key" to be a string.');
  }
  return value;
}

String? _nullableString(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value == null) return null;
  if (value is! String) {
    throw FormatException('Expected "$key" to be a string or null.');
  }
  return value;
}

int _integer(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is! int) throw FormatException('Expected "$key" to be an integer.');
  return value;
}

Map<String, Object?> _object(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is! Map<String, Object?>) {
    throw FormatException('Expected "$key" to be an object.');
  }
  return value;
}

List<Map<String, Object?>> _objects(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is! List) throw FormatException('Expected "$key" to be a list.');
  return value.map((item) {
    if (item is! Map<String, Object?>) {
      throw FormatException('Expected "$key" items to be objects.');
    }
    return item;
  }).toList(growable: false);
}
