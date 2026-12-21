import 'package:api_client/api_client.dart';
import 'package:student_admin/features/auth/domain/admin_auth_repository.dart';

final class ApiAdminAuthRepository implements AdminAuthRepository {
  ApiAdminAuthRepository(this._apiClient) {
    _apiClient.setTokenRefreshHandler(_refreshToken);
  }

  final ApiClient _apiClient;

  @override
  Future<AuthenticatedUser?> restore() async {
    try {
      final result = await _apiClient.refreshAdminSession();
      return result.user;
    } on ApiException catch (error) {
      if (error.statusCode == 401 || error.statusCode == 403) {
        _apiClient.setAccessToken(null);
        return null;
      }
      rethrow;
    }
  }

  @override
  Future<AuthenticatedUser> login({
    required String email,
    required String password,
  }) async {
    final result = await _apiClient.adminLogin(
      email: email,
      password: password,
    );
    return result.user;
  }

  @override
  Future<void> logout() => _apiClient.adminLogout();

  Future<String?> _refreshToken() async {
    try {
      final result = await _apiClient.refreshAdminSession();
      return result.accessToken;
    } on ApiException catch (error) {
      if (error.statusCode == 401 || error.statusCode == 403) {
        return null;
      }
      rethrow;
    }
  }

  @override
  void dispose() => _apiClient.setTokenRefreshHandler(null);
}
