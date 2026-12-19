import 'package:flutter/foundation.dart';

/// Centralized network and upload constraint configuration for VisionAssist.
class ApiConfig {
  const ApiConfig({
    this.baseUrl = defaultEmulatorBaseUrl,
    this.healthEndpoint = '/health',
    this.analyzeEndpoint = '/analyze',
    this.analyzeFileField = 'file',
    this.maxUploadSizeBytes = defaultMaxUploadSizeBytes,
    this.maxImageWidth = defaultMaxImageWidth,
    this.maxImageHeight = defaultMaxImageHeight,
    this.maxImagePixels = defaultMaxImagePixels,
    this.allowedMimeTypes = defaultAllowedMimeTypes,
    this.connectTimeout = defaultConnectTimeout,
    this.sendTimeout = defaultSendTimeout,
    this.receiveTimeout = defaultReceiveTimeout,
  });

  /// Creates an ApiConfig using the configured API_BASE_URL.
  factory ApiConfig.fromEnvironment({
    String baseUrl = _envBaseUrl,
    bool requireHttps = !kDebugMode,
  }) {
    final trimmed = baseUrl.trim();

    if (trimmed.isEmpty) {
      if (requireHttps) {
        throw ArgumentError('API_BASE_URL must be configured with HTTPS.');
      }
      return const ApiConfig();
    }

    final uri = Uri.tryParse(trimmed);

    if (uri == null ||
        uri.host.isEmpty ||
        (uri.scheme != 'http' && uri.scheme != 'https')) {
      throw ArgumentError('API_BASE_URL must be a valid HTTP or HTTPS URL.');
    }

    if (requireHttps && uri.scheme != 'https') {
      throw ArgumentError('API_BASE_URL must use HTTPS.');
    }

    return ApiConfig(baseUrl: trimmed);
  }

  static const String defaultEmulatorBaseUrl = 'http://10.0.2.2:8000';

  static const String _envBaseUrl = String.fromEnvironment('API_BASE_URL');

  static const int defaultMaxUploadSizeMb = 10;
  static const int defaultMaxUploadSizeBytes =
      defaultMaxUploadSizeMb * 1024 * 1024;
  static const int defaultMaxImageWidth = 8192;
  static const int defaultMaxImageHeight = 8192;
  static const int defaultMaxImagePixels = 25000000;

  static const Set<String> defaultAllowedMimeTypes = <String>{
    'image/jpeg',
    'image/jpg',
    'image/png',
    'image/webp',
  };

  static const Set<String> defaultAllowedExtensions = <String>{
    '.jpg',
    '.jpeg',
    '.png',
    '.webp',
  };

  static const Duration defaultConnectTimeout = Duration(seconds: 10);
  static const Duration defaultSendTimeout = Duration(seconds: 30);
  static const Duration defaultReceiveTimeout = Duration(seconds: 210);

  final String baseUrl;
  final String healthEndpoint;
  final String analyzeEndpoint;
  final String analyzeFileField;
  final int maxUploadSizeBytes;
  final int maxImageWidth;
  final int maxImageHeight;
  final int maxImagePixels;
  final Set<String> allowedMimeTypes;
  final Duration connectTimeout;
  final Duration sendTimeout;
  final Duration receiveTimeout;

  /// Base URL normalized without trailing slashes.
  String get normalizedBaseUrl {
    var trimmed = baseUrl.trim();
    while (trimmed.endsWith('/')) {
      trimmed = trimmed.substring(0, trimmed.length - 1);
    }
    return trimmed;
  }

  /// Resolves an endpoint path relative to [normalizedBaseUrl].
  Uri endpointUri(String endpoint) {
    final normalizedPath = endpoint.startsWith('/') ? endpoint : '/$endpoint';
    return Uri.parse('$normalizedBaseUrl$normalizedPath');
  }

  Uri get healthUri => endpointUri(healthEndpoint);

  Uri get analyzeUri => endpointUri(analyzeEndpoint);
}
