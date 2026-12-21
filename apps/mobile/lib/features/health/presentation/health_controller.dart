import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:student_mobile/core/network/api_providers.dart';
import 'package:student_mobile/features/health/data/api_health_repository.dart';
import 'package:student_mobile/features/health/domain/health_repository.dart';
import 'package:student_mobile/features/health/domain/service_health.dart';

final healthRepositoryProvider = Provider<HealthRepository>((ref) {
  return ApiHealthRepository(ref.watch(apiClientProvider));
});

final serviceHealthProvider = FutureProvider<ServiceHealth>((ref) {
  return ref.watch(healthRepositoryProvider).checkLiveness();
});
