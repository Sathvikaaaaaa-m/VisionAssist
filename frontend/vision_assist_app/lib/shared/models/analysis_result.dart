import 'api_enums.dart';
import 'context_fusion_result.dart';
import 'depth_analysis.dart';
import 'detected_object.dart';
import 'recognized_text.dart';

/// Scene analysis payload returned inside `AnalyzeResponse`.
class AnalysisResult {
  const AnalysisResult({
    this.objects = const [],
    this.recognizedText = const [],
    this.depth,
    this.context,
    this.sceneDescription,
  });

  factory AnalysisResult.fromJson(Map<String, dynamic> json) {
    final depthMap = parseNullableMap(json, 'depth');
    final contextMap = parseNullableMap(json, 'context');
    return AnalysisResult(
      objects: parseObjectList(json, 'objects', DetectedObject.fromJson),
      recognizedText: parseObjectList(
        json,
        'recognized_text',
        RecognizedText.fromJson,
      ),
      depth: depthMap == null ? null : DepthAnalysis.fromJson(depthMap),
      context: contextMap == null
          ? null
          : ContextFusionResult.fromJson(contextMap),
      sceneDescription: parseNullableString(json, 'scene_description'),
    );
  }

  final List<DetectedObject> objects;
  final List<RecognizedText> recognizedText;
  final DepthAnalysis? depth;
  final ContextFusionResult? context;
  final String? sceneDescription;

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'objects': objects.map((obj) => obj.toJson()).toList(),
      'recognized_text': recognizedText.map((item) => item.toJson()).toList(),
      'depth': depth?.toJson(),
      'context': context?.toJson(),
      'scene_description': sceneDescription,
    };
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is AnalysisResult &&
            runtimeType == other.runtimeType &&
            listsEqual(objects, other.objects) &&
            listsEqual(recognizedText, other.recognizedText) &&
            depth == other.depth &&
            context == other.context &&
            sceneDescription == other.sceneDescription;
  }

  @override
  int get hashCode => Object.hash(
    Object.hashAll(objects),
    Object.hashAll(recognizedText),
    depth,
    context,
    sceneDescription,
  );
}
