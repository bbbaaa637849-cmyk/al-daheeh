import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:student_mobile/core/network/api_providers.dart';
import 'package:student_mobile/features/catalog/presentation/catalog_controller.dart';
import 'package:student_mobile/features/questions/data/api_question_repository.dart';
import 'package:student_mobile/features/questions/domain/question_entities.dart';
import 'package:student_mobile/features/questions/domain/question_repository.dart';

final questionRepositoryProvider = Provider<QuestionRepository>((ref) {
  return ApiQuestionRepository(ref.watch(apiClientProvider));
});

final questionBankControllerProvider = StateNotifierProvider.autoDispose<
    QuestionBankController, QuestionBankState>((ref) {
  final controller = QuestionBankController(
    repository: ref.watch(questionRepositoryProvider),
    locale: ref.watch(contentLocaleProvider),
  );
  controller.load();
  return controller;
});

final class QuestionBankState {
  const QuestionBankState({
    this.questions = const [],
    this.subjectId,
    this.chapterId,
    this.difficulty,
    this.type,
    this.nextCursor,
    this.loading = false,
    this.loadingMore = false,
    this.error = false,
  });

  final List<PracticeQuestion> questions;
  final String? subjectId;
  final String? chapterId;
  final QuestionDifficulty? difficulty;
  final QuestionType? type;
  final String? nextCursor;
  final bool loading;
  final bool loadingMore;
  final bool error;

  QuestionBankState copyWith({
    List<PracticeQuestion>? questions,
    String? subjectId,
    bool clearSubject = false,
    String? chapterId,
    bool clearChapter = false,
    QuestionDifficulty? difficulty,
    bool clearDifficulty = false,
    QuestionType? type,
    bool clearType = false,
    String? nextCursor,
    bool clearCursor = false,
    bool? loading,
    bool? loadingMore,
    bool? error,
  }) {
    return QuestionBankState(
      questions: questions ?? this.questions,
      subjectId: clearSubject ? null : subjectId ?? this.subjectId,
      chapterId: clearChapter ? null : chapterId ?? this.chapterId,
      difficulty: clearDifficulty ? null : difficulty ?? this.difficulty,
      type: clearType ? null : type ?? this.type,
      nextCursor: clearCursor ? null : nextCursor ?? this.nextCursor,
      loading: loading ?? this.loading,
      loadingMore: loadingMore ?? this.loadingMore,
      error: error ?? this.error,
    );
  }
}

final class QuestionBankController extends StateNotifier<QuestionBankState> {
  QuestionBankController({
    required QuestionRepository repository,
    required String locale,
  })  : _repository = repository,
        _locale = locale,
        super(const QuestionBankState());

  final QuestionRepository _repository;
  final String _locale;
  int _requestVersion = 0;

  Future<void> load() async {
    final version = ++_requestVersion;
    state = state.copyWith(loading: true, error: false, clearCursor: true);
    try {
      final page = await _repository.listQuestions(
        locale: _locale,
        subjectId: state.subjectId,
        chapterId: state.chapterId,
        difficulty: state.difficulty,
        type: state.type,
      );
      if (!mounted || version != _requestVersion) return;
      state = state.copyWith(
        questions: page.items,
        nextCursor: page.nextCursor,
        clearCursor: page.nextCursor == null,
        loading: false,
      );
    } on Object {
      if (mounted && version == _requestVersion) {
        state = state.copyWith(loading: false, error: true);
      }
    }
  }

  Future<void> loadMore() async {
    final version = _requestVersion;
    final cursor = state.nextCursor;
    if (cursor == null || state.loadingMore) return;
    state = state.copyWith(loadingMore: true, error: false);
    try {
      final page = await _repository.listQuestions(
        locale: _locale,
        subjectId: state.subjectId,
        chapterId: state.chapterId,
        difficulty: state.difficulty,
        type: state.type,
        cursor: cursor,
      );
      if (!mounted || version != _requestVersion) return;
      state = state.copyWith(
        questions: [...state.questions, ...page.items],
        nextCursor: page.nextCursor,
        clearCursor: page.nextCursor == null,
        loadingMore: false,
      );
    } on Object {
      if (mounted && version == _requestVersion) {
        state = state.copyWith(loadingMore: false, error: true);
      }
    }
  }

  Future<void> selectSubject(String? value) async {
    state = state.copyWith(
      subjectId: value,
      clearSubject: value == null,
      clearChapter: true,
    );
    await load();
  }

  Future<void> selectChapter(String? value) async {
    state = state.copyWith(chapterId: value, clearChapter: value == null);
    await load();
  }

  Future<void> selectDifficulty(QuestionDifficulty? value) async {
    state = state.copyWith(
      difficulty: value,
      clearDifficulty: value == null,
    );
    await load();
  }

  Future<void> selectType(QuestionType? value) async {
    state = state.copyWith(
        type: value,
        clearType: value == null,
        questions: const [],
        clearCursor: true);
    await load();
  }
}
