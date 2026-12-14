import 'api_enums.dart';

export 'api_enums.dart' show ModuleRunStatus;

/// Execution status of an individual backend AI module.
class ModuleExecutionStatus {
  const ModuleExecutionStatus({required this.status, this.error});

  factory ModuleExecutionStatus.fromJson(Map<String, dynamic> json) {
    return ModuleExecutionStatus(
      status: ModuleRunStatus.fromJson(json['status']),
      error: parseNullableString(json, 'error'),
    );
  }

  final ModuleRunStatus status;
  final String? error;

  Map<String, dynamic> toJson() {
    return <String, dynamic>{'status': status.toJson(), 'error': error};
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is ModuleExecutionStatus &&
            runtimeType == other.runtimeType &&
            status == other.status &&
            error == other.error;
  }

  @override
  int get hashCode => Object.hash(status, error);
}

/// Per-module execution status breakdown for graceful degradation.
class ModuleStatusSummary {
  const ModuleStatusSummary({
    required this.objectDetection,
    required this.ocr,
    required this.depthEstimation,
    required this.contextFusion,
    required this.vlm,
  });

  factory ModuleStatusSummary.fromJson(Map<String, dynamic> json) {
    return ModuleStatusSummary(
      objectDetection: ModuleExecutionStatus.fromJson(
        parseRequiredMap(json, 'object_detection'),
      ),
      ocr: ModuleExecutionStatus.fromJson(parseRequiredMap(json, 'ocr')),
      depthEstimation: ModuleExecutionStatus.fromJson(
        parseRequiredMap(json, 'depth_estimation'),
      ),
      contextFusion: ModuleExecutionStatus.fromJson(
        parseRequiredMap(json, 'context_fusion'),
      ),
      vlm: ModuleExecutionStatus.fromJson(parseRequiredMap(json, 'vlm')),
    );
  }

  final ModuleExecutionStatus objectDetection;
  final ModuleExecutionStatus ocr;
  final ModuleExecutionStatus depthEstimation;
  final ModuleExecutionStatus contextFusion;
  final ModuleExecutionStatus vlm;

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'object_detection': objectDetection.toJson(),
      'ocr': ocr.toJson(),
      'depth_estimation': depthEstimation.toJson(),
      'context_fusion': contextFusion.toJson(),
      'vlm': vlm.toJson(),
    };
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is ModuleStatusSummary &&
            runtimeType == other.runtimeType &&
            objectDetection == other.objectDetection &&
            ocr == other.ocr &&
            depthEstimation == other.depthEstimation &&
            contextFusion == other.contextFusion &&
            vlm == other.vlm;
  }

  @override
  int get hashCode =>
      Object.hash(objectDetection, ocr, depthEstimation, contextFusion, vlm);
}
