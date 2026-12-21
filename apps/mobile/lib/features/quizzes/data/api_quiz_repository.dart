import 'package:api_client/api_client.dart';
import 'package:student_mobile/features/questions/domain/question_entities.dart';
import 'package:student_mobile/features/quizzes/domain/quiz_entities.dart';
import 'package:student_mobile/features/quizzes/domain/quiz_repository.dart';

final class ApiQuizRepository implements QuizRepository {
  const ApiQuizRepository(this._client);

  final ApiClient _client;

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
    final page = await _client.listQuizzes(
      locale: locale,
      subjectId: subjectId,
      chapterId: chapterId,
      status: status,
      query: query,
      cursor: cursor,
      limit: limit,
    );
    return QuizPage(
      items: page.items.map(_quiz).toList(growable: false),
      nextCursor: page.nextCursor,
    );
  }

  @override
  Future<QuizAttempt> startAttempt({
    required String quizId,
    required String locale,
  }) async {
    return _attempt(await _client.startQuizAttempt(quizId, locale: locale));
  }

  @override
  Future<QuizAttempt> getAttempt({
    required String attemptId,
    required String locale,
  }) async {
    return _attempt(await _client.getQuizAttempt(attemptId, locale: locale));
  }

  @override
  Future<void> saveAnswer({
    required String attemptId,
    required String attemptQuestionId,
    required Object answer,
  }) async {
    await _client.saveQuizAnswer(
      attemptId: attemptId,
      attemptQuestionId: attemptQuestionId,
      answer: answer,
    );
  }

  @override
  Future<void> clearAnswer({
    required String attemptId,
    required String attemptQuestionId,
  }) async {
    await _client.clearQuizAnswer(
      attemptId: attemptId,
      attemptQuestionId: attemptQuestionId,
    );
  }

  @override
  Future<SubmittedQuizAttempt> submitAttempt({
    required String attemptId,
    required String locale,
  }) async {
    return _submitted(
      await _client.submitQuizAttempt(attemptId, locale: locale),
    );
  }

  QuizSummary _quiz(QuizDto item) => QuizSummary(
        id: item.id,
        revisionId: item.revisionId,
        subjectId: item.subjectId,
        chapterId: item.chapterId,
        title: item.title,
        description: item.description,
        timeLimitMinutes: item.timeLimitMinutes,
        numberOfQuestions: item.numberOfQuestions,
        randomizeQuestions: item.randomizeQuestions,
        randomizeOptions: item.randomizeOptions,
        passingScorePercentage: item.passingScorePercentage,
        startsAt: item.startsAt,
        latestSubmittedAttemptId: item.latestSubmittedAttemptId,
        latestSubmittedPercentage: item.latestSubmittedPercentage,
      );

  QuizAttempt _attempt(QuizAttemptDto item) {
    return switch (item) {
      ActiveQuizAttemptDto active => ActiveQuizAttempt(
          id: active.id,
          quizId: active.quizId,
          quizRevisionId: active.quizRevisionId,
          title: active.title,
          startedAt: active.startedAt,
          deadlineAt: active.deadlineAt,
          remainingSeconds: active.remainingSeconds,
          answeredQuestions: active.answeredQuestions,
          questions: active.questions.map(_question).toList(growable: false),
        ),
      SubmittedQuizAttemptDto submitted => _submitted(submitted),
    };
  }

  SubmittedQuizAttempt _submitted(SubmittedQuizAttemptDto item) =>
      SubmittedQuizAttempt(
        id: item.id,
        quizId: item.quizId,
        quizRevisionId: item.quizRevisionId,
        title: item.title,
        startedAt: item.startedAt,
        deadlineAt: item.deadlineAt,
        submittedAt: item.submittedAt,
        result: QuizResult(
          score: item.result.score,
          maxScore: item.result.maxScore,
          percentage: item.result.percentage,
          passingScorePercentage: item.result.passingScorePercentage,
          passed: item.result.passed,
          timeSpentSeconds: item.result.timeSpentSeconds,
          correctAnswers: item.result.correctAnswers,
          wrongAnswers: item.result.wrongAnswers,
          unansweredQuestions: item.result.unansweredQuestions,
          weakTopics: item.result.weakTopics
              .map(
                (topic) => WeakTopic(
                  type: topic.topicType,
                  label: topic.label,
                  wrongAnswers: topic.wrongAnswers,
                  unansweredQuestions: topic.unansweredQuestions,
                  lostMarks: topic.lostMarks,
                ),
              )
              .toList(growable: false),
        ),
        review: item.review
            .map(
              (review) => QuizReviewItem(
                attemptQuestionId: review.attemptQuestionId,
                questionId: review.questionId,
                position: review.position,
                type: QuestionType.fromApi(review.questionType),
                text: review.questionText,
                options: review.options.map(_option).toList(growable: false),
                submittedAnswer: review.submittedAnswer,
                correctAnswer: review.correctAnswer,
                isCorrect: review.isCorrect,
                awardedMarks: review.awardedMarks,
                marks: review.marks,
                explanation: review.explanation,
              ),
            )
            .toList(growable: false),
      );

  QuizQuestion _question(QuizAttemptQuestionDto item) => QuizQuestion(
        attemptQuestionId: item.attemptQuestionId,
        questionId: item.questionId,
        revisionId: item.revisionId,
        position: item.position,
        subjectId: item.subjectId,
        chapterId: item.chapterId,
        lessonId: item.lessonId,
        difficulty: QuestionDifficulty.values.firstWhere(
          (difficulty) => difficulty.apiValue == item.difficulty,
          orElse: () => throw FormatException(
            'Unknown question difficulty "${item.difficulty}".',
          ),
        ),
        type: QuestionType.fromApi(item.questionType),
        text: item.questionText,
        options: item.options.map(_option).toList(growable: false),
        marks: item.marks,
        savedAnswer: item.savedAnswer,
      );

  QuestionOption _option(QuestionOptionDto item) => QuestionOption(
        id: item.id,
        key: item.key,
        text: item.text,
      );
}
