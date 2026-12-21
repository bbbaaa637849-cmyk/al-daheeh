import 'package:api_client/api_client.dart';
import 'package:student_mobile/features/sessions/domain/session_entities.dart';
import 'package:student_mobile/features/sessions/domain/session_repository.dart';

final class ApiSessionRepository implements SessionRepository {
  const ApiSessionRepository(this._client);

  final ApiClient _client;

  @override
  Future<StudentSessionPage> list() async {
    final page = await _client.listActiveSessions();
    return StudentSessionPage(
      activeCount: page.activeCount,
      items: page.items
          .map(
            (item) => StudentSession(
              id: item.id,
              deviceName: item.deviceName,
              platform: item.platform,
              osVersion: item.osVersion,
              approxLocation: item.approxLocation,
              lastActiveAt: item.lastActiveAt,
              expiresAt: item.expiresAt,
              createdAt: item.createdAt,
              isCurrent: item.isCurrent,
            ),
          )
          .toList(growable: false),
    );
  }

  @override
  Future<void> revoke(String sessionId) =>
      _client.revokeActiveSession(sessionId);

  @override
  Future<void> revokeOthers() => _client.revokeOtherActiveSessions();
}
