import 'package:student_mobile/features/planner/domain/planner_entities.dart';

abstract interface class PlannerRepository {
  Future<PlannerSummary> dashboard(DateTime today);

  Future<StudyTaskPage> listTasks({
    required DateTime today,
    required DateTime fromDate,
    required DateTime toDate,
    required String bucket,
    required int offset,
  });

  Future<StudyTask> create(TaskDraft draft);
  Future<StudyTask> update(String id, TaskDraft draft);
  Future<StudyTask> setCompleted(String id, bool completed);
  Future<void> delete(String id);
  Future<StudySession> startSession(String taskId);
  Future<StudySession> stopSession(String sessionId);
}
