import 'api_enums.dart';
import 'bounding_box.dart';
import 'relative_depth_estimate.dart';

/// Single object detected by YOLO11n with optional Phase 3 relative depth.
class DetectedObject {
  const DetectedObject({
    required this.label,
    required this.confidence,
    required this.boundingBox,
    this.relativeDepth,
  });

  factory DetectedObject.fromJson(Map<String, dynamic> json) {
    final depthMap = parseNullableMap(json, 'relative_depth');
    return DetectedObject(
      label: parseRequiredString(json, 'label'),
      confidence: parseRequiredDouble(json, 'confidence'),
      boundingBox: BoundingBox.fromJson(parseRequiredMap(json, 'bounding_box')),
      relativeDepth: depthMap == null
          ? null
          : RelativeDepthEstimate.fromJson(depthMap),
    );
  }

  final String label;
  final double confidence;
  final BoundingBox boundingBox;
  final RelativeDepthEstimate? relativeDepth;

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'label': label,
      'confidence': confidence,
      'bounding_box': boundingBox.toJson(),
      'relative_depth': relativeDepth?.toJson(),
    };
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is DetectedObject &&
            runtimeType == other.runtimeType &&
            label == other.label &&
            confidence == other.confidence &&
            boundingBox == other.boundingBox &&
            relativeDepth == other.relativeDepth;
  }

  @override
  int get hashCode =>
      Object.hash(label, confidence, boundingBox, relativeDepth);
}
