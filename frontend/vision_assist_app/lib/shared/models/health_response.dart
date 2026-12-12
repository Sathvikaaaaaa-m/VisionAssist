import 'api_enums.dart';

/// Response model for `GET /health`.
class HealthResponse {
  const HealthResponse({
    required this.status,
    required this.service,
    required this.version,
  });

  factory HealthResponse.fromJson(Map<String, dynamic> json) {
    return HealthResponse(
      status: parseRequiredString(json, 'status'),
      service: parseRequiredString(json, 'service'),
      version: parseRequiredString(json, 'version'),
    );
  }

  final String status;
  final String service;
  final String version;

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'status': status,
      'service': service,
      'version': version,
    };
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is HealthResponse &&
            runtimeType == other.runtimeType &&
            status == other.status &&
            service == other.service &&
            version == other.version;
  }

  @override
  int get hashCode => Object.hash(status, service, version);
}
