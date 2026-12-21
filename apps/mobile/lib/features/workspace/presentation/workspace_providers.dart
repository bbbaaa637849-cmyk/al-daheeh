import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:student_mobile/core/network/api_providers.dart';
import 'package:student_mobile/features/workspace/data/api_workspace_repository.dart';
import 'package:student_mobile/features/workspace/domain/workspace_repository.dart';

final workspaceRepositoryProvider = Provider<WorkspaceRepository>((ref) {
  return ApiWorkspaceRepository(ref.watch(apiClientProvider));
});

final workspaceNotesRevisionProvider = StateProvider<int>((ref) => 0);
