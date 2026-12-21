import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:student_mobile/core/network/api_providers.dart';
import 'package:student_mobile/features/sessions/data/api_session_repository.dart';
import 'package:student_mobile/features/sessions/domain/session_entities.dart';
import 'package:student_mobile/features/sessions/domain/session_repository.dart';

final sessionRepositoryProvider = Provider<SessionRepository>((ref) {
  return ApiSessionRepository(ref.watch(apiClientProvider));
});

final sessionControllerProvider =
    AsyncNotifierProvider.autoDispose<SessionController, StudentSessionPage>(
        SessionController.new);

final class SessionController
    extends AutoDisposeAsyncNotifier<StudentSessionPage> {
  SessionRepository get _repository => ref.read(sessionRepositoryProvider);

  @override
  Future<StudentSessionPage> build() => _repository.list();

  Future<void> revoke(String sessionId) async {
    await _repository.revoke(sessionId);
    state = AsyncData(await _repository.list());
  }

  Future<void> revokeOthers() async {
    await _repository.revokeOthers();
    state = AsyncData(await _repository.list());
  }
}
