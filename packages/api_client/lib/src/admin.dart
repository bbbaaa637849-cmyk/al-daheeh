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

final class AdminStageBreakdownDto {
  const AdminStageBreakdownDto({
    required this.stage,
    required this.totalStudents,
    required this.activeStudents,
    required this.completedQuizzes,
    this.averageExamPercentage,
    this.examPassRate,
  });

  factory AdminStageBreakdownDto.fromJson(Map<String, Object?> json) =>
      AdminStageBreakdownDto(
        stage: _string(json, 'stage'),
        totalStudents: _integer(json, 'total_students'),
        activeStudents: _integer(json, 'active_students'),
        completedQuizzes: _integer(json, 'completed_quizzes'),
        averageExamPercentage: _nullableDouble(json, 'average_exam_percentage'),
        examPassRate: _nullableDouble(json, 'exam_pass_rate'),
      );

  final String stage;
  final int totalStudents;
  final int activeStudents;
  final int completedQuizzes;
  final double? averageExamPercentage;
  final double? examPassRate;
}

final class AdminTrackBreakdownDto {
  const AdminTrackBreakdownDto({
    required this.educationTrack,
    required this.totalStudents,
    required this.activeStudents,
  });

  factory AdminTrackBreakdownDto.fromJson(Map<String, Object?> json) =>
      AdminTrackBreakdownDto(
        educationTrack: _string(json, 'education_track'),
        totalStudents: _integer(json, 'total_students'),
        activeStudents: _integer(json, 'active_students'),
      );

  final String educationTrack;
  final int totalStudents;
  final int activeStudents;
}

final class AdminAssessmentKindBreakdownDto {
  const AdminAssessmentKindBreakdownDto({
    required this.assessmentKind,
    required this.quizzes,
    required this.completedAttempts,
    this.averagePercentage,
    this.passRate,
  });

  factory AdminAssessmentKindBreakdownDto.fromJson(Map<String, Object?> json) =>
      AdminAssessmentKindBreakdownDto(
        assessmentKind: _string(json, 'assessment_kind'),
        quizzes: _integer(json, 'quizzes'),
        completedAttempts: _integer(json, 'completed_attempts'),
        averagePercentage: _nullableDouble(json, 'average_percentage'),
        passRate: _nullableDouble(json, 'pass_rate'),
      );

  final String assessmentKind;
  final int quizzes;
  final int completedAttempts;
  final double? averagePercentage;
  final double? passRate;
}

final class AdminDashboardAppliedFiltersDto {
  const AdminDashboardAppliedFiltersDto({
    this.stage,
    this.gradeLevelId,
    this.educationTrack,
    this.stream,
    this.term,
  });

  factory AdminDashboardAppliedFiltersDto.fromJson(Map<String, Object?> json) =>
      AdminDashboardAppliedFiltersDto(
        stage: _nullableString(json, 'stage'),
        gradeLevelId: _nullableString(json, 'grade_level_id'),
        educationTrack: _nullableString(json, 'education_track'),
        stream: _nullableString(json, 'stream'),
        term: _nullableString(json, 'term'),
      );

  final String? stage;
  final String? gradeLevelId;
  final String? educationTrack;
  final String? stream;
  final String? term;

  bool get isEmpty =>
      stage == null &&
      gradeLevelId == null &&
      educationTrack == null &&
      stream == null &&
      term == null;
}

final class AdminDashboardDto {
  const AdminDashboardDto({
    required this.generatedAt,
    required this.activeWindowStart,
    required this.inventory,
    required this.dailyActivity,
    required this.recentActivity,
    this.examPassRate,
    this.averageExamPercentage,
    this.stageBreakdown = const [],
    this.trackBreakdown = const [],
    this.assessmentKindBreakdown = const [],
    this.appliedFilters = const AdminDashboardAppliedFiltersDto(),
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
        examPassRate: _nullableDouble(json, 'exam_pass_rate'),
        averageExamPercentage: _nullableDouble(json, 'average_exam_percentage'),
        stageBreakdown: _optionalObjects(json, 'stage_breakdown')
            .map(AdminStageBreakdownDto.fromJson)
            .toList(growable: false),
        trackBreakdown: _optionalObjects(json, 'track_breakdown')
            .map(AdminTrackBreakdownDto.fromJson)
            .toList(growable: false),
        assessmentKindBreakdown:
            _optionalObjects(json, 'assessment_kind_breakdown')
                .map(AdminAssessmentKindBreakdownDto.fromJson)
                .toList(growable: false),
        appliedFilters: json['applied_filters'] is Map<String, Object?>
            ? AdminDashboardAppliedFiltersDto.fromJson(
                json['applied_filters']! as Map<String, Object?>,
              )
            : const AdminDashboardAppliedFiltersDto(),
      );

  final DateTime generatedAt;
  final DateTime activeWindowStart;
  final AdminInventoryDto inventory;
  final List<AdminDailyActivityDto> dailyActivity;
  final List<AdminAuditEventDto> recentActivity;
  final double? examPassRate;
  final double? averageExamPercentage;
  final List<AdminStageBreakdownDto> stageBreakdown;
  final List<AdminTrackBreakdownDto> trackBreakdown;
  final List<AdminAssessmentKindBreakdownDto> assessmentKindBreakdown;
  final AdminDashboardAppliedFiltersDto appliedFilters;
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

double? _nullableDouble(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value == null) return null;
  if (value is! num) {
    throw FormatException('Expected "$key" to be a number or null.');
  }
  return value.toDouble();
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

List<Map<String, Object?>> _optionalObjects(
  Map<String, Object?> json,
  String key,
) {
  final value = json[key];
  if (value == null) return const [];
  return _objects(json, key);
}
