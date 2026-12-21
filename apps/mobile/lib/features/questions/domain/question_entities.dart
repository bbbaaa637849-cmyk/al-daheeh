enum QuestionDifficulty {
  easy('easy'),
  medium('medium'),
  hard('hard');

  const QuestionDifficulty(this.apiValue);
  final String apiValue;
}

enum QuestionType {
  multipleChoice('multiple_choice'),
  trueFalse('true_false'),
  numerical('numerical'),
  shortAnswer('short_answer');

  const QuestionType(this.apiValue);
  final String apiValue;

  static QuestionType fromApi(String value) {
    return values.firstWhere(
      (item) => item.apiValue == value,
      orElse: () => throw FormatException('Unknown question type "$value".'),
    );
  }
}

final class QuestionOption {
  const QuestionOption({
    required this.id,
    required this.key,
    required this.text,
  });

  final String id;
  final String key;
  final String text;
}

final class PracticeQuestion {
  const PracticeQuestion({
    required this.id,
    required this.revisionId,
    required this.subjectId,
    required this.chapterId,
    required this.lessonId,
    required this.difficulty,
    required this.type,
    required this.text,
    required this.options,
    required this.marks,
    this.unit,
  });

  final String id;
  final String revisionId;
  final String subjectId;
  final String? chapterId;
  final String? lessonId;
  final QuestionDifficulty difficulty;
  final QuestionType type;
  final String text;
  final List<QuestionOption> options;
  final int marks;
  final String? unit;
}

final class QuestionPage {
  const QuestionPage({required this.items, required this.nextCursor});

  final List<PracticeQuestion> items;
  final String? nextCursor;
}

final class PracticeResult {
  const PracticeResult({
    required this.isCorrect,
    required this.awardedMarks,
    required this.marks,
    required this.correctAnswer,
    required this.explanation,
  });

  final bool isCorrect;
  final int awardedMarks;
  final int marks;
  final Object correctAnswer;
  final String explanation;
}
