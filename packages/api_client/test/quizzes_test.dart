import 'dart:convert';

import 'package:api_client/api_client.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:test/test.dart';

void main() {
  test('lists quizzes and parses an active attempt without answer keys',
      () async {
    final transport = MockClient((request) async {
      expect(request.headers['Authorization'], 'Bearer student-token');
      if (request.url.path == '/api/v1/quizzes') {
        expect(request.url.queryParameters['locale'], 'ar');
        expect(request.url.queryParameters['status'], 'completed');
        expect(request.url.queryParameters['q'], 'جبر');
        expect(request.url.queryParameters['subject_id'], 'subject-1');
        return _json({
          'items': [
            {
              ..._quiz(),
              'latest_submitted_attempt_id': 'attempt-1',
              'latest_submitted_percentage': 85.5,
            }
          ],
          'next_cursor': null
        });
      }
      expect(request.method, 'POST');
      expect(request.url.path, '/api/v1/quizzes/quiz-1/attempts');
      return _json(_activeAttempt(), status: 201);
    });
    final client = _client(transport)..setAccessToken('student-token');

    final page = await client.listQuizzes(
      locale: 'ar',
      subjectId: 'subject-1',
      status: 'completed',
      query: 'جبر',
    );
    final attempt = await client.startQuizAttempt('quiz-1', locale: 'ar');

    expect(page.items.single.title, 'اختبار الجبر');
    expect(page.items.single.latestSubmittedAttemptId, 'attempt-1');
    expect(page.items.single.latestSubmittedPercentage, 85.5);
    expect(page.items.single.startsAt, DateTime.utc(2026, 12, 1, 18));
    expect(attempt, isA<ActiveQuizAttemptDto>());
    final active = attempt as ActiveQuizAttemptDto;
    expect(active.remainingSeconds, 300);
    expect(active.questions.single.questionText, 'ما ناتج ٢ + ٢؟');
    expect(active.questions.single.savedAnswer, isNull);
    client.close();
  });

  test('saves answers and parses server-calculated result and review',
      () async {
    final transport = MockClient((request) async {
      if (request.method == 'PUT') {
        expect(
          request.url.path,
          '/api/v1/quiz-attempts/attempt-1/answers/attempt-question-1',
        );
        expect(jsonDecode(request.body), {'answer': 'b'});
        return _json({
          'attempt_question_id': 'attempt-question-1',
          'saved_at': '2026-09-14T10:01:00Z',
        });
      }
      expect(request.url.path, '/api/v1/quiz-attempts/attempt-1/submit');
      return _json(_submittedAttempt());
    });
    final client = _client(transport)..setAccessToken('student-token');

    final receipt = await client.saveQuizAnswer(
      attemptId: 'attempt-1',
      attemptQuestionId: 'attempt-question-1',
      answer: 'b',
    );
    final submitted = await client.submitQuizAttempt(
      'attempt-1',
      locale: 'en',
    );

    expect(receipt.attemptQuestionId, 'attempt-question-1');
    expect(submitted.result.score, 2);
    expect(submitted.result.percentage, 100);
    expect(submitted.result.weakTopics, isEmpty);
    expect(submitted.review.single.correctAnswer, 'b');
    expect(submitted.review.single.explanation, 'Two plus two is four.');
    client.close();
  });

  test('serializes admin quiz settings and question IDs', () async {
    final transport = MockClient((request) async {
      expect(request.method, 'POST');
      expect(request.url.path, '/api/v1/admin/quizzes');
      final body = jsonDecode(request.body) as Map<String, Object?>;
      expect(body['time_limit_minutes'], 15);
      expect(body['number_of_questions'], 1);
      expect(body['randomize_questions'], true);
      expect(body['passing_score_percentage'], 70);
      expect(body['starts_at'], '2026-12-01T18:00:00.000Z');
      expect(body['question_ids'], ['question-1']);
      return _json(_adminQuiz(), status: 201);
    });
    final client = _client(transport)..setAccessToken('admin-token');

    final quiz = await client.createAdminQuiz(
      QuizMutationInputDto(
        subjectId: 'subject-1',
        chapterId: null,
        translations: [
          QuizTranslationInputDto(locale: 'en', title: 'Algebra quiz'),
        ],
        timeLimitMinutes: 15,
        numberOfQuestions: 1,
        randomizeQuestions: true,
        randomizeOptions: true,
        passingScorePercentage: 70,
        startsAt: DateTime.utc(2026, 12, 1, 18),
        questionIds: ['question-1'],
        status: 'draft',
      ),
    );

    expect(quiz.version, 1);
    expect(quiz.questions.single.marks, 2);
    client.close();
  });
}

ApiClient _client(http.Client transport) => ApiClient(
      baseUri: Uri.parse('http://localhost:8000/api/v1'),
      httpClient: transport,
    );

http.Response _json(Map<String, Object?> body, {int status = 200}) =>
    http.Response.bytes(
      utf8.encode(jsonEncode(body)),
      status,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );

Map<String, Object?> _quiz() => {
      'id': 'quiz-1',
      'revision_id': 'quiz-revision-1',
      'subject_id': 'subject-1',
      'chapter_id': null,
      'locale': 'ar',
      'available_locales': ['en', 'ar'],
      'title': 'اختبار الجبر',
      'description': 'اختبر فهمك.',
      'time_limit_minutes': 5,
      'number_of_questions': 1,
      'randomize_questions': true,
      'randomize_options': true,
      'passing_score_percentage': 60,
      'starts_at': '2026-12-01T18:00:00Z',
    };

Map<String, Object?> _activeAttempt() => {
      'id': 'attempt-1',
      'quiz_id': 'quiz-1',
      'quiz_revision_id': 'quiz-revision-1',
      'status': 'active',
      'title': 'اختبار الجبر',
      'started_at': '2026-09-14T10:00:00Z',
      'deadline_at': '2026-09-14T10:05:00Z',
      'remaining_seconds': 300,
      'answered_questions': 0,
      'questions': [
        {
          'attempt_question_id': 'attempt-question-1',
          'question_id': 'question-1',
          'revision_id': 'question-revision-1',
          'position': 0,
          'subject_id': 'subject-1',
          'chapter_id': null,
          'lesson_id': null,
          'difficulty': 'easy',
          'question_type': 'multiple_choice',
          'question_text': 'ما ناتج ٢ + ٢؟',
          'options': [
            {'id': 'option-a', 'key': 'a', 'text': '٣'},
            {'id': 'option-b', 'key': 'b', 'text': '٤'},
          ],
          'marks': 2,
          'saved_answer': null,
        },
      ],
    };

Map<String, Object?> _submittedAttempt() => {
      'id': 'attempt-1',
      'quiz_id': 'quiz-1',
      'quiz_revision_id': 'quiz-revision-1',
      'status': 'submitted',
      'title': 'Algebra quiz',
      'started_at': '2026-09-14T10:00:00Z',
      'deadline_at': '2026-09-14T10:05:00Z',
      'submitted_at': '2026-09-14T10:01:10Z',
      'result': {
        'score': 2,
        'max_score': 2,
        'percentage': 100.0,
        'passing_score_percentage': 60,
        'passed': true,
        'time_spent_seconds': 70,
        'correct_answers': 1,
        'wrong_answers': 0,
        'unanswered_questions': 0,
        'weak_topics': <Object?>[],
      },
      'review': [
        {
          'attempt_question_id': 'attempt-question-1',
          'question_id': 'question-1',
          'position': 0,
          'question_type': 'multiple_choice',
          'question_text': 'What is 2 + 2?',
          'options': [
            {'id': 'option-a', 'key': 'a', 'text': '3'},
            {'id': 'option-b', 'key': 'b', 'text': '4'},
          ],
          'submitted_answer': 'b',
          'correct_answer': 'b',
          'is_correct': true,
          'awarded_marks': 2,
          'marks': 2,
          'explanation': 'Two plus two is four.',
        },
      ],
    };

Map<String, Object?> _adminQuiz() => {
      'id': 'quiz-1',
      'current_revision_id': 'quiz-revision-1',
      'version': 1,
      'subject_id': 'subject-1',
      'chapter_id': null,
      'status': 'draft',
      'translations': [
        {'locale': 'en', 'title': 'Algebra quiz', 'description': ''},
      ],
      'time_limit_minutes': 15,
      'number_of_questions': 1,
      'randomize_questions': true,
      'randomize_options': true,
      'passing_score_percentage': 70,
      'questions': [
        {
          'question_id': 'question-1',
          'question_revision_id': 'question-revision-1',
          'position': 0,
          'marks': 2,
        },
      ],
      'created_by': 'admin-1',
      'created_at': '2026-09-14T09:00:00Z',
      'updated_at': '2026-09-14T09:00:00Z',
      'published_at': null,
    };
