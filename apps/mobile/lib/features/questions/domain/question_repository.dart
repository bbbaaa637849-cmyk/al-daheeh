import 'package:student_mobile/features/questions/domain/question_entities.dart';

abstract interface class QuestionRepository {
  Future<QuestionPage> listQuestions({
    required String locale,
    String? subjectId,
    String? chapterId,
    QuestionDifficulty? difficulty,
    QuestionType? type,
    String? cursor,
    int limit = 20,
  });

  Future<PracticeResult> submitAnswer({
    required PracticeQuestion question,
    required Object answer,
    required String locale,
  });
}
