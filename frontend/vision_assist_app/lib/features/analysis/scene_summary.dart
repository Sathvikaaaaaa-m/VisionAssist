import '../../shared/models/analyze_response.dart';
import '../../shared/models/context_fusion_result.dart';
import '../../shared/models/detected_object.dart';
import '../../shared/models/module_status.dart';

/// User-facing details of one detected object.
class SceneObject {
  const SceneObject({
    required this.label,
    required this.details,
    required this.isNear,
  });

  final String label;

  /// Confidence, relative depth, position, and nearby text, when available.
  final String details;
  final bool isNear;
}

/// Readable summary of an [AnalyzeResponse], shared by the screen and speech.
///
/// Relative depth is described only in words, because the backend does not
/// measure physical distance.
class SceneSummary {
  const SceneSummary._({
    required this.description,
    required this.objects,
    required this.texts,
    required this.depth,
    required this.notices,
    required this.isEmpty,
  });

  factory SceneSummary.fromResponse(AnalyzeResponse response) {
    final analysis = response.analysis;
    final modules = response.moduleStatus;
    final objects = _objects(response);
    final texts = [
      for (final item in analysis.recognizedText)
        if (item.text.trim().isNotEmpty) item.text.trim(),
    ];
    final generated = analysis.sceneDescription?.trim() ?? '';
    final searchedEverything =
        modules.objectDetection.status == ModuleRunStatus.success &&
        modules.ocr.status == ModuleRunStatus.success;
    final hasNoFindings = objects.isEmpty && texts.isEmpty && generated.isEmpty;

    return SceneSummary._(
      description: _limit(
        generated.isNotEmpty
            ? generated
            : _fallbackDescription(objects, texts, searchedEverything),
      ),
      objects: objects,
      texts: texts,
      depth: _depth(response),
      notices: _notices(modules),
      isEmpty: hasNoFindings && searchedEverything,
    );
  }

  /// Android speech engines reject text longer than 4000 characters.
  static const int maxDescriptionLength = 3500;

  /// Description shown on screen and read aloud.
  final String description;
  final List<SceneObject> objects;
  final List<String> texts;

  /// Relative depth of the whole image, or `null` when unavailable.
  final String? depth;

  /// Explanations for analysis modules that did not produce results.
  final List<String> notices;

  /// Whether the analysis ran but found nothing to describe.
  final bool isEmpty;

  static List<SceneObject> _objects(AnalyzeResponse response) {
    final detected = response.analysis.objects;
    final fused = response.analysis.context?.objects ?? const <FusedObject>[];
    // Fused objects add position and text, but fusion can drop some objects.
    if (fused.isNotEmpty && fused.length >= detected.length) {
      return [
        for (final item in fused)
          _object(
            label: item.label,
            confidence: item.confidence,
            category: item.relativeDepth?.category,
            position: item.imagePosition,
            texts: [
              for (final text in item.associatedText)
                if (text.text.trim().isNotEmpty) text.text.trim(),
            ],
          ),
      ];
    }
    return [
      for (final DetectedObject item in detected)
        _object(
          label: item.label,
          confidence: item.confidence,
          category: item.relativeDepth?.category,
        ),
    ];
  }

  static SceneObject _object({
    required String label,
    required double confidence,
    RelativeDepthCategory? category,
    ImagePosition? position,
    List<String> texts = const [],
  }) {
    final details = <String>[
      ?_proximity(category),
      ?_position(position),
      '${(confidence * 100).round()}% confidence',
      if (texts.isNotEmpty) 'text: ${texts.join(', ')}',
    ];
    return SceneObject(
      label: _capitalize(label),
      details: _capitalize(details.join(', ')),
      isNear: category == RelativeDepthCategory.near,
    );
  }

  static String? _proximity(RelativeDepthCategory? category) {
    return switch (category) {
      RelativeDepthCategory.near => 'relatively near',
      RelativeDepthCategory.middle => 'at middle depth',
      RelativeDepthCategory.far => 'relatively far',
      RelativeDepthCategory.unknown || null => null,
    };
  }

  static String? _position(ImagePosition? position) {
    if (position == null ||
        position.horizontal.isUnknown ||
        position.vertical.isUnknown) {
      return null;
    }
    final words = [
      if (position.vertical != VerticalPosition.middle)
        position.vertical.jsonValue,
      if (position.horizontal != HorizontalPosition.center)
        position.horizontal.jsonValue,
    ];
    if (words.isEmpty) {
      return 'in the center of the image';
    }
    final preposition = position.vertical == VerticalPosition.middle
        ? 'on'
        : 'at';
    return '$preposition the ${words.join(' ')} of the image';
  }

  static String? _depth(AnalyzeResponse response) {
    final depth = response.analysis.depth;
    if (depth == null || depth.status != ModuleRunStatus.success) {
      return null;
    }
    String percent(double ratio) => '${(ratio * 100).round()}%';
    final summary = depth.summary;
    return 'Near areas: ${percent(summary.nearRegionRatio)}. '
        'Middle areas: ${percent(summary.middleRegionRatio)}. '
        'Far areas: ${percent(summary.farRegionRatio)}.';
  }

  static List<String> _notices(ModuleStatusSummary modules) {
    return [
      ?_notice('Object detection', modules.objectDetection),
      ?_notice('Text reading', modules.ocr),
      ?_notice('Relative depth', modules.depthEstimation),
      ?_notice('Object position', modules.contextFusion),
      ?_notice('The AI scene description', modules.vlm),
    ];
  }

  static String? _notice(String name, ModuleExecutionStatus module) {
    return switch (module.status) {
      ModuleRunStatus.success => null,
      ModuleRunStatus.disabled => '$name is turned off on the server.',
      ModuleRunStatus.error ||
      ModuleRunStatus.unknown => '$name was not available for this image.',
    };
  }

  static String _fallbackDescription(
    List<SceneObject> objects,
    List<String> texts,
    bool searchedEverything,
  ) {
    if (objects.isEmpty && texts.isEmpty) {
      return searchedEverything
          ? 'No objects or text were found in this image.'
          : 'There is not enough information to describe this image.';
    }
    final near = objects.where((item) => item.isNear);
    return [
      if (objects.isNotEmpty) 'Objects found: ${_countLabels(objects)}.',
      if (near.isNotEmpty) 'Relatively near: ${_countLabels(near)}.',
      if (texts.isNotEmpty) 'Text found: ${texts.join(', ')}.',
    ].join(' ');
  }

  static String _countLabels(Iterable<SceneObject> objects) {
    final counts = <String, int>{};
    for (final item in objects) {
      counts.update(
        item.label.toLowerCase(),
        (count) => count + 1,
        ifAbsent: () => 1,
      );
    }
    return [
      for (final MapEntry(key: label, value: count) in counts.entries)
        count == 1 ? label : '$label ($count)',
    ].join(', ');
  }

  static String _limit(String text) {
    return text.length <= maxDescriptionLength
        ? text
        : '${text.substring(0, maxDescriptionLength)}...';
  }

  static String _capitalize(String text) {
    return text.isEmpty ? text : text[0].toUpperCase() + text.substring(1);
  }
}
