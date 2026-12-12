import 'api_enums.dart';

/// Measured backend CPU execution timings in milliseconds.
class TimingsMetadata {
  const TimingsMetadata({
    this.objectDetectionMs,
    this.ocrMs,
    this.depthEstimationMs,
    this.depthPostprocessMs,
    this.objectDepthAssociationMs,
    this.contextFusionMs,
    this.vlmMs,
    required this.totalAnalysisMs,
  });

  factory TimingsMetadata.fromJson(Map<String, dynamic> json) {
    return TimingsMetadata(
      objectDetectionMs: parseNullableDouble(json, 'object_detection_ms'),
      ocrMs: parseNullableDouble(json, 'ocr_ms'),
      depthEstimationMs: parseNullableDouble(json, 'depth_estimation_ms'),
      depthPostprocessMs: parseNullableDouble(json, 'depth_postprocess_ms'),
      objectDepthAssociationMs: parseNullableDouble(
        json,
        'object_depth_association_ms',
      ),
      contextFusionMs: parseNullableDouble(json, 'context_fusion_ms'),
      vlmMs: parseNullableDouble(json, 'vlm_ms'),
      totalAnalysisMs: parseRequiredDouble(json, 'total_analysis_ms'),
    );
  }

  final double? objectDetectionMs;
  final double? ocrMs;
  final double? depthEstimationMs;
  final double? depthPostprocessMs;
  final double? objectDepthAssociationMs;
  final double? contextFusionMs;
  final double? vlmMs;
  final double totalAnalysisMs;

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'object_detection_ms': objectDetectionMs,
      'ocr_ms': ocrMs,
      'depth_estimation_ms': depthEstimationMs,
      'depth_postprocess_ms': depthPostprocessMs,
      'object_depth_association_ms': objectDepthAssociationMs,
      'context_fusion_ms': contextFusionMs,
      'vlm_ms': vlmMs,
      'total_analysis_ms': totalAnalysisMs,
    };
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is TimingsMetadata &&
            runtimeType == other.runtimeType &&
            objectDetectionMs == other.objectDetectionMs &&
            ocrMs == other.ocrMs &&
            depthEstimationMs == other.depthEstimationMs &&
            depthPostprocessMs == other.depthPostprocessMs &&
            objectDepthAssociationMs == other.objectDepthAssociationMs &&
            contextFusionMs == other.contextFusionMs &&
            vlmMs == other.vlmMs &&
            totalAnalysisMs == other.totalAnalysisMs;
  }

  @override
  int get hashCode => Object.hash(
    objectDetectionMs,
    ocrMs,
    depthEstimationMs,
    depthPostprocessMs,
    objectDepthAssociationMs,
    contextFusionMs,
    vlmMs,
    totalAnalysisMs,
  );
}
