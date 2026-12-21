import 'package:api_client/api_client.dart';
import 'package:test/test.dart';

void main() {
  test('student question exposes unit but requires no grading fields', () {
    final question = QuestionDto.fromJson({
      'id': 'q1',
      'revision_id': 'r1',
      'subject_id': 's1',
      'chapter_id': null,
      'lesson_id': null,
      'locale': 'ar',
      'available_locales': ['ar'],
      'difficulty': 'medium',
      'question_type': 'numerical',
      'question_text': 'احسب الجهد',
      'options': <Object>[],
      'marks': 2,
      'unit': 'فولت',
    });
    expect(question.unit, 'فولت');
  });

  test('admin mutation sends private partial-credit rubric', () {
    const input = QuestionMutationInputDto(
      subjectId: 's1',
      chapterId: null,
      lessonId: null,
      difficulty: 'easy',
      questionType: 'short_answer',
      translations: [
        QuestionTranslationInputDto(
          locale: 'en',
          questionText: 'Explain voltage',
          explanation: 'It is potential difference.',
        ),
      ],
      options: [],
      correctAnswer: 'Voltage is potential difference',
      marks: 4,
      partialCreditKeywords: ['voltage', 'potential difference'],
      status: 'published',
    );
    expect(input.toJson()['partial_credit_keywords'],
        ['voltage', 'potential difference']);
  });
}
