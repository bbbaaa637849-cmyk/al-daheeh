import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:student_mobile/features/catalog/domain/catalog_entities.dart';
import 'package:student_mobile/features/catalog/presentation/catalog_controller.dart';
import 'package:student_mobile/features/planner/domain/planner_entities.dart';
import 'package:student_mobile/features/planner/domain/planner_repository.dart';
import 'package:student_mobile/features/planner/presentation/planner_screen.dart';
import 'package:student_mobile/l10n/generated/app_localizations.dart';

void main() {
  testWidgets('creates, completes, and times a study task', (tester) async {
    final repository = _FakePlanner();
    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();
    expect(find.text('No tasks here yet.'), findsOneWidget);

    await tester.tap(find.byKey(const Key('plannerAddTask')));
    await tester.pumpAndSettle();
    await tester.enterText(
        find.byKey(const Key('plannerTaskTitle')), 'Review fractions');
    await tester.enterText(find.byKey(const Key('plannerMinutes')), '٤٥');
    await tester.tap(find.byKey(const Key('plannerSaveTask')));
    await tester.pumpAndSettle();
    expect(repository.tasks.length, 1);
    expect(repository.tasks.single.estimatedMinutes, 45);
    expect(find.text('Review fractions'), findsOneWidget);

    await tester.ensureVisible(find.byKey(const Key('plannerStudytask-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('plannerStudytask-1')));
    await tester.pumpAndSettle();
    expect(find.text('00:45:00'), findsOneWidget);
    await tester.tap(find.byKey(const Key('plannerBeginSession')));
    await tester.pumpAndSettle();
    expect(repository.activeSession?.taskId, 'task-1');
    await tester.ensureVisible(find.byKey(const Key('plannerStopActive')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('plannerStopActive')));
    await tester.pumpAndSettle();
    expect(repository.activeSession, isNull);

    await tester.ensureVisible(find.byKey(const Key('plannerCompletetask-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('plannerCompletetask-1')));
    await tester.pumpAndSettle();
    expect(repository.tasks.single.completed, isTrue);
  });

  testWidgets('Arabic planner follows right-to-left direction', (tester) async {
    await tester.pumpWidget(_app(_FakePlanner(), locale: const Locale('ar')));
    await tester.pumpAndSettle();
    expect(find.text('خطة المذاكرة'), findsWidgets);
    final direction =
        tester.widget<Directionality>(find.byType(Directionality).first);
    expect(direction.textDirection, TextDirection.rtl);
  });
}

Widget _app(_FakePlanner repository, {Locale locale = const Locale('en')}) {
  return ProviderScope(
    overrides: [
      plannerRepositoryProvider.overrideWithValue(repository),
      subjectsProvider.overrideWith((ref) async => <CatalogNamedItem>[]),
    ],
    child: MaterialApp(
      locale: locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      home: const PlannerScreen(),
    ),
  );
}

final class _FakePlanner implements PlannerRepository {
  final tasks = <StudyTask>[];
  StudySession? activeSession;

  @override
  Future<PlannerSummary> dashboard(DateTime today) async => PlannerSummary(
        todayCount: tasks.where((item) => !item.completed).length,
        overdueCount: 0,
        completedCount: tasks.where((item) => item.completed).length,
        weeklyCompletedCount: tasks.where((item) => item.completed).length,
        weeklyTotalCount: tasks.length,
        weeklyProgressPercent: tasks.isEmpty
            ? 0
            : (100 *
                    tasks.where((item) => item.completed).length /
                    tasks.length)
                .round(),
        weeklyStudySeconds: 0,
        activeSession: activeSession,
      );

  @override
  Future<StudyTaskPage> listTasks({
    required DateTime today,
    required DateTime fromDate,
    required DateTime toDate,
    required String bucket,
    required int offset,
  }) async =>
      StudyTaskPage(items: tasks.skip(offset).toList(), total: tasks.length);

  @override
  Future<StudyTask> create(TaskDraft draft) async {
    final task = StudyTask(
      id: 'task-1',
      title: draft.title,
      notes: draft.notes,
      subjectId: draft.subjectId,
      chapterId: draft.chapterId,
      priority: draft.priority,
      estimatedMinutes: draft.estimatedMinutes,
      dueDate: draft.dueDate,
      completed: false,
    );
    tasks.add(task);
    return task;
  }

  @override
  Future<StudyTask> update(String id, TaskDraft draft) async {
    final index = tasks.indexWhere((item) => item.id == id);
    final task = StudyTask(
      id: id,
      title: draft.title,
      notes: draft.notes,
      subjectId: draft.subjectId,
      chapterId: draft.chapterId,
      priority: draft.priority,
      estimatedMinutes: draft.estimatedMinutes,
      dueDate: draft.dueDate,
      completed: tasks[index].completed,
    );
    tasks[index] = task;
    return task;
  }

  @override
  Future<StudyTask> setCompleted(String id, bool completed) async {
    final index = tasks.indexWhere((item) => item.id == id);
    final old = tasks[index];
    final task = StudyTask(
      id: old.id,
      title: old.title,
      notes: old.notes,
      subjectId: old.subjectId,
      chapterId: old.chapterId,
      priority: old.priority,
      estimatedMinutes: old.estimatedMinutes,
      dueDate: old.dueDate,
      completed: completed,
    );
    tasks[index] = task;
    return task;
  }

  @override
  Future<void> delete(String id) async =>
      tasks.removeWhere((item) => item.id == id);

  @override
  Future<StudySession> startSession(String taskId) async => activeSession =
      const StudySession(id: 'session-1', taskId: 'task-1', durationSeconds: 0);

  @override
  Future<StudySession> stopSession(String sessionId) async {
    activeSession = null;
    return const StudySession(
        id: 'session-1', taskId: 'task-1', durationSeconds: 60);
  }
}
