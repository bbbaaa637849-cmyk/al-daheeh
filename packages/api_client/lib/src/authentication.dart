final class AuthenticatedUser {
  const AuthenticatedUser({
    required this.id,
    required this.email,
    required this.displayName,
    required this.status,
    required this.roles,
    required this.preferredUiLocale,
    required this.preferredContentLocale,
    required this.avatarUpdatedAt,
    required this.createdAt,
    required this.updatedAt,
    this.educationTrack,
    this.stage,
    this.gradeLevelId,
    this.stream,
    this.academicYear,
  });

  factory AuthenticatedUser.fromJson(Map<String, Object?> json) {
    return AuthenticatedUser(
      id: _requiredString(json, 'id'),
      email: _requiredString(json, 'email'),
      displayName: _requiredString(json, 'display_name'),
      status: _requiredString(json, 'status'),
      roles: _requiredStringList(json, 'roles'),
      preferredUiLocale: _requiredString(json, 'preferred_ui_locale'),
      preferredContentLocale: _requiredString(json, 'preferred_content_locale'),
      avatarUpdatedAt: json['avatar_updated_at'] == null
          ? null
          : DateTime.parse(_requiredString(json, 'avatar_updated_at')),
      createdAt: DateTime.parse(_requiredString(json, 'created_at')),
      updatedAt: DateTime.parse(_requiredString(json, 'updated_at')),
      educationTrack: _optionalString(json, 'education_track'),
      stage: _optionalString(json, 'stage'),
      gradeLevelId: _optionalString(json, 'grade_level_id'),
      stream: _optionalString(json, 'stream'),
      academicYear: _optionalString(json, 'academic_year'),
    );
  }

  final String id;
  final String email;
  final String displayName;
  final String status;
  final List<String> roles;
  final String preferredUiLocale;
  final String preferredContentLocale;
  final DateTime? avatarUpdatedAt;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String? educationTrack;
  final String? stage;
  final String? gradeLevelId;
  final String? stream;
  final String? academicYear;

  bool get isAdmin => roles.contains('admin');
}

final class DeviceMetadata {
  const DeviceMetadata({
    required this.installationId,
    required this.deviceName,
    required this.platform,
    required this.osVersion,
  });

  final String installationId;
  final String deviceName;
  final String platform;
  final String osVersion;

  Map<String, Object?> toJson() => {
        'installation_id': installationId,
        'device_name': deviceName,
        'platform': platform,
        'os_version': osVersion,
      };
}

final class ActiveSession {
  const ActiveSession({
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

  factory ActiveSession.fromJson(Map<String, Object?> json) => ActiveSession(
        id: _requiredString(json, 'id'),
        deviceName: _requiredString(json, 'device_name'),
        platform: _requiredString(json, 'platform'),
        osVersion: _requiredString(json, 'os_version'),
        approxLocation: json['approx_location'] as String?,
        lastActiveAt: DateTime.parse(_requiredString(json, 'last_active_at')),
        expiresAt: DateTime.parse(_requiredString(json, 'expires_at')),
        createdAt: DateTime.parse(_requiredString(json, 'created_at')),
        isCurrent: _requiredBool(json, 'is_current'),
      );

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

final class ActiveSessionPage {
  const ActiveSessionPage({required this.items, required this.activeCount});

  factory ActiveSessionPage.fromJson(Map<String, Object?> json) {
    final rawItems = json['items'];
    if (rawItems is! List<Object?>) {
      throw const FormatException('Expected "items" to be a JSON array.');
    }
    return ActiveSessionPage(
      items: rawItems.map((item) {
        if (item is! Map<String, Object?>) {
          throw const FormatException(
            'Expected each session to be a JSON object.',
          );
        }
        return ActiveSession.fromJson(item);
      }).toList(growable: false),
      activeCount: _requiredInt(json, 'active_count'),
    );
  }

  final List<ActiveSession> items;
  final int activeCount;
}

final class AuthTokens {
  const AuthTokens({
    required this.accessToken,
    required this.refreshToken,
    required this.tokenType,
    required this.expiresIn,
  });

  factory AuthTokens.fromJson(Map<String, Object?> json) {
    return AuthTokens(
      accessToken: _requiredString(json, 'access_token'),
      refreshToken: _requiredString(json, 'refresh_token'),
      tokenType: _requiredString(json, 'token_type'),
      expiresIn: _requiredInt(json, 'expires_in'),
    );
  }

  final String accessToken;
  final String refreshToken;
  final String tokenType;
  final int expiresIn;
}

final class AuthenticationResult {
  const AuthenticationResult({required this.user, required this.tokens});

  factory AuthenticationResult.fromJson(Map<String, Object?> json) {
    return AuthenticationResult(
      user: AuthenticatedUser.fromJson(_requiredObject(json, 'user')),
      tokens: AuthTokens.fromJson(_requiredObject(json, 'tokens')),
    );
  }

  final AuthenticatedUser user;
  final AuthTokens tokens;
}

final class UserPage {
  const UserPage({required this.items, required this.nextCursor});

  factory UserPage.fromJson(Map<String, Object?> json) {
    final rawItems = json['items'];
    if (rawItems is! List<Object?>) {
      throw const FormatException('Expected "items" to be a JSON array.');
    }
    final nextCursor = json['next_cursor'];
    if (nextCursor != null && nextCursor is! String) {
      throw const FormatException('Expected "next_cursor" to be a string.');
    }
    return UserPage(
      items: rawItems.map((item) {
        if (item is! Map<String, Object?>) {
          throw const FormatException(
              'Expected each user to be a JSON object.');
        }
        return AuthenticatedUser.fromJson(item);
      }).toList(growable: false),
      nextCursor: nextCursor as String?,
    );
  }

  final List<AuthenticatedUser> items;
  final String? nextCursor;
}

Map<String, Object?> _requiredObject(
  Map<String, Object?> json,
  String key,
) {
  final value = json[key];
  if (value is! Map<String, Object?>) {
    throw FormatException('Expected "$key" to be a JSON object.');
  }
  return value;
}

String _requiredString(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is! String) {
    throw FormatException('Expected "$key" to be a string.');
  }
  return value;
}

String? _optionalString(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value != null && value is! String) {
    throw FormatException('Expected "$key" to be a nullable string.');
  }
  return value as String?;
}

int _requiredInt(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is! int) {
    throw FormatException('Expected "$key" to be an integer.');
  }
  return value;
}

bool _requiredBool(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is! bool) {
    throw FormatException('Expected "$key" to be a boolean.');
  }
  return value;
}

List<String> _requiredStringList(Map<String, Object?> json, String key) {
  final value = json[key];
  if (value is! List<Object?> || value.any((item) => item is! String)) {
    throw FormatException('Expected "$key" to be a string array.');
  }
  return value.cast<String>().toList(growable: false);
}
