import 'dart:typed_data';

import 'package:api_client/api_client.dart';
import 'package:student_mobile/features/auth/data/device_metadata_provider.dart';
import 'package:student_mobile/features/auth/data/refresh_token_store.dart';
import 'package:student_mobile/features/auth/domain/auth_repository.dart';
import 'package:student_mobile/features/auth/domain/student_profile.dart';

final class ApiAuthRepository implements AuthRepository {
  ApiAuthRepository({
    required ApiClient apiClient,
    required RefreshTokenStore refreshTokenStore,
    DeviceMetadataProvider? deviceMetadataProvider,
    void Function()? onSessionRevoked,
  })  : _apiClient = apiClient,
        _refreshTokenStore = refreshTokenStore,
        _deviceMetadataProvider =
            deviceMetadataProvider ?? SecureDeviceMetadataProvider() {
    _apiClient.setTokenRefreshHandler(_refreshAccessToken);
    _apiClient.setSessionRevokedHandler(onSessionRevoked);
  }

  final ApiClient _apiClient;
  final RefreshTokenStore _refreshTokenStore;
  final DeviceMetadataProvider _deviceMetadataProvider;

  @override
  Future<StudentProfile?> restoreSession() async {
    final refreshToken = await _refreshTokenStore.read();
    if (refreshToken == null) return null;
    try {
      final result = await _apiClient.refreshSession(
        refreshToken,
        device: await _deviceMetadataProvider.read(),
      );
      await _acceptSession(result);
      return _mapUser(result.user);
    } on ApiException catch (error) {
      if (error.statusCode == 401 || error.statusCode == 403) {
        await clearLocalSession();
        return null;
      }
      rethrow;
    }
  }

  @override
  Future<StudentProfile> login({
    required String email,
    required String password,
  }) async {
    final result = await _apiClient.login(
      email: email,
      password: password,
      device: await _deviceMetadataProvider.read(),
    );
    await _acceptSession(result);
    return _mapUser(result.user);
  }

  @override
  Future<void> requestPasswordReset({required String email}) =>
      _apiClient.requestPasswordReset(email: email);

  @override
  Future<void> confirmPasswordReset({
    required String email,
    required String code,
    required String password,
    required String passwordConfirmation,
  }) =>
      _apiClient.confirmPasswordReset(
        email: email,
        code: code,
        password: password,
        passwordConfirmation: passwordConfirmation,
      );

  @override
  Future<StudentProfile> register({
    required String email,
    required String displayName,
    required String password,
    required String passwordConfirmation,
    required String preferredUiLocale,
    required String preferredContentLocale,
  }) async {
    final result = await _apiClient.register(
      email: email,
      displayName: displayName,
      password: password,
      passwordConfirmation: passwordConfirmation,
      preferredUiLocale: preferredUiLocale,
      preferredContentLocale: preferredContentLocale,
      device: await _deviceMetadataProvider.read(),
    );
    await _acceptSession(result);
    return _mapUser(result.user);
  }

  @override
  Future<StudentProfile> updateProfile({
    required String displayName,
    required String preferredUiLocale,
    required String preferredContentLocale,
  }) async {
    final user = await _apiClient.updateCurrentUser(
      displayName: displayName,
      preferredUiLocale: preferredUiLocale,
      preferredContentLocale: preferredContentLocale,
    );
    return _mapUser(user);
  }

  @override
  Future<StudentProfile> uploadAvatar({
    required String filename,
    required String contentType,
    required Uint8List bytes,
  }) async =>
      _mapUser(
        await _apiClient.uploadCurrentUserAvatar(
          filename: filename,
          contentType: contentType,
          bytes: bytes,
        ),
      );

  @override
  Future<Uint8List> loadAvatar() => _apiClient.downloadCurrentUserAvatar();

  @override
  Future<void> logout() async {
    try {
      await _apiClient.logout();
    } finally {
      await clearLocalSession();
    }
  }

  @override
  Future<void> deleteAccount({
    required String currentPassword,
    String? reason,
  }) async {
    await _apiClient.deleteMyAccount(
      currentPassword: currentPassword,
      reason: reason,
    );
    await clearLocalSession();
  }

  @override
  Future<void> clearLocalSession() async {
    _apiClient.setAccessToken(null);
    await _refreshTokenStore.delete();
  }

  @override
  void dispose() {
    _apiClient.setTokenRefreshHandler(null);
    _apiClient.setSessionRevokedHandler(null);
  }

  Future<void> _acceptSession(AuthenticationResult result) async {
    await _refreshTokenStore.write(result.tokens.refreshToken);
    _apiClient.setAccessToken(result.tokens.accessToken);
  }

  Future<String?> _refreshAccessToken() async {
    final refreshToken = await _refreshTokenStore.read();
    if (refreshToken == null) return null;
    try {
      final result = await _apiClient.refreshSession(
        refreshToken,
        device: await _deviceMetadataProvider.read(),
      );
      await _acceptSession(result);
      return result.tokens.accessToken;
    } on ApiException catch (error) {
      if (error.statusCode == 401 || error.statusCode == 403) {
        await clearLocalSession();
        return null;
      }
      rethrow;
    }
  }

  StudentProfile _mapUser(AuthenticatedUser user) {
    return StudentProfile(
      id: user.id,
      email: user.email,
      displayName: user.displayName,
      roles: List.unmodifiable(user.roles),
      preferredUiLocale: user.preferredUiLocale,
      preferredContentLocale: user.preferredContentLocale,
      avatarUpdatedAt: user.avatarUpdatedAt,
    );
  }
}
