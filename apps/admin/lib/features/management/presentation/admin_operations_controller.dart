import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:student_admin/core/api_providers.dart';
import 'package:student_admin/features/management/data/api_admin_operations_repository.dart';
import 'package:student_admin/features/management/domain/admin_operations_repository.dart';

final adminOperationsRepositoryProvider = Provider<AdminOperationsRepository>((
  ref,
) {
  return ApiAdminOperationsRepository(ref.watch(apiClientProvider));
});
