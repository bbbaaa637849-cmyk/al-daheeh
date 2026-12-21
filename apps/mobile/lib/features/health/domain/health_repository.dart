import 'package:student_mobile/features/health/domain/service_health.dart';

abstract interface class HealthRepository {
  Future<ServiceHealth> checkLiveness();
}
