import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:student_mobile/core/network/api_providers.dart';
import 'package:student_mobile/features/catalog/presentation/catalog_controller.dart';
import 'package:student_mobile/features/quizzes/data/api_quiz_repository.dart';
import 'package:student_mobile/features/quizzes/domain/quiz_entities.dart';
import 'package:student_mobile/features/quizzes/domain/quiz_repository.dart';

final quizRepositoryProvider = Provider<QuizRepository>((ref) {
  return ApiQuizRepository(ref.watch(apiClientProvider));
});

final quizListControllerProvider =
    StateNotifierProvider.autoDispose<QuizListController, QuizListState>((ref) {
  final controller = QuizListController(
    repository: ref.watch(quizRepositoryProvider),
    locale: ref.watch(contentLocaleProvider),
  );
  controller.load();
  return controller;
});

final class QuizListState {
  const QuizListState({
    this.quizzes = const [],
    this.nextCursor,
    this.loading = false,
    this.loadingMore = false,
    this.error = false,
    this.status = 'available',
    this.subjectId,
    this.query = '',
  });

  final List<QuizSummary> quizzes;
  final String? nextCursor;
  final bool loading;
  final bool loadingMore;
  final bool error;
  final String status;
  final String? subjectId;
  final String query;

  QuizListState copyWith({
    List<QuizSummary>? quizzes,
    String? nextCursor,
    bool clearCursor = false,
    bool? loading,
    bool? loadingMore,
    bool? error,
    String? status,
    String? subjectId,
    bool clearSubject = false,
    String? query,
  }) {
    return QuizListState(
      quizzes: quizzes ?? this.quizzes,
      nextCursor: clearCursor ? null : nextCursor ?? this.nextCursor,
      loading: loading ?? this.loading,
      loadingMore: loadingMore ?? this.loadingMore,
      error: error ?? this.error,
      status: status ?? this.status,
      subjectId: clearSubject ? null : subjectId ?? this.subjectId,
      query: query ?? this.query,
    );
  }
}

final class QuizListController extends StateNotifier<QuizListState> {
  QuizListController({
    required QuizRepository repository,
    required String locale,
  })  : _repository = repository,
        _locale = locale,
        super(const QuizListState());

  final QuizRepository _repository;
  final String _locale;
  Timer? _searchTimer;
  int _requestVersion = 0;

  void setStatus(String status) {
    if (state.status == status) return;
    state = state.copyWith(
        status: status,
        quizzes: const [],
        clearCursor: true,
        loadingMore: false);
    load();
  }

  void setSubject(String? subjectId) {
    if (state.subjectId == subjectId) return;
    state = state.copyWith(
      subjectId: subjectId,
      clearSubject: subjectId == null,
      quizzes: const [],
      clearCursor: true,
      loadingMore: false,
    );
    load();
  }

  void setQuery(String query) {
    _requestVersion += 1;
    state = state.copyWith(query: query);
    _searchTimer?.cancel();
    _searchTimer = Timer(const Duration(milliseconds: 300), () {
      state = state
          .copyWith(quizzes: const [], clearCursor: true, loadingMore: false);
      load();
    });
  }

  Future<void> load() async {
    final requestVersion = ++_requestVersion;
    state = state.copyWith(loading: true, error: false, clearCursor: true);
    try {
      final page = await _repository.listQuizzes(
        locale: _locale,
        subjectId: state.subjectId,
        status: state.status,
        query: state.query.trim(),
      );
      if (!mounted || requestVersion != _requestVersion) return;
      state = state.copyWith(
        quizzes: page.items,
        nextCursor: page.nextCursor,
        clearCursor: page.nextCursor == null,
        loading: false,
      );
    } on Object {
      if (mounted && requestVersion == _requestVersion) {
        state = state.copyWith(loading: false, error: true);
      }
    }
  }

  Future<void> loadMore() async {
    final requestVersion = _requestVersion;
    final cursor = state.nextCursor;
    if (cursor == null || state.loadingMore) return;
    state = state.copyWith(loadingMore: true, error: false);
    try {
      final page = await _repository.listQuizzes(
        locale: _locale,
        cursor: cursor,
        subjectId: state.subjectId,
        status: state.status,
        query: state.query.trim(),
      );
      if (!mounted || requestVersion != _requestVersion) return;
      state = state.copyWith(
        quizzes: [...state.quizzes, ...page.items],
        nextCursor: page.nextCursor,
        clearCursor: page.nextCursor == null,
        loadingMore: false,
      );
    } on Object {
      if (mounted && requestVersion == _requestVersion) {
        state = state.copyWith(loadingMore: false, error: true);
      }
    }
  }

  @override
  void dispose() {
    _searchTimer?.cancel();
    super.dispose();
  }
}
