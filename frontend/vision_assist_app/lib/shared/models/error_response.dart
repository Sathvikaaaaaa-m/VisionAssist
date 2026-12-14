import 'api_enums.dart';

/// Standardized error response schema returned for `4xx` / `5xx` responses.
class ErrorResponse {
  const ErrorResponse({
    this.requestId,
    this.status = 'error',
    required this.errorCode,
    required this.message,
  });

  factory ErrorResponse.fromJson(Map<String, dynamic> json) {
    return ErrorResponse(
      requestId: parseNullableString(json, 'request_id'),
      status: parseNullableString(json, 'status') ?? 'error',
      errorCode: parseRequiredString(json, 'error_code'),
      message: parseRequiredString(json, 'message'),
    );
  }

  final String? requestId;
  final String status;
  final String errorCode;
  final String message;

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'request_id': requestId,
      'status': status,
      'error_code': errorCode,
      'message': message,
    };
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is ErrorResponse &&
            runtimeType == other.runtimeType &&
            requestId == other.requestId &&
            status == other.status &&
            errorCode == other.errorCode &&
            message == other.message;
  }

  @override
  int get hashCode => Object.hash(requestId, status, errorCode, message);
}
