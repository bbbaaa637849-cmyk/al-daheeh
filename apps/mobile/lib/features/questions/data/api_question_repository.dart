import 'package:api_client/api_client.dart';
import 'package:student_mobile/features/questions/domain/question_entities.dart';
import 'package:student_mobile/features/questions/domain/question_repository.dart';

final class ApiQuestionRepository implements QuestionRepository {
  const ApiQuestionRepository(this._apiClient);

  final ApiClient _apiClient;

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
    final page = await _apiClient.listQuestions(
      locale: locale,
      subjectId: subjectId,
      chapterId: chapterId,
      difficulty: difficulty?.apiValue,
      questionType: type?.apiValue,
      cursor: cursor,
      limit: limit,
    );
    return QuestionPage(
      items: page.items.map(_question).toList(growable: false),
      nextCursor: page.nextCursor,
    );
  }

  @override
  Future<PracticeResult> submitAnswer({
    required PracticeQuestion question,
    required Object answer,
    required String locale,
  }) async {
    final result = await _apiClient.submitQuestionAnswer(
      questionId: question.id,
      revisionId: question.revisionId,
      answer: answer,
      locale: locale,
    );
    return PracticeResult(
      isCorrect: result.isCorrect,
      awardedMarks: result.awardedMarks,
      marks: result.marks,
      correctAnswer: result.correctAnswer,
      explanation: result.explanation,
    );
  }

  PracticeQuestion _question(QuestionDto item) {
    return PracticeQuestion(
      id: item.id,
      revisionId: item.revisionId,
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
      options: item.options
          .map(
            (option) => QuestionOption(
              id: option.id,
              key: option.key,
              text: option.text,
            ),
          )
          .toList(growable: false),
      marks: item.marks,
      unit: item.unit,
    );
  }
}
