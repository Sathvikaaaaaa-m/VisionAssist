import 'package:dio/dio.dart';

import '../config/api_config.dart';

/// Factory for configured [Dio] instances communicating with VisionAssist.
abstract final class DioClientFactory {
  /// Builds a [Dio] client using centralized [config].
  ///
  /// An optional [httpClientAdapter] can be injected in tests without
  /// touching live network transport or registering payload-logging
  /// interceptors.
  static Dio create(ApiConfig config, {HttpClientAdapter? httpClientAdapter}) {
    final dio = Dio(
      BaseOptions(
        baseUrl: config.normalizedBaseUrl,
        connectTimeout: config.connectTimeout,
        sendTimeout: config.sendTimeout,
        receiveTimeout: config.receiveTimeout,
        responseType: ResponseType.json,
        headers: const <String, dynamic>{'Accept': 'application/json'},
      ),
    );
    if (httpClientAdapter != null) {
      dio.httpClientAdapter = httpClientAdapter;
    }
    return dio;
  }
}
