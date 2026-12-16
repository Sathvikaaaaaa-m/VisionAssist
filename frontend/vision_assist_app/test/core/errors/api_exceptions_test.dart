import 'package:flutter_test/flutter_test.dart';

import 'package:vision_assist_app/core/errors/api_exceptions.dart';

void main() {
  group('ApiException hierarchy', () {
    test(
      'HttpApiException preserves status, errorCode, requestId, and retryAfter',
      () {
        const exc = HttpApiException(
          statusCode: 503,
          errorCode: 'service_busy',
          message: 'Analysis service is currently busy.',
          requestId: 'req-abc',
          retryAfter: Duration(seconds: 5),
        );

        expect(exc, isA<ApiException>());
        expect(exc.statusCode, 503);
        expect(exc.errorCode, 'service_busy');
        expect(exc.message, 'Analysis service is currently busy.');
        expect(exc.requestId, 'req-abc');
        expect(exc.retryAfter, const Duration(seconds: 5));
        expect(exc.toString(), contains('status=503'));
        expect(exc.toString(), contains('code=service_busy'));
        expect(exc.toString(), contains('requestId=req-abc'));
        expect(exc.toString(), contains('retryAfter=5s'));
      },
    );

    test('classifies transport, timeout, invalid response, and validation exceptions', () {
      const connection = NetworkConnectionException(requestId: 'r1');
      const timeout = RequestTimeoutException(
        timeoutType: RequestTimeoutType.connect,
        requestId: 'r2',
      );
      const invalid = InvalidResponseException(
        statusCode: 200,
        requestId: 'r3',
      );
      const validation = RequestValidationException(
        errorCode: 'empty_file',
        message: 'Empty file',
      );

      expect(connection, isA<ApiException>());
      expect(connection.errorCode, 'network_connection_error');
      expect(timeout.timeoutType, RequestTimeoutType.connect);
      expect(timeout.errorCode, 'request_timeout');
      expect(invalid.statusCode, 200);
      expect(validation.errorCode, 'empty_file');
      expect(validation.statusCode, isNull);
    });

    test('RequestCancelledException is distinct from a network failure', () {
      const ApiException cancelled = RequestCancelledException();

      expect(cancelled, isNot(isA<NetworkConnectionException>()));
      expect(cancelled.errorCode, 'request_cancelled');
      expect(cancelled.message, 'The request was cancelled.');
      expect(cancelled.statusCode, isNull);
      expect(cancelled.retryAfter, isNull);
    });
  });
}
