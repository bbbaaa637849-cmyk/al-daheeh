import 'dart:io';
import 'dart:math';

import 'package:api_client/api_client.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

abstract interface class DeviceMetadataProvider {
  Future<DeviceMetadata> read();
}

final class SecureDeviceMetadataProvider implements DeviceMetadataProvider {
  SecureDeviceMetadataProvider({FlutterSecureStorage? storage})
      : _storage = storage ?? const FlutterSecureStorage();

  static const _installationKey = 'authentication.installation_id';
  final FlutterSecureStorage _storage;

  @override
  Future<DeviceMetadata> read() async {
    var installationId = await _storage.read(key: _installationKey);
    if (installationId == null) {
      installationId = _newInstallationId();
      await _storage.write(key: _installationKey, value: installationId);
    }
    final platform = _platformName();
    return DeviceMetadata(
      installationId: installationId,
      deviceName: '${_displayPlatform(platform)} device',
      platform: platform,
      osVersion: _bounded(Platform.operatingSystemVersion, 120),
    );
  }

  String _newInstallationId() {
    final random = Random.secure();
    return List.generate(
      32,
      (_) => random.nextInt(16).toRadixString(16),
    ).join();
  }

  String _platformName() {
    if (Platform.isAndroid) return 'android';
    if (Platform.isIOS) return 'ios';
    if (Platform.isWindows) return 'windows';
    if (Platform.isMacOS) return 'macos';
    if (Platform.isLinux) return 'linux';
    return 'unknown';
  }

  String _displayPlatform(String value) => switch (value) {
        'android' => 'Android',
        'ios' => 'iOS',
        'windows' => 'Windows',
        'macos' => 'macOS',
        'linux' => 'Linux',
        _ => 'Unknown',
      };

  String _bounded(String value, int maxLength) {
    final normalized = value.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (normalized.isEmpty) return 'Unknown';
    return normalized.length <= maxLength
        ? normalized
        : normalized.substring(0, maxLength);
  }
}
