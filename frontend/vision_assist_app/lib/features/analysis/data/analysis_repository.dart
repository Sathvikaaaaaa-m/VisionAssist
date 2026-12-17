import 'package:dio/dio.dart' show CancelToken;

import '../../../shared/models/analyze_response.dart';
import '../../../shared/models/health_response.dart';
import '../../../shared/models/image_input.dart';

/// Backend-agnostic contract for checking health and analyzing images.
abstract interface class AnalysisRepository {
  /// Checks backend health via `GET /health`.
  Future<HealthResponse> checkHealth();

  /// Submits [input] for multimodal scene analysis via `POST /analyze`.
  ///
  /// Throws an [ApiException] subclass on validation, transport, HTTP, or
  /// malformed-payload errors. Preserves HTTP 200 [AnalyzeResponse] instances
  /// even when `AnalyzeResponse.status` is `partial_success` or `error`.
  ///
  /// Cancelling [cancelToken] stops waiting for the response and throws a
  /// [RequestCancelledException]. The backend may still finish an analysis it
  /// has already started. Use a new token for each submission, because a
  /// cancelled token cannot be reused.
  Future<AnalyzeResponse> analyzeImage(
    ImageInput input, {
    CancelToken? cancelToken,
  });
}
