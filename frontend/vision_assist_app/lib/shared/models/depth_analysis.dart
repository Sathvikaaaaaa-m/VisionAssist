import 'api_enums.dart';

export 'api_enums.dart' show ModuleRunStatus;

/// Normalized relative depth range for the image.
class RelativeDepthRange {
  const RelativeDepthRange({required this.minimum, required this.maximum});

  factory RelativeDepthRange.fromJson(Map<String, dynamic> json) {
    return RelativeDepthRange(
      minimum: parseRequiredDouble(json, 'minimum'),
      maximum: parseRequiredDouble(json, 'maximum'),
    );
  }

  final double minimum;
  final double maximum;

  Map<String, dynamic> toJson() {
    return <String, dynamic>{'minimum': minimum, 'maximum': maximum};
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is RelativeDepthRange &&
            runtimeType == other.runtimeType &&
            minimum == other.minimum &&
            maximum == other.maximum;
  }

  @override
  int get hashCode => Object.hash(minimum, maximum);
}

/// Distribution of near, middle, and far pixels across the normalized depth map.
class DepthRegionSummary {
  const DepthRegionSummary({
    required this.nearRegionRatio,
    required this.middleRegionRatio,
    required this.farRegionRatio,
  });

  factory DepthRegionSummary.fromJson(Map<String, dynamic> json) {
    return DepthRegionSummary(
      nearRegionRatio: parseRequiredDouble(json, 'near_region_ratio'),
      middleRegionRatio: parseRequiredDouble(json, 'middle_region_ratio'),
      farRegionRatio: parseRequiredDouble(json, 'far_region_ratio'),
    );
  }

  final double nearRegionRatio;
  final double middleRegionRatio;
  final double farRegionRatio;

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'near_region_ratio': nearRegionRatio,
      'middle_region_ratio': middleRegionRatio,
      'far_region_ratio': farRegionRatio,
    };
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is DepthRegionSummary &&
            runtimeType == other.runtimeType &&
            nearRegionRatio == other.nearRegionRatio &&
            middleRegionRatio == other.middleRegionRatio &&
            farRegionRatio == other.farRegionRatio;
  }

  @override
  int get hashCode =>
      Object.hash(nearRegionRatio, middleRegionRatio, farRegionRatio);
}

/// Compact depth metadata returned in API responses (raw array omitted).
class DepthAnalysis {
  const DepthAnalysis({
    required this.status,
    required this.width,
    required this.height,
    required this.relativeDepthRange,
    required this.summary,
  });

  factory DepthAnalysis.fromJson(Map<String, dynamic> json) {
    return DepthAnalysis(
      status: ModuleRunStatus.fromJson(json['status']),
      width: parseRequiredInt(json, 'width'),
      height: parseRequiredInt(json, 'height'),
      relativeDepthRange: RelativeDepthRange.fromJson(
        parseRequiredMap(json, 'relative_depth_range'),
      ),
      summary: DepthRegionSummary.fromJson(parseRequiredMap(json, 'summary')),
    );
  }

  final ModuleRunStatus status;
  final int width;
  final int height;
  final RelativeDepthRange relativeDepthRange;
  final DepthRegionSummary summary;

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'status': status.toJson(),
      'width': width,
      'height': height,
      'relative_depth_range': relativeDepthRange.toJson(),
      'summary': summary.toJson(),
    };
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is DepthAnalysis &&
            runtimeType == other.runtimeType &&
            status == other.status &&
            width == other.width &&
            height == other.height &&
            relativeDepthRange == other.relativeDepthRange &&
            summary == other.summary;
  }

  @override
  int get hashCode =>
      Object.hash(status, width, height, relativeDepthRange, summary);
}
