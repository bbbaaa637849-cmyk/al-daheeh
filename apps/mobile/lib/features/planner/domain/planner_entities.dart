final class StudyTask {
  const StudyTask({
    required this.id,
    required this.title,
    required this.notes,
    required this.subjectId,
    required this.chapterId,
    required this.priority,
    required this.estimatedMinutes,
    required this.dueDate,
    required this.completed,
  });

  final String id;
  final String title;
  final String? notes;
  final String? subjectId;
  final String? chapterId;
  final String priority;
  final int estimatedMinutes;
  final String dueDate;
  final bool completed;
}

final class TaskDraft {
  const TaskDraft({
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
}

final class StudyTaskPage {
  const StudyTaskPage({required this.items, required this.total});
  final List<StudyTask> items;
  final int total;
}

final class StudySession {
  const StudySession(
      {required this.id, required this.taskId, required this.durationSeconds});
  final String id;
  final String? taskId;
  final int durationSeconds;
}

final class PlannerSummary {
  const PlannerSummary({
    required this.todayCount,
    required this.overdueCount,
    required this.completedCount,
    required this.weeklyCompletedCount,
    required this.weeklyTotalCount,
    required this.weeklyProgressPercent,
    required this.weeklyStudySeconds,
    required this.activeSession,
  });

  final int todayCount;
  final int overdueCount;
  final int completedCount;
  final int weeklyCompletedCount;
  final int weeklyTotalCount;
  final int weeklyProgressPercent;
  final int weeklyStudySeconds;
  final StudySession? activeSession;
}
