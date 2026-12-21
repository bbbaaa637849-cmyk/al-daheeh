import 'package:api_client/api_client.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:student_admin/features/auth/data/api_admin_auth_repository.dart';

void main() {
  test(
    'temporary network failure is not mistaken for a signed-out admin',
    () async {
      final transport = MockClient(
        (_) async => throw http.ClientException('offline'),
      );
      final apiClient = ApiClient(
        baseUri: Uri.parse('http://localhost:8000/api/v1'),
        httpClient: transport,
      );
      final repository = ApiAdminAuthRepository(apiClient);

      await expectLater(repository.restore(), throwsA(isA<ApiException>()));
      repository.dispose();
      apiClient.close();
    },
  );

  test('invalid admin refresh cookie returns signed-out state', () async {
    final transport = MockClient((_) async => http.Response('', 401));
    final apiClient = ApiClient(
      baseUri: Uri.parse('http://localhost:8000/api/v1'),
      httpClient: transport,
    );
    final repository = ApiAdminAuthRepository(apiClient);

    expect(await repository.restore(), isNull);
    repository.dispose();
    apiClient.close();
  });
}
