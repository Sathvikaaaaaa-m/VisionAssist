/// Timeout phase during an API request.
enum RequestTimeoutType { connect, send, receive }

/// UI-independent base exception for all VisionAssist API & validation errors.
sealed class ApiException implements Exception {
  const ApiException({
    required this.message,
    this.statusCode,
    this.errorCode,
    this.requestId,
    this.retryAfter,
  });

  final String message;
  final int? statusCode;
  final String? errorCode;
  final String? requestId;
  final Duration? retryAfter;

  @override
  String toString() {
    final parts = <String>[
      if (statusCode != null) 'status=$statusCode',
      if (errorCode != null) 'code=$errorCode',
      if (requestId != null) 'requestId=$requestId',
      if (retryAfter != null) 'retryAfter=${retryAfter!.inSeconds}s',
    ];
    final suffix = parts.isEmpty ? '' : ' (${parts.join(', ')})';
    return '$runtimeType: $message$suffix';
  }
}

/// Raised when the backend host cannot be reached or the connection drops.
final class NetworkConnectionException extends ApiException {
  const NetworkConnectionException({
    super.message = 'Unable to connect to the VisionAssist server.',
    super.requestId,
  }) : super(errorCode: 'network_connection_error');
}

/// Raised when connecting, uploading, or waiting for analysis times out.
final class RequestTimeoutException extends ApiException {
  const RequestTimeoutException({
    super.message = 'The request timed out. Please try again.',
    this.timeoutType = RequestTimeoutType.receive,
    super.requestId,
  }) : super(errorCode: 'request_timeout');

  final RequestTimeoutType timeoutType;
}

/// Raised when the caller deliberately cancels a request before it completes.
///
/// This is not a failure, so it should not be reported to the user as one.
final class RequestCancelledException extends ApiException {
  const RequestCancelledException({
    super.message = 'The request was cancelled.',
    super.requestId,
  }) : super(errorCode: 'request_cancelled');
}

/// Raised for HTTP `4xx` / `5xx` responses returned by the backend or proxy.
final class HttpApiException extends ApiException {
  const HttpApiException({
    required int super.statusCode,
    required super.message,
    super.errorCode,
    super.requestId,
    super.retryAfter,
  });
}

/// Raised when the server response is malformed or violates the expected contract.
final class InvalidResponseException extends ApiException {
  const InvalidResponseException({
    super.message = 'Received an invalid response from the server.',
    super.statusCode,
    super.requestId,
  }) : super(errorCode: 'invalid_response');
}

/// Raised when client-side image input pre-validation fails before upload.
final class RequestValidationException extends ApiException {
  const RequestValidationException({
    required super.message,
    required String super.errorCode,
  });
}
