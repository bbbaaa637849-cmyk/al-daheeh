import 'dart:async';

import 'package:api_client/api_client.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:student_mobile/features/catalog/domain/catalog_entities.dart';
import 'package:student_mobile/features/catalog/presentation/catalog_controller.dart';
import 'package:student_mobile/features/questions/domain/question_entities.dart';
import 'package:student_mobile/features/quizzes/domain/quiz_entities.dart';
import 'package:student_mobile/features/quizzes/domain/quiz_repository.dart';
import 'package:student_mobile/features/quizzes/presentation/quiz_attempt_screen.dart';
import 'package:student_mobile/features/quizzes/presentation/quiz_controller.dart';
import 'package:student_mobile/features/quizzes/presentation/quiz_list_screen.dart';
import 'package:student_mobile/l10n/generated/app_localizations.dart';

void main() {
  testWidgets('lists a published quiz and starts its server attempt', (
    tester,
  ) async {
    final repository = _QuizFake();
    await tester.pumpWidget(_app(repository, const QuizListScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Algebra checkpoint'), findsOneWidget);
    expect(find.textContaining('15 min'), findsOneWidget);
    await tester.tap(find.byKey(const Key('start-quiz-quiz-1')));
    await tester.pumpAndSettle();
    expect(
        tester
            .widget<FilledButton>(find.byKey(const Key('confirmStartQuiz')))
            .onPressed,
        isNull);
    await tester.tap(find.byKey(const Key('quizInstructionsCheckbox')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('confirmStartQuiz')));
    await tester.pumpAndSettle();

    expect(repository.startedQuizId, 'quiz-1');
    expect(find.text('What is two plus two?'), findsOneWidget);
    expect(find.text('Adding two and two gives four.'), findsNothing);
  });

  testWidgets('completed tab loads the saved server result', (tester) async {
    final repository = _QuizFake();
    await tester.pumpWidget(_app(repository, const QuizListScreen()));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('quiz-tab-completed')));
    await tester.pumpAndSettle();
    expect(find.textContaining('25%'), findsOneWidget);
    await tester.tap(find.byKey(const Key('review-quiz-quiz-1')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('quizResultPercentage')), findsOneWidget);
    expect(repository.reviewedAttemptId, 'submitted-attempt-1');
  });

  testWidgets('start reports real network failure without opening an attempt',
      (tester) async {
    final repository = _QuizFake()
      ..startError = ApiException.network('offline', Exception('offline'));
    await tester.pumpWidget(_app(repository, const QuizListScreen()));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('start-quiz-quiz-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('quizInstructionsCheckbox')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('confirmStartQuiz')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.textContaining('Could not reach the server'), findsOneWidget);
    expect(find.text('What is two plus two?'), findsNothing);
  });

  testWidgets('cross-device conflict shows session management action',
      (tester) async {
    final repository = _QuizFake()
      ..startError = ApiException.response(
        statusCode: 409,
        problem: const ApiProblem(
          type: 'about:blank',
          title: 'Conflict',
          status: 409,
          code: 'quiz_active_on_another_session',
          detail: 'Already active',
          requestId: 'test',
        ),
      );
    await tester.pumpWidget(_app(repository, const QuizListScreen()));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('start-quiz-quiz-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('quizInstructionsCheckbox')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('confirmStartQuiz')));
    await tester.pumpAndSettle();
    expect(find.text('Manage sessions'), findsOneWidget);
    expect(find.textContaining('another device'), findsOneWidget);
  });

  testWidgets('Arabic dark instructions keep the gated start control',
      (tester) async {
    final repository = _QuizFake();
    await tester.pumpWidget(_app(repository, const QuizListScreen(),
        locale: const Locale('ar'), themeMode: ThemeMode.dark));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('start-quiz-quiz-1')));
    await tester.pumpAndSettle();
    expect(find.text('تعليمات الاختبار'), findsOneWidget);
    expect(
        Directionality.of(
            tester.element(find.byKey(const Key('confirmStartQuiz')))),
        TextDirection.rtl);
    expect(
        tester
            .widget<FilledButton>(find.byKey(const Key('confirmStartQuiz')))
            .onPressed,
        isNull);
  });

  testWidgets(
      'search, subject and status filters request matching server pages',
      (tester) async {
    final repository = _QuizFake();
    await tester.pumpWidget(_app(repository, const QuizListScreen(),
        subjects: const [
          CatalogNamedItem(id: 'math', name: 'Math', description: null)
        ]));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Math'));
    await tester.pumpAndSettle();
    expect(repository.lastSubjectId, 'math');
    await tester.tap(find.byTooltip('Search exams...'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('quizSearch')), 'Algebra');
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();
    expect(repository.lastQuery, 'Algebra');
    await tester.tap(find.byKey(const Key('quiz-tab-upcoming')));
    await tester.pumpAndSettle();
    expect(repository.lastStatus, 'upcoming');
    expect(
        find.text('There are no scheduled exams right now.'), findsOneWidget);
    expect(find.byKey(const Key('start-quiz-quiz-1')), findsNothing);
  });

  testWidgets('loading cards and retry reflect the real request state',
      (tester) async {
    final repository = _QuizFake();
    final pending = Completer<QuizPage>();
    repository.pendingPage = pending.future;
    await tester.pumpWidget(_app(repository, const QuizListScreen()));
    await tester.pump();
    expect(find.byKey(const Key('quizSkeleton')), findsAtLeastNWidgets(2));
    pending.completeError(Exception('server failed'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Quizzes could not be loaded'), findsOneWidget);
    repository.pendingPage = null;
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(find.text('Algebra checkpoint'), findsOneWidget);
  });

  testWidgets('phone width keeps the exam card and instructions usable',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    final repository = _QuizFake();
    await tester.pumpWidget(_app(repository, const QuizListScreen()));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('start-quiz-quiz-1')), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(find.byKey(const Key('start-quiz-quiz-1')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('confirmStartQuiz')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('scheduled exam shows its real start time and cannot be opened',
      (tester) async {
    final repository = _QuizFake()..showUpcoming = true;
    await tester.pumpWidget(_app(repository, const QuizListScreen()));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('quiz-tab-upcoming')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Starts'), findsOneWidget);
    expect(find.byIcon(Icons.lock_outline_rounded), findsOneWidget);
    expect(find.byKey(const Key('start-quiz-quiz-1')), findsNothing);
    expect(repository.startedQuizId, isNull);
  });

  testWidgets('saves answers and shows only the server-calculated result', (
    tester,
  ) async {
    final repository = _QuizFake();
    await tester.pumpWidget(
      _app(repository, QuizAttemptScreen(attempt: _activeAttempt)),
    );
    await tester.pumpAndSettle();

    expect(find.text('Adding two and two gives four.'), findsNothing);
    await tester.tap(find.byKey(const Key('quiz-option-b')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('nextQuizQuestion')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('quizTextAnswer')), 'Cairo');
    await tester.tap(find.byKey(const Key('submitQuiz')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('confirmSubmitQuiz')));
    await tester.pumpAndSettle();

    expect(repository.answers['attempt-question-1'], 'b');
    expect(repository.answers['attempt-question-2'], 'Cairo');
    expect(repository.submitCalls, 1);
    expect(find.byKey(const Key('quizResultPercentage')), findsOneWidget);
    expect(find.text('25%'), findsOneWidget);

    final review = find.byKey(
      const Key('quiz-review-attempt-question-1'),
    );
    await tester.scrollUntilVisible(
      review,
      300,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(review);
    await tester.pumpAndSettle();
    expect(find.text('Adding two and two gives four.'), findsOneWidget);
  });
}

Widget _app(QuizRepository repository, Widget home,
    {Locale locale = const Locale('en'),
    ThemeMode themeMode = ThemeMode.light,
    List<CatalogNamedItem> subjects = const []}) {
  return ProviderScope(
    overrides: [
      quizRepositoryProvider.overrideWithValue(repository),
      contentLocaleProvider.overrideWithValue('en'),
      subjectsProvider.overrideWith((ref) async => subjects),
    ],
    child: MaterialApp(
      locale: locale,
      themeMode: themeMode,
      theme: ThemeData.light(),
      darkTheme: ThemeData.dark(),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      home: home,
    ),
  );
}

final class _QuizFake implements QuizRepository {
  final answers = <String, Object>{};
  String? startedQuizId;
  String? reviewedAttemptId;
  Object? startError;
  Future<QuizPage>? pendingPage;
  String? lastStatus;
  String? lastSubjectId;
  String? lastQuery;
  bool showUpcoming = false;
  var submitCalls = 0;

  @override
  Future<QuizPage> listQuizzes({
    required String locale,
    String? subjectId,
    String? chapterId,
    String? status,
    String? query,
    String? cursor,
    int limit = 20,
  }) async {
    lastStatus = status;
    lastSubjectId = subjectId;
    lastQuery = query;
    if (pendingPage case final pending?) return pending;
    return QuizPage(
      items: status == 'upcoming'
          ? showUpcoming
              ? [
                  QuizSummary(
                    id: 'quiz-1',
                    revisionId: 'quiz-revision-1',
                    subjectId: 'math',
                    chapterId: null,
                    title: 'Future exam',
                    description: '',
                    timeLimitMinutes: 15,
                    numberOfQuestions: 2,
                    randomizeQuestions: false,
                    randomizeOptions: false,
                    passingScorePercentage: 60,
                    startsAt: DateTime.utc(2026, 12, 1, 18),
                  )
                ]
              : const []
          : status == 'completed'
              ? const [
                  QuizSummary(
                    id: 'quiz-1',
                    revisionId: 'quiz-revision-1',
                    subjectId: 'math',
                    chapterId: null,
                    title: 'Algebra checkpoint',
                    description: '',
                    timeLimitMinutes: 15,
                    numberOfQuestions: 2,
                    randomizeQuestions: true,
                    randomizeOptions: true,
                    passingScorePercentage: 60,
                    latestSubmittedAttemptId: 'submitted-attempt-1',
                    latestSubmittedPercentage: 25,
                  )
                ]
              : const [_quiz],
      nextCursor: null,
    );
  }

  @override
  Future<QuizAttempt> startAttempt({
    required String quizId,
    required String locale,
  }) async {
    if (startError case final error?) throw error;
    startedQuizId = quizId;
    return _activeAttempt;
  }

  @override
  Future<QuizAttempt> getAttempt({
    required String attemptId,
    required String locale,
  }) async {
    reviewedAttemptId = attemptId;
    return _submittedAttempt;
  }

  @override
  Future<void> saveAnswer({
    required String attemptId,
    required String attemptQuestionId,
    required Object answer,
  }) async {
    answers[attemptQuestionId] = answer;
  }

  @override
  Future<void> clearAnswer({
    required String attemptId,
    required String attemptQuestionId,
  }) async {
    answers.remove(attemptQuestionId);
  }

  @override
  Future<SubmittedQuizAttempt> submitAttempt({
    required String attemptId,
    required String locale,
  }) async {
    submitCalls += 1;
    return _submittedAttempt;
  }
}

const _quiz = QuizSummary(
  id: 'quiz-1',
  revisionId: 'quiz-revision-1',
  subjectId: 'math',
  chapterId: null,
  title: 'Algebra checkpoint',
  description: 'Check the foundations before the next lesson.',
  timeLimitMinutes: 15,
  numberOfQuestions: 2,
  randomizeQuestions: true,
  randomizeOptions: true,
  passingScorePercentage: 60,
);

final _startedAt = DateTime.utc(2026, 9, 14, 10);
final _deadlineAt = _startedAt.add(const Duration(minutes: 15));

final _activeAttempt = ActiveQuizAttempt(
  id: 'attempt-1',
  quizId: 'quiz-1',
  quizRevisionId: 'quiz-revision-1',
  title: 'Algebra checkpoint',
  startedAt: _startedAt,
  deadlineAt: _deadlineAt,
  remainingSeconds: 900,
  answeredQuestions: 0,
  questions: const [
    QuizQuestion(
      attemptQuestionId: 'attempt-question-1',
      questionId: 'question-1',
      revisionId: 'question-revision-1',
      position: 1,
      subjectId: 'math',
      chapterId: null,
      lessonId: null,
      difficulty: QuestionDifficulty.easy,
      type: QuestionType.multipleChoice,
      text: 'What is two plus two?',
      options: [
        QuestionOption(id: 'option-a', key: 'a', text: 'Three'),
        QuestionOption(id: 'option-b', key: 'b', text: 'Four'),
      ],
      marks: 2,
      savedAnswer: null,
    ),
    QuizQuestion(
      attemptQuestionId: 'attempt-question-2',
      questionId: 'question-2',
      revisionId: 'question-revision-2',
      position: 2,
      subjectId: 'math',
      chapterId: null,
      lessonId: null,
      difficulty: QuestionDifficulty.medium,
      type: QuestionType.shortAnswer,
      text: 'What is the capital of Egypt?',
      options: [],
      marks: 2,
      savedAnswer: null,
    ),
  ],
);

final _submittedAttempt = SubmittedQuizAttempt(
  id: 'attempt-1',
  quizId: 'quiz-1',
  quizRevisionId: 'quiz-revision-1',
  title: 'Algebra checkpoint',
  startedAt: _startedAt,
  deadlineAt: _deadlineAt,
  submittedAt: _startedAt.add(const Duration(minutes: 4)),
  result: const QuizResult(
    score: 1,
    maxScore: 4,
    percentage: 25,
    passingScorePercentage: 60,
    passed: false,
    timeSpentSeconds: 240,
    correctAnswers: 1,
    wrongAnswers: 1,
    unansweredQuestions: 0,
    weakTopics: [
      WeakTopic(
        type: 'subject',
        label: 'Mathematics',
        wrongAnswers: 1,
        unansweredQuestions: 0,
        lostMarks: 3,
      ),
    ],
  ),
  review: const [
    QuizReviewItem(
      attemptQuestionId: 'attempt-question-1',
      questionId: 'question-1',
      position: 1,
      type: QuestionType.multipleChoice,
      text: 'What is two plus two?',
      options: [
        QuestionOption(id: 'option-a', key: 'a', text: 'Three'),
        QuestionOption(id: 'option-b', key: 'b', text: 'Four'),
      ],
      submittedAnswer: 'b',
      correctAnswer: 'b',
      isCorrect: true,
      awardedMarks: 1,
      marks: 2,
      explanation: 'Adding two and two gives four.',
    ),
    QuizReviewItem(
      attemptQuestionId: 'attempt-question-2',
      questionId: 'question-2',
      position: 2,
      type: QuestionType.shortAnswer,
      text: 'What is the capital of Egypt?',
      options: [],
      submittedAnswer: 'Cairo',
      correctAnswer: 'Cairo',
      isCorrect: false,
      awardedMarks: 0,
      marks: 2,
      explanation: 'Cairo is the capital city of Egypt.',
    ),
  ],
);
