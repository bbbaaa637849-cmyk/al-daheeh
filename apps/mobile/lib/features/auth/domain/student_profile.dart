final class StudentProfile {
  const StudentProfile({
    required this.id,
    required this.email,
    required this.displayName,
    required this.roles,
    required this.preferredUiLocale,
    required this.preferredContentLocale,
    this.avatarUpdatedAt,
  });

  final String id;
  final String email;
  final String displayName;
  final List<String> roles;
  final String preferredUiLocale;
  final String preferredContentLocale;
  final DateTime? avatarUpdatedAt;

  bool get isAdmin => roles.contains('admin');
}
