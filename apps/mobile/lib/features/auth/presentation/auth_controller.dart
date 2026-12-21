import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:student_mobile/core/network/api_providers.dart';
import 'package:student_mobile/features/auth/data/api_auth_repository.dart';
import 'package:student_mobile/features/auth/data/refresh_token_store.dart';
import 'package:student_mobile/features/auth/domain/auth_repository.dart';
import 'package:student_mobile/features/auth/domain/student_profile.dart';
import 'package:student_mobile/features/reader/presentation/reader_controller.dart';

final refreshTokenStoreProvider = Provider<RefreshTokenStore>((ref) {
  return SecureRefreshTokenStore();
});

final sessionRevokedSignalProvider = StateProvider<int>((ref) => 0);
final sessionEndedNoticeProvider = StateProvider<bool>((ref) => false);

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  final repository = ApiAuthRepository(
    apiClient: ref.watch(apiClientProvider),
    refreshTokenStore: ref.watch(refreshTokenStoreProvider),
    onSessionRevoked: () {
      final notifier = ref.read(sessionRevokedSignalProvider.notifier);
      notifier.state += 1;
    },
  );
  ref.onDispose(repository.dispose);
  return repository;
});

final authControllerProvider =
    AsyncNotifierProvider<AuthController, StudentProfile?>(AuthController.new);

final class AuthController extends AsyncNotifier<StudentProfile?> {
  AuthRepository get _repository => ref.read(authRepositoryProvider);

  @override
  Future<StudentProfile?> build() {
    ref.listen<int>(sessionRevokedSignalProvider, (previous, next) {
      if (next != previous) unawaited(_endRevokedSession());
    });
    return _repository.restoreSession();
  }

  Future<void> _endRevokedSession() async {
    await _repository.clearLocalSession();
    ref.read(sessionEndedNoticeProvider.notifier).state = true;
    state = const AsyncData(null);
  }

  Future<void> login({required String email, required String password}) async {
    final user = await _repository.login(email: email, password: password);
    state = AsyncData(user);
  }

  Future<void> register({
    required String email,
    required String displayName,
    required String password,
    required String passwordConfirmation,
    required String preferredUiLocale,
    required String preferredContentLocale,
  }) async {
    final user = await _repository.register(
      email: email,
      displayName: displayName,
      password: password,
      passwordConfirmation: passwordConfirmation,
      preferredUiLocale: preferredUiLocale,
      preferredContentLocale: preferredContentLocale,
    );
    state = AsyncData(user);
  }

  Future<void> updateProfile({
    required String displayName,
    required String preferredUiLocale,
    required String preferredContentLocale,
  }) async {
    final user = await _repository.updateProfile(
      displayName: displayName,
      preferredUiLocale: preferredUiLocale,
      preferredContentLocale: preferredContentLocale,
    );
    state = AsyncData(user);
  }

  Future<void> uploadAvatar({
    required String filename,
    required String contentType,
    required Uint8List bytes,
  }) async {
    final user = await _repository.uploadAvatar(
      filename: filename,
      contentType: contentType,
      bytes: bytes,
    );
    state = AsyncData(user);
  }

  Future<void> logout() async {
    try {
      await _repository.logout();
    } finally {
      state = const AsyncData(null);
    }
  }

  Future<void> deleteAccount({
    required String currentPassword,
    String? reason,
  }) async {
    final userId = state.valueOrNull?.id;
    await _repository.deleteAccount(
      currentPassword: currentPassword,
      reason: reason,
    );
    if (userId != null) {
      try {
        await ref.read(offlinePdfStoreProvider).clearAccountDownloads(userId);
      } catch (_) {
        // Best-effort local offline file cleanup after confirmed server deletion.
      }
    }
    state = const AsyncData(null);
  }
}
