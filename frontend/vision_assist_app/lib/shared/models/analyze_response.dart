import 'analysis_result.dart';
import 'api_enums.dart';
import 'image_metadata.dart';
import 'module_status.dart';
import 'timings_metadata.dart';

export 'api_enums.dart' show AnalyzeOverallStatus;

/// Top-level response schema for `POST /analyze`.
class AnalyzeResponse {
  const AnalyzeResponse({
    required this.requestId,
    required this.status,
    required this.message,
    required this.image,
    required this.analysis,
    required this.moduleStatus,
    required this.timingsMs,
  });

  factory AnalyzeResponse.fromJson(Map<String, dynamic> json) {
    return AnalyzeResponse(
      requestId: parseRequiredString(json, 'request_id'),
      status: AnalyzeOverallStatus.fromJson(json['status']),
      message: parseRequiredString(json, 'message'),
      image: ImageMetadata.fromJson(parseRequiredMap(json, 'image')),
      analysis: AnalysisResult.fromJson(parseRequiredMap(json, 'analysis')),
      moduleStatus: ModuleStatusSummary.fromJson(
        parseRequiredMap(json, 'module_status'),
      ),
      timingsMs: TimingsMetadata.fromJson(parseRequiredMap(json, 'timings_ms')),
    );
  }

  final String requestId;
  final AnalyzeOverallStatus status;
  final String message;
  final ImageMetadata image;
  final AnalysisResult analysis;
  final ModuleStatusSummary moduleStatus;
  final TimingsMetadata timingsMs;

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'request_id': requestId,
      'status': status.toJson(),
      'message': message,
      'image': image.toJson(),
      'analysis': analysis.toJson(),
      'module_status': moduleStatus.toJson(),
      'timings_ms': timingsMs.toJson(),
    };
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is AnalyzeResponse &&
            runtimeType == other.runtimeType &&
            requestId == other.requestId &&
            status == other.status &&
            message == other.message &&
            image == other.image &&
            analysis == other.analysis &&
            moduleStatus == other.moduleStatus &&
            timingsMs == other.timingsMs;
  }

  @override
  int get hashCode => Object.hash(
    requestId,
    status,
    message,
    image,
    analysis,
    moduleStatus,
    timingsMs,
  );
}
