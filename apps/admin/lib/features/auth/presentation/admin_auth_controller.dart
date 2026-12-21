import 'package:api_client/api_client.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:student_admin/core/api_providers.dart';
import 'package:student_admin/features/auth/data/api_admin_auth_repository.dart';
import 'package:student_admin/features/auth/domain/admin_auth_repository.dart';

final adminAuthRepositoryProvider = Provider<AdminAuthRepository>((ref) {
  final repository = ApiAdminAuthRepository(ref.watch(apiClientProvider));
  ref.onDispose(repository.dispose);
  return repository;
});

final adminAuthControllerProvider =
    AsyncNotifierProvider<AdminAuthController, AuthenticatedUser?>(
      AdminAuthController.new,
    );

final class AdminAuthController extends AsyncNotifier<AuthenticatedUser?> {
  AdminAuthRepository get _repository => ref.read(adminAuthRepositoryProvider);

  @override
  Future<AuthenticatedUser?> build() => _repository.restore();

  Future<void> login({required String email, required String password}) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => _repository.login(email: email, password: password),
    );
  }

  Future<void> logout() async {
    try {
      await _repository.logout();
    } finally {
      state = const AsyncData(null);
    }
  }
}
