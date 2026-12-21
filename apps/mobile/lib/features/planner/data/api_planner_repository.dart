import 'package:api_client/api_client.dart';
import 'package:student_mobile/features/planner/domain/planner_entities.dart';
import 'package:student_mobile/features/planner/domain/planner_repository.dart';

final class ApiPlannerRepository implements PlannerRepository {
  const ApiPlannerRepository(this._client);
  final ApiClient _client;

  @override
  Future<PlannerSummary> dashboard(DateTime today) async {
    final dto = await _client.getPlannerDashboard(
      today: _day(today),
      utcOffsetMinutes: today.timeZoneOffset.inMinutes,
    );
    return PlannerSummary(
      todayCount: dto.todayCount,
      overdueCount: dto.overdueCount,
      completedCount: dto.completedCount,
      weeklyCompletedCount: dto.weeklyCompletedCount,
      weeklyTotalCount: dto.weeklyTotalCount,
      weeklyProgressPercent: dto.weeklyProgressPercent,
      weeklyStudySeconds: dto.weeklyStudySeconds,
      activeSession:
          dto.activeSession == null ? null : _session(dto.activeSession!),
    );
  }

  @override
  Future<StudyTaskPage> listTasks({
    required DateTime today,
    required DateTime fromDate,
    required DateTime toDate,
    required String bucket,
    required int offset,
  }) async {
    final dto = await _client.listStudyTasks(
      today: _day(today),
      fromDate: _day(fromDate),
      toDate: _day(toDate),
      bucket: bucket,
      offset: offset,
    );
    return StudyTaskPage(
        items: dto.items.map(_task).toList(growable: false), total: dto.total);
  }

  @override
  Future<StudyTask> create(TaskDraft draft) async =>
      _task(await _client.createStudyTask(_input(draft)));

  @override
  Future<StudyTask> update(String id, TaskDraft draft) async =>
      _task(await _client.updateStudyTask(id, _input(draft)));

  @override
  Future<StudyTask> setCompleted(String id, bool completed) async =>
      _task(await _client.setStudyTaskCompletion(id, completed));

  @override
  Future<void> delete(String id) => _client.deleteStudyTask(id);

  @override
  Future<StudySession> startSession(String taskId) async =>
      _session(await _client.startStudySession(taskId));

  @override
  Future<StudySession> stopSession(String sessionId) async =>
      _session(await _client.stopStudySession(sessionId));
}

StudyTaskInputDto _input(TaskDraft draft) => StudyTaskInputDto(
      title: draft.title,
      notes: draft.notes,
      subjectId: draft.subjectId,
      chapterId: draft.chapterId,
      priority: draft.priority,
      estimatedMinutes: draft.estimatedMinutes,
      dueDate: draft.dueDate,
    );

StudyTask _task(StudyTaskDto dto) => StudyTask(
      id: dto.id,
      title: dto.title,
      notes: dto.notes,
      subjectId: dto.subjectId,
      chapterId: dto.chapterId,
      priority: dto.priority,
      estimatedMinutes: dto.estimatedMinutes,
      dueDate: dto.dueDate,
      completed: dto.status == 'completed',
    );

StudySession _session(StudySessionDto dto) => StudySession(
      id: dto.id,
      taskId: dto.taskId,
      durationSeconds: dto.durationSeconds,
    );

String _day(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
