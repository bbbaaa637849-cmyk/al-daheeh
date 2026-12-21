import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:student_admin/core/api_providers.dart';
import 'package:student_admin/features/content/data/api_admin_content_repository.dart';
import 'package:student_admin/features/content/domain/admin_content_repository.dart';

final adminContentRepositoryProvider = Provider<AdminContentRepository>((ref) {
  return ApiAdminContentRepository(ref.watch(apiClientProvider));
});
