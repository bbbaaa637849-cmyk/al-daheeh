final class StudentSession {
  const StudentSession({
    required this.id,
    required this.deviceName,
    required this.platform,
    required this.osVersion,
    required this.approxLocation,
    required this.lastActiveAt,
    required this.expiresAt,
    required this.createdAt,
    required this.isCurrent,
  });

  final String id;
  final String deviceName;
  final String platform;
  final String osVersion;
  final String? approxLocation;
  final DateTime lastActiveAt;
  final DateTime expiresAt;
  final DateTime createdAt;
  final bool isCurrent;
}

final class StudentSessionPage {
  const StudentSessionPage({required this.items, required this.activeCount});

  final List<StudentSession> items;
  final int activeCount;
}
