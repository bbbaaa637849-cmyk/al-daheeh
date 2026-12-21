import 'package:api_client/api_client.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:student_mobile/core/network/api_providers.dart';

abstract interface class ProgressRepository {
  Future<ProgressDashboardDto> dashboard(String locale, {int subjectOffset});
  Future<LessonCompletionDto> lessonCompletion(String contentId);
  Future<LessonCompletionDto> setLessonCompletion(String contentId, bool value);
}

final class ApiProgressRepository implements ProgressRepository {
  const ApiProgressRepository(this._client);
  final ApiClient _client;

  @override
  Future<ProgressDashboardDto> dashboard(String locale,
          {int subjectOffset = 0}) =>
      _client.getProgressDashboard(
          locale: locale, subjectOffset: subjectOffset);

  @override
  Future<LessonCompletionDto> lessonCompletion(String contentId) =>
      _client.getLessonCompletion(contentId);

  @override
  Future<LessonCompletionDto> setLessonCompletion(
          String contentId, bool value) =>
      _client.setLessonCompletion(contentId, value);
}

final progressRepositoryProvider = Provider<ProgressRepository>((ref) {
  return ApiProgressRepository(ref.watch(apiClientProvider));
});

final progressDashboardProvider =
    FutureProvider.family<ProgressDashboardDto, String>((ref, locale) {
  return ref.watch(progressRepositoryProvider).dashboard(locale);
});
