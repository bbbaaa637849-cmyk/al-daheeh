import 'package:student_mobile/features/sessions/domain/session_entities.dart';

abstract interface class SessionRepository {
  Future<StudentSessionPage> list();
  Future<void> revoke(String sessionId);
  Future<void> revokeOthers();
}
