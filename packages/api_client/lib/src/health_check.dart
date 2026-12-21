final class HealthCheck {
  const HealthCheck({
    required this.status,
    required this.service,
    required this.version,
  });

  factory HealthCheck.fromJson(Map<String, Object?> json) {
    final status = json['status'];
    final service = json['service'];
    final version = json['version'];
    if (status is! String || service is! String || version is! String) {
      throw const FormatException('Invalid health-check response.');
    }
    return HealthCheck(status: status, service: service, version: version);
  }

  final String status;
  final String service;
  final String version;

  bool get isHealthy => status == 'ok';
}
