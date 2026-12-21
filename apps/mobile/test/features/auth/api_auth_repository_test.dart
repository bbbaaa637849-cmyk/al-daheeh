import 'dart:convert';

import 'package:api_client/api_client.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:student_mobile/features/auth/data/api_auth_repository.dart';
import 'package:student_mobile/features/auth/data/device_metadata_provider.dart';
import 'package:student_mobile/features/auth/data/refresh_token_store.dart';

void main() {
  test('restores a persisted refresh token by rotating it', () async {
    final store = _MemoryRefreshTokenStore('persisted-refresh');
    final transport = MockClient((request) async {
      if (request.url.path.endsWith('/auth/refresh')) {
        expect(jsonDecode(request.body), {
          'refresh_token': 'persisted-refresh',
          'installation_id': 'test-installation',
          'device_name': 'Test device',
          'platform': 'android',
          'os_version': '15',
        });
        return http.Response(jsonEncode(_authenticationBody()), 200);
      }
      expect(request.url.path, endsWith('/users/me'));
      expect(request.headers['Authorization'], 'Bearer new-access');
      return http.Response(jsonEncode(_authenticationBody()['user']), 200);
    });
    final apiClient = ApiClient(
      baseUri: Uri.parse('http://localhost:8000/api/v1'),
      httpClient: transport,
    );
    final repository = ApiAuthRepository(
      apiClient: apiClient,
      refreshTokenStore: store,
      deviceMetadataProvider: const _FakeDeviceMetadataProvider(),
    );

    final restored = await repository.restoreSession();
    final protectedUser = await apiClient.getCurrentUser();

    expect(restored?.email, 'student@example.com');
    expect(protectedUser.email, 'student@example.com');
    expect(store.value, 'rotated-refresh');
    repository.dispose();
    apiClient.close();
  });

  test('invalid persisted session is deleted instead of pretending success',
      () async {
    final store = _MemoryRefreshTokenStore('expired-refresh');
    final transport = MockClient(
      (_) async => http.Response(
        jsonEncode({
          'type': 'https://local.invalid/problems/invalid-refresh-token',
          'title': 'Authentication failed',
          'status': 401,
          'code': 'invalid_refresh_token',
          'detail': 'The refresh token is invalid or expired.',
          'request_id': 'request-1',
        }),
        401,
      ),
    );
    final apiClient = ApiClient(
      baseUri: Uri.parse('http://localhost:8000/api/v1'),
      httpClient: transport,
    );
    final repository = ApiAuthRepository(
      apiClient: apiClient,
      refreshTokenStore: store,
      deviceMetadataProvider: const _FakeDeviceMetadataProvider(),
    );

    final restored = await repository.restoreSession();

    expect(restored, isNull);
    expect(store.value, isNull);
    repository.dispose();
    apiClient.close();
  });

  test('temporary network failure preserves the persisted refresh token',
      () async {
    final store = _MemoryRefreshTokenStore('persisted-refresh');
    final transport = MockClient(
      (_) async => throw http.ClientException('offline'),
    );
    final apiClient = ApiClient(
      baseUri: Uri.parse('http://localhost:8000/api/v1'),
      httpClient: transport,
    );
    final repository = ApiAuthRepository(
      apiClient: apiClient,
      refreshTokenStore: store,
      deviceMetadataProvider: const _FakeDeviceMetadataProvider(),
    );

    await expectLater(
        repository.restoreSession(), throwsA(isA<ApiException>()));
    expect(store.value, 'persisted-refresh');
    repository.dispose();
    apiClient.close();
  });
}

final class _FakeDeviceMetadataProvider implements DeviceMetadataProvider {
  const _FakeDeviceMetadataProvider();

  @override
  Future<DeviceMetadata> read() async => const DeviceMetadata(
        installationId: 'test-installation',
        deviceName: 'Test device',
        platform: 'android',
        osVersion: '15',
      );
}

final class _MemoryRefreshTokenStore implements RefreshTokenStore {
  _MemoryRefreshTokenStore(this.value);

  String? value;

  @override
  Future<void> delete() async => value = null;

  @override
  Future<String?> read() async => value;

  @override
  Future<void> write(String token) async => value = token;
}

Map<String, Object?> _authenticationBody() {
  return {
    'user': {
      'id': '4c85ac2d-7cd4-4511-9b54-d47a8e5ea6d4',
      'email': 'student@example.com',
      'display_name': 'Student',
      'status': 'active',
      'roles': ['student'],
      'preferred_ui_locale': 'en',
      'preferred_content_locale': 'ar',
      'avatar_updated_at': null,
      'created_at': '2026-08-26T10:00:00Z',
      'updated_at': '2026-08-26T10:00:00Z',
    },
    'tokens': {
      'access_token': 'new-access',
      'refresh_token': 'rotated-refresh',
      'token_type': 'Bearer',
      'expires_in': 900,
    },
  };
}
