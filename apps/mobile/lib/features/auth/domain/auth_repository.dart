import 'dart:typed_data';

import 'package:student_mobile/features/auth/domain/student_profile.dart';

abstract interface class AuthRepository {
  Future<StudentProfile?> restoreSession();

  Future<StudentProfile> login({
    required String email,
    required String password,
  });

  Future<void> requestPasswordReset({required String email});

  Future<void> confirmPasswordReset({
    required String email,
    required String code,
    required String password,
    required String passwordConfirmation,
  });

  Future<StudentProfile> register({
    required String email,
    required String displayName,
    required String password,
    required String passwordConfirmation,
    required String preferredUiLocale,
    required String preferredContentLocale,
  });

  Future<StudentProfile> updateProfile({
    required String displayName,
    required String preferredUiLocale,
    required String preferredContentLocale,
  });

  Future<StudentProfile> uploadAvatar({
    required String filename,
    required String contentType,
    required Uint8List bytes,
  });

  Future<Uint8List> loadAvatar();

  Future<void> logout();

  Future<void> deleteAccount({
    required String currentPassword,
    String? reason,
  });

  Future<void> clearLocalSession();

  void dispose();
}
