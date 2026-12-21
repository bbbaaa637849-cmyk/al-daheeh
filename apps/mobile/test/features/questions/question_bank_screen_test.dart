import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:student_mobile/features/catalog/domain/catalog_entities.dart';
import 'package:student_mobile/features/catalog/domain/catalog_repository.dart';
import 'package:student_mobile/features/catalog/presentation/catalog_controller.dart';
import 'package:student_mobile/features/questions/domain/question_entities.dart';
import 'package:student_mobile/features/questions/domain/question_repository.dart';
import 'package:student_mobile/features/questions/presentation/question_bank_controller.dart';
import 'package:student_mobile/features/questions/presentation/question_bank_screen.dart';
import 'package:student_mobile/l10n/generated/app_localizations.dart';

void main() {
  testWidgets('shows explanations only after the server checks an answer', (
    tester,
  ) async {
    final questions = _QuestionFake();
    await tester.pumpWidget(_app(questions));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('question-question-1')), findsOneWidget);
    expect(find.text('Adding two and two gives four.'), findsNothing);

    await tester.tap(find.byKey(const Key('question-question-1')));
    await tester.pumpAndSettle();
    expect(find.text('Adding two and two gives four.'), findsNothing);
    await tester.tap(find.byKey(const Key('question-option-b')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('submitQuestionAnswer')));
    await tester.pumpAndSettle();

    expect(questions.submittedAnswer, 'b');
    expect(find.text('Correct answer'), findsWidgets);
    expect(find.text('Adding two and two gives four.'), findsOneWidget);
  });

  testWidgets(
      'multiple choice labels align to the reading start in LTR and RTL',
      (tester) async {
    final questions = _QuestionFake();
    await tester.pumpWidget(_app(questions, locale: const Locale('en')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('question-question-1')));
    await tester.pumpAndSettle();
    final card = find.byKey(const Key('question-option-a'));
    final label = find.text('A. Three');
    expect(label, findsOneWidget);
    expect(tester.getTopLeft(label).dx, lessThan(tester.getCenter(card).dx));

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(_app(questions, locale: const Locale('ar')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('question-question-1')));
    await tester.pumpAndSettle();
    expect(
        tester.getTopRight(label).dx, greaterThan(tester.getCenter(card).dx));
  });

  testWidgets('applies difficulty filters and loads the next server page', (
    tester,
  ) async {
    final questions = _QuestionFake();
    await tester.pumpWidget(_app(questions));
    await tester.pumpAndSettle();

    final container = ProviderScope.containerOf(
      tester.element(find.byType(QuestionBankScreen)),
    );
    await container.read(questionBankControllerProvider.notifier).loadMore();
    await tester.pumpAndSettle();
    expect(questions.cursors, contains('next-page'));

    await tester.ensureVisible(find.widgetWithText(ChoiceChip, 'Hard'));
    await tester.tap(find.widgetWithText(ChoiceChip, 'Hard'));
    await tester.pumpAndSettle();
    expect(questions.lastDifficulty, QuestionDifficulty.hard);
  });

  testWidgets('true false choice stays neutral until server submission',
      (tester) async {
    final questions = _QuestionFake()..firstQuestion = _trueFalseQuestion;
    await tester.pumpWidget(_app(questions));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('question-question-tf')));
    await tester.pumpAndSettle();
    expect(find.text('Adding two and two gives four.'), findsNothing);
    final submit = tester
        .widget<FilledButton>(find.byKey(const Key('submitQuestionAnswer')));
    expect(submit.onPressed, isNull);
    await tester.tap(find.byKey(const Key('practiceTrueFalse-true')));
    await tester.pump();
    expect(questions.submittedAnswer, isNull);
    final card = tester.widget<Material>(find
        .descendant(
          of: find.byKey(const Key('practiceTrueFalse-true')),
          matching: find.byType(Material),
        )
        .first);
    expect(card.color, isNot(Colors.green));
    await tester.tap(find.byKey(const Key('submitQuestionAnswer')));
    await tester.pumpAndSettle();
    expect(questions.submittedAnswer, true);
  });

  testWidgets('short answer shows partial score only after grading',
      (tester) async {
    final questions = _QuestionFake()
      ..firstQuestion = _shortQuestion
      ..result = const PracticeResult(
        isCorrect: false,
        awardedMarks: 1,
        marks: 3,
        correctAnswer: 'Cairo is the capital of Egypt',
        explanation: 'Cairo is the capital city.',
      );
    await tester.pumpWidget(_app(questions));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('question-question-2')));
    await tester.pumpAndSettle();
    expect(find.text('Cairo is the capital city.'), findsNothing);
    await tester.enterText(
        find.byKey(const Key('practiceShortAnswer')), 'Cairo');
    await tester.pump();
    await tester.tap(find.byKey(const Key('submitQuestionAnswer')));
    await tester.pumpAndSettle();
    expect(questions.submittedAnswer, 'Cairo');
    expect(find.text('Partly correct'), findsOneWidget);
    expect(find.text('Cairo is the capital city.'), findsOneWidget);
  });

  testWidgets('numerical answer accepts Arabic digits and keeps unit private',
      (tester) async {
    final questions = _QuestionFake()..firstQuestion = _numericQuestion;
    await tester.pumpWidget(_app(questions, dark: true));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('question-question-num')));
    await tester.pumpAndSettle();
    expect(find.text('V'), findsOneWidget);
    expect(find.text('Adding two and two gives four.'), findsNothing);
    await tester.enterText(
        find.byKey(const Key('practiceNumericalAnswer')), '١٠');
    await tester.pump();
    await tester.tap(find.byKey(const Key('submitQuestionAnswer')));
    await tester.pumpAndSettle();
    expect(questions.submittedAnswer, 10);
  });

  testWidgets('Arabic RTL question fits a narrow phone', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    final questions = _QuestionFake()..firstQuestion = _trueFalseQuestion;
    await tester.pumpWidget(_app(questions, locale: const Locale('ar')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('question-question-tf')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('practiceTrueFalse-true')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('failed submission keeps answer for retry', (tester) async {
    final questions = _QuestionFake()..failOnce = true;
    await tester.pumpWidget(_app(questions));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('question-question-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('question-option-b')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('submitQuestionAnswer')));
    await tester.pumpAndSettle();
    expect(find.text('Retry'), findsOneWidget);
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(questions.submittedAnswer, 'b');
    expect(find.text('Adding two and two gives four.'), findsOneWidget);
  });

  testWidgets('type tabs request the matching server filter', (tester) async {
    final questions = _QuestionFake();
    await tester.pumpWidget(_app(questions));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('question-question-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('practiceType-short_answer')));
    await tester.pumpAndSettle();
    final container = ProviderScope.containerOf(
        tester.element(find.byKey(const Key('practiceType-short_answer'))));
    final filtered = container.read(questionBankControllerProvider);
    expect(filtered.questions, isNotEmpty,
        reason:
            'type=${filtered.type} loading=${filtered.loading} error=${filtered.error} cursors=${questions.cursors}');
    await tester.pumpAndSettle();
    expect(questions.lastType, QuestionType.shortAnswer);
    expect(find.byKey(const Key('practiceShortAnswer')), findsOneWidget,
        reason: tester
            .widgetList<Text>(find.byType(Text))
            .map((item) => item.data)
            .join(' | '));
  });
}

Widget _app(_QuestionFake questions, {bool dark = false, Locale? locale}) {
  return ProviderScope(
    overrides: [
      questionRepositoryProvider.overrideWithValue(questions),
      catalogRepositoryProvider.overrideWithValue(const _CatalogFake()),
      contentLocaleProvider.overrideWithValue('en'),
    ],
    child: MaterialApp(
      locale: locale,
      theme: dark ? ThemeData.dark() : ThemeData.light(),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      home: QuestionBankScreen(),
    ),
  );
}

final class _QuestionFake implements QuestionRepository {
  PracticeQuestion? firstQuestion;
  PracticeResult? result;
  bool failOnce = false;
  Object? submittedAnswer;
  QuestionDifficulty? lastDifficulty;
  QuestionType? lastType;
  final cursors = <String?>[];

  @override
  Future<QuestionPage> listQuestions({
    required String locale,
    String? subjectId,
    String? chapterId,
    QuestionDifficulty? difficulty,
    QuestionType? type,
    String? cursor,
    int limit = 20,
  }) async {
    lastDifficulty = difficulty;
    lastType = type;
    cursors.add(cursor);
    if (cursor == 'next-page') {
      return const QuestionPage(items: [_shortQuestion], nextCursor: null);
    }
    return QuestionPage(
      items: [
        firstQuestion ??
            (type == QuestionType.shortAnswer
                ? _shortQuestion
                : _multipleChoiceQuestion)
      ],
      nextCursor: 'next-page',
    );
  }

  @override
  Future<PracticeResult> submitAnswer({
    required PracticeQuestion question,
    required Object answer,
    required String locale,
  }) async {
    submittedAnswer = answer;
    if (failOnce) {
      failOnce = false;
      throw StateError('Temporary network failure');
    }
    return result ??
        const PracticeResult(
          isCorrect: true,
          awardedMarks: 2,
          marks: 2,
          correctAnswer: 'b',
          explanation: 'Adding two and two gives four.',
        );
  }
}

const _multipleChoiceQuestion = PracticeQuestion(
  id: 'question-1',
  revisionId: 'revision-1',
  subjectId: 'math',
  chapterId: null,
  lessonId: null,
  difficulty: QuestionDifficulty.medium,
  type: QuestionType.multipleChoice,
  text: 'What is two plus two?',
  options: [
    QuestionOption(id: 'option-a', key: 'a', text: 'Three'),
    QuestionOption(id: 'option-b', key: 'b', text: 'Four'),
  ],
  marks: 2,
);

const _shortQuestion = PracticeQuestion(
  id: 'question-2',
  revisionId: 'revision-2',
  subjectId: 'math',
  chapterId: null,
  lessonId: null,
  difficulty: QuestionDifficulty.hard,
  type: QuestionType.shortAnswer,
  text: 'Name the capital of Egypt.',
  options: [],
  marks: 3,
);

const _trueFalseQuestion = PracticeQuestion(
  id: 'question-tf',
  revisionId: 'revision-tf',
  subjectId: 'math',
  chapterId: null,
  lessonId: null,
  difficulty: QuestionDifficulty.easy,
  type: QuestionType.trueFalse,
  text: 'Two is even.',
  options: [],
  marks: 2,
);

const _numericQuestion = PracticeQuestion(
  id: 'question-num',
  revisionId: 'revision-num',
  subjectId: 'math',
  chapterId: null,
  lessonId: null,
  difficulty: QuestionDifficulty.medium,
  type: QuestionType.numerical,
  text: 'Calculate the voltage.',
  options: [],
  marks: 2,
  unit: 'V',
);

final class _CatalogFake implements CatalogRepository {
  const _CatalogFake();

  @override
  Future<CatalogPage<CatalogNamedItem>> listSubjects({
    required String locale,
  }) async {
    return const CatalogPage(
      items: [
        CatalogNamedItem(
          id: 'math',
          name: 'Mathematics',
          description: null,
        ),
      ],
      nextCursor: null,
    );
  }

  @override
  Future<CatalogPage<CatalogNamedItem>> listCategories({
    required String locale,
  }) async =>
      const CatalogPage(items: [], nextCursor: null);

  @override
  Future<CatalogPage<CatalogNamedItem>> listChapters({
    required String subjectId,
    required String locale,
  }) async =>
      const CatalogPage(items: [], nextCursor: null);

  @override
  Future<CatalogPage<CatalogContent>> listContent({
    required String locale,
    String? kind,
    String? subjectId,
    String? chapterId,
    String? categoryId,
    String? query,
  }) async =>
      const CatalogPage(items: [], nextCursor: null);

  @override
  Future<CatalogContent> getContent({
    required String contentId,
    required String locale,
  }) =>
      throw StateError('No content');

  @override
  Future<CatalogLibrary> getLibrary({required String locale}) async =>
      const CatalogLibrary(favorites: [], recent: []);

  @override
  Future<CatalogPage<CatalogContent>> listFavoritesPage({
    required String locale,
    String? kind,
    String? query,
    String? cursor,
    int limit = 25,
  }) async =>
      const CatalogPage(items: [], nextCursor: null);

  @override
  Future<CatalogPage<CatalogContent>> listRecentPage({
    required String locale,
    String? query,
    String? cursor,
    int limit = 25,
  }) async =>
      const CatalogPage(items: [], nextCursor: null);

  @override
  Future<void> setFavorite({
    required String contentId,
    required bool favorite,
  }) async {}
}
