import 'dart:async';

import 'package:api_client/api_client.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:student_mobile/features/calculator/data/secure_calculation_history.dart';
import 'package:student_mobile/features/calculator/presentation/calculator_providers.dart';
import 'package:student_mobile/features/progress/data/progress_repository.dart';
import 'package:student_mobile/features/progress/presentation/progress_dashboard_screen.dart';
import 'package:student_mobile/l10n/generated/app_localizations.dart';

void main() {
  testWidgets('shows stored statistics and empty states', (tester) async {
    final repository = _FakeProgressRepository();
    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('progressReadingRing')), findsOneWidget);
    expect(find.text('My progress'), findsWidgets);
    expect(find.text('1'), findsWidgets);
    expect(find.text('50.0%'), findsWidgets);
    await tester.scrollUntilVisible(
        find.text('No published subjects yet.'), 250);
    expect(find.text('No published subjects yet.'), findsOneWidget);
    await tester.scrollUntilVisible(
        find.text('No submitted quizzes yet.'), 250);
    expect(find.text('No submitted quizzes yet.'), findsOneWidget);
  });

  testWidgets('loading and error can be retried', (tester) async {
    final repository = _FakeProgressRepository();
    repository.pending = Completer<ProgressDashboardDto>();
    await tester.pumpWidget(_app(repository));
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsWidgets);
    repository.pending!.completeError(StateError('unavailable'));
    await tester.pumpAndSettle();
    expect(find.text('Could not load your progress.'), findsOneWidget);
    repository.pending = null;
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(find.text('Books opened'), findsOneWidget);
  });

  testWidgets('Arabic dashboard uses RTL', (tester) async {
    await tester.pumpWidget(
        _app(_FakeProgressRepository(), locale: const Locale('ar')));
    await tester.pumpAndSettle();
    expect(find.text('تقدمي الدراسي'), findsWidgets);
    expect(
        tester
            .widget<Directionality>(find.byType(Directionality).first)
            .textDirection,
        TextDirection.rtl);
  });

  testWidgets('shows subject, quiz, and weak-topic evidence', (tester) async {
    final repository = _FakeProgressRepository()..data = _activitySnapshot();
    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Mathematics'), 250);
    expect(find.text('Mathematics'), findsOneWidget);
    expect(find.text('1 of 2 published lessons completed'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Algebra checkpoint'), 250);
    expect(find.text('Algebra checkpoint'), findsOneWidget);
    expect(find.byKey(const Key('progressQuizTrend')), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Algebra'), 250);
    expect(find.text('4 answered · 3 wrong'), findsOneWidget);
  });

  testWidgets('loads another real subject page on demand', (tester) async {
    final repository = _FakeProgressRepository()
      ..data = _activitySnapshot(total: 2, nextOffset: 1)
      ..nextPage = ProgressDashboardDto(
        overview: _snapshot().overview,
        subjects: const [
          SubjectProgressDto(
            subjectId: 'physics',
            subjectName: 'Physics',
            completedLessons: 0,
            availableLessons: 1,
            booksOpened: 0,
            readingDocuments: 0,
            readingAveragePercent: null,
            quizAttempts: 0,
            quizAveragePercent: null,
            questionsSolved: 0,
            correctAnswers: 0,
            wrongAnswers: 0,
            studyDurationSeconds: 0,
          ),
        ],
        subjectsTotal: 2,
        subjectsNextOffset: null,
        weekStart: '2026-10-12',
        weeklyStudy: _snapshot().weeklyStudy,
        recentQuizzes: const [],
        weakTopics: const [],
      );
    await tester.pumpWidget(_app(repository));
    await tester.pumpAndSettle();
    final loadMore = find.byKey(const Key('progressLoadMoreSubjects'));
    await tester.scrollUntilVisible(loadMore, 250);
    await tester.drag(find.byType(ListView), const Offset(0, -250));
    await tester.ensureVisible(loadMore);
    await tester.pumpAndSettle();
    await tester.tap(loadMore);
    await tester.pumpAndSettle();
    expect(find.text('Physics'), findsOneWidget);
    expect(find.text('Showing 2 of 2 subjects'), findsOneWidget);
    expect(find.byKey(const Key('progressLoadMoreSubjects')), findsNothing);
  });
}

Widget _app(_FakeProgressRepository repository,
    {Locale locale = const Locale('en')}) {
  return ProviderScope(
    overrides: [
      progressRepositoryProvider.overrideWithValue(repository),
      calculationHistoryStoreProvider.overrideWithValue(
          SecureCalculationHistory(storage: _MemoryStorage())),
    ],
    child: MaterialApp(
      locale: locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      home: const ProgressDashboardScreen(userId: 'student-1'),
    ),
  );
}

final class _FakeProgressRepository implements ProgressRepository {
  Completer<ProgressDashboardDto>? pending;
  ProgressDashboardDto? data;
  ProgressDashboardDto? nextPage;

  @override
  Future<ProgressDashboardDto> dashboard(String locale,
          {int subjectOffset = 0}) =>
      subjectOffset > 0
          ? Future.value(nextPage ?? _snapshot())
          : pending?.future ?? Future.value(data ?? _snapshot());

  @override
  Future<LessonCompletionDto> lessonCompletion(String contentId) async =>
      LessonCompletionDto(
          contentId: contentId, completed: false, completedAt: null);

  @override
  Future<LessonCompletionDto> setLessonCompletion(
          String contentId, bool value) async =>
      LessonCompletionDto(
          contentId: contentId, completed: value, completedAt: null);
}

ProgressDashboardDto _snapshot() => ProgressDashboardDto.fromJson({
      'overview': {
        'books_opened': 1,
        'reading_documents': 1,
        'reading_average_percent': 50.0,
        'completed_lessons': 0,
        'quiz_attempts': 0,
        'quiz_average_percent': null,
        'questions_solved': 0,
        'correct_answers': 0,
        'wrong_answers': 0,
        'study_sessions': 1,
        'study_duration_seconds': 90,
        'ai_usage_count': 0,
      },
      'subjects': <Object?>[],
      'subjects_total': 0,
      'subjects_next_offset': null,
      'week_start': '2026-10-12',
      'weekly_study': [
        for (var day = 12; day <= 18; day++)
          {
            'day': '2026-10-$day',
            'study_duration_seconds': day == 12 ? 90 : 0,
            'sessions': day == 12 ? 1 : 0,
          },
      ],
      'recent_quizzes': <Object?>[],
      'weak_topics': <Object?>[],
    });

ProgressDashboardDto _activitySnapshot({int total = 1, int? nextOffset}) =>
    ProgressDashboardDto(
      overview: _snapshot().overview,
      subjects: const [
        SubjectProgressDto(
          subjectId: 'math',
          subjectName: 'Mathematics',
          completedLessons: 1,
          availableLessons: 2,
          booksOpened: 1,
          readingDocuments: 1,
          readingAveragePercent: 50,
          quizAttempts: 1,
          quizAveragePercent: 75,
          questionsSolved: 4,
          correctAnswers: 1,
          wrongAnswers: 3,
          studyDurationSeconds: 90,
        ),
      ],
      subjectsTotal: total,
      subjectsNextOffset: nextOffset,
      weekStart: '2026-10-12',
      weeklyStudy: _snapshot().weeklyStudy,
      recentQuizzes: [
        QuizPerformanceDto(
          attemptId: 'attempt-1',
          quizId: 'quiz-1',
          title: 'Algebra checkpoint',
          percentage: 75,
          passed: true,
          submittedAt: DateTime.utc(2026, 10, 12),
          timeSpentSeconds: 120,
        ),
      ],
      weakTopics: const [
        ProgressWeakTopicDto(
          subjectId: 'math',
          chapterId: 'algebra',
          subjectName: 'Mathematics',
          chapterName: 'Algebra',
          questionsSolved: 4,
          correctAnswers: 1,
          wrongAnswers: 3,
          accuracyPercent: 25,
        ),
      ],
    );

final class _MemoryStorage implements CalculationHistoryStorage {
  @override
  Future<String?> read(String key) async => null;

  @override
  Future<void> write(String key, String value) async {}

  @override
  Future<void> delete(String key) async {}
}
