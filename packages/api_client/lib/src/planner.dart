final class StudyTaskInputDto {
  const StudyTaskInputDto({
    required this.title,
    required this.dueDate,
    required this.estimatedMinutes,
    required this.priority,
    this.notes,
    this.subjectId,
    this.chapterId,
  });

  final String title;
  final String? notes;
  final String? subjectId;
  final String? chapterId;
  final String priority;
  final int estimatedMinutes;
  final String dueDate;

  Map<String, Object?> toJson() => {
        'title': title,
        'notes': notes,
        'subject_id': subjectId,
        'chapter_id': chapterId,
        'priority': priority,
        'estimated_minutes': estimatedMinutes,
        'due_date': dueDate,
      };
}

final class StudyTaskDto {
  const StudyTaskDto({
    required this.id,
    required this.title,
    required this.notes,
    required this.subjectId,
    required this.chapterId,
    required this.priority,
    required this.estimatedMinutes,
    required this.dueDate,
    required this.status,
    required this.completedAt,
  });

  factory StudyTaskDto.fromJson(Map<String, Object?> json) => StudyTaskDto(
        id: json['id'] as String,
        title: json['title'] as String,
        notes: json['notes'] as String?,
        subjectId: json['subject_id'] as String?,
        chapterId: json['chapter_id'] as String?,
        priority: json['priority'] as String,
        estimatedMinutes: json['estimated_minutes'] as int,
        dueDate: json['due_date'] as String,
        status: json['status'] as String,
        completedAt: json['completed_at'] as String?,
      );

  final String id;
  final String title;
  final String? notes;
  final String? subjectId;
  final String? chapterId;
  final String priority;
  final int estimatedMinutes;
  final String dueDate;
  final String status;
  final String? completedAt;
}

final class StudyTaskPageDto {
  const StudyTaskPageDto(
      {required this.items,
      required this.total,
      required this.limit,
      required this.offset});

  factory StudyTaskPageDto.fromJson(Map<String, Object?> json) =>
      StudyTaskPageDto(
        items: (json['items'] as List<Object?>)
            .map((item) => StudyTaskDto.fromJson(item as Map<String, Object?>))
            .toList(growable: false),
        total: json['total'] as int,
        limit: json['limit'] as int,
        offset: json['offset'] as int,
      );

  final List<StudyTaskDto> items;
  final int total;
  final int limit;
  final int offset;
}

final class StudySessionDto {
  const StudySessionDto({
    required this.id,
    required this.taskId,
    required this.startedAt,
    required this.endedAt,
    required this.durationSeconds,
  });

  factory StudySessionDto.fromJson(Map<String, Object?> json) =>
      StudySessionDto(
        id: json['id'] as String,
        taskId: json['task_id'] as String?,
        startedAt: DateTime.parse(json['started_at'] as String),
        endedAt: (json['ended_at'] as String?) == null
            ? null
            : DateTime.parse(json['ended_at'] as String),
        durationSeconds: json['duration_seconds'] as int,
      );

  final String id;
  final String? taskId;
  final DateTime startedAt;
  final DateTime? endedAt;
  final int durationSeconds;
}

final class PlannerDashboardDto {
  const PlannerDashboardDto({
    required this.todayCount,
    required this.overdueCount,
    required this.completedCount,
    required this.weeklyCompletedCount,
    required this.weeklyTotalCount,
    required this.weeklyProgressPercent,
    required this.weeklyStudySeconds,
    required this.activeSession,
  });

  factory PlannerDashboardDto.fromJson(Map<String, Object?> json) =>
      PlannerDashboardDto(
        todayCount: json['today_count'] as int,
        overdueCount: json['overdue_count'] as int,
        completedCount: json['completed_count'] as int,
        weeklyCompletedCount: json['weekly_completed_count'] as int,
        weeklyTotalCount: json['weekly_total_count'] as int,
        weeklyProgressPercent: json['weekly_progress_percent'] as int,
        weeklyStudySeconds: json['weekly_study_seconds'] as int,
        activeSession: json['active_session'] == null
            ? null
            : StudySessionDto.fromJson(
                json['active_session'] as Map<String, Object?>),
      );

  final int todayCount;
  final int overdueCount;
  final int completedCount;
  final int weeklyCompletedCount;
  final int weeklyTotalCount;
  final int weeklyProgressPercent;
  final int weeklyStudySeconds;
  final StudySessionDto? activeSession;
}
