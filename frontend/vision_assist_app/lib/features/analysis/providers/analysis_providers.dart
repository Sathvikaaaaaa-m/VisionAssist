import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/api_config.dart';
import '../../../core/network/dio_client.dart';
import '../data/analysis_repository.dart';
import '../data/dio_analysis_repository.dart';

/// Provides centralized API configuration for the VisionAssist frontend.
final apiConfigProvider = Provider<ApiConfig>((ref) {
  return ApiConfig.fromEnvironment();
});

/// Provides the shared [Dio] client configured from [apiConfigProvider].
final dioProvider = Provider<Dio>((ref) {
  final config = ref.watch(apiConfigProvider);
  final dio = DioClientFactory.create(config);
  ref.onDispose(dio.close);
  return dio;
});

/// Provides the [AnalysisRepository] implementation for health checks and `/analyze`.
final analysisRepositoryProvider = Provider<AnalysisRepository>((ref) {
  final dio = ref.watch(dioProvider);
  final config = ref.watch(apiConfigProvider);
  return DioAnalysisRepository(dio: dio, config: config);
});
