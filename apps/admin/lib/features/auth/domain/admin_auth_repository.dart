import 'package:api_client/api_client.dart';

abstract interface class AdminAuthRepository {
  Future<AuthenticatedUser?> restore();

  Future<AuthenticatedUser> login({
    required String email,
    required String password,
  });

  Future<void> logout();

  void dispose();
}
