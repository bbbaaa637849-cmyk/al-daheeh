import 'package:api_client/api_client.dart';
import 'package:student_mobile/features/health/domain/health_repository.dart';
import 'package:student_mobile/features/health/domain/service_health.dart';

final class ApiHealthRepository implements HealthRepository {
  const ApiHealthRepository(this._client);

  final ApiClient _client;

  @override
  Future<ServiceHealth> checkLiveness() async {
    final health = await _client.checkLiveness();
    if (!health.isHealthy) {
      throw const FormatException('The API returned an unhealthy status.');
    }
    return ServiceHealth(service: health.service, version: health.version);
  }
}
