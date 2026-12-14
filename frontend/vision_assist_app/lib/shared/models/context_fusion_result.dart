import 'api_enums.dart';
import 'bounding_box.dart';

export 'api_enums.dart'
    show
        HorizontalPosition,
        ModuleRunStatus,
        RelativeDepthCategory,
        SpatialRelationType,
        TextAssociationMethod,
        VerticalPosition;

/// Object position within the 2D image frame (not physical user-relative direction).
class ImagePosition {
  const ImagePosition({required this.horizontal, required this.vertical});

  factory ImagePosition.fromJson(Map<String, dynamic> json) {
    return ImagePosition(
      horizontal: HorizontalPosition.fromJson(json['horizontal']),
      vertical: VerticalPosition.fromJson(json['vertical']),
    );
  }

  final HorizontalPosition horizontal;
  final VerticalPosition vertical;

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'horizontal': horizontal.toJson(),
      'vertical': vertical.toJson(),
    };
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is ImagePosition &&
            runtimeType == other.runtimeType &&
            horizontal == other.horizontal &&
            vertical == other.vertical;
  }

  @override
  int get hashCode => Object.hash(horizontal, vertical);
}

/// Relative depth score and category preserved for context fusion.
class FusedRelativeDepth {
  const FusedRelativeDepth({required this.score, required this.category});

  factory FusedRelativeDepth.fromJson(Map<String, dynamic> json) {
    return FusedRelativeDepth(
      score: parseRequiredDouble(json, 'score'),
      category: RelativeDepthCategory.fromJson(json['category']),
    );
  }

  final double score;
  final RelativeDepthCategory category;

  Map<String, dynamic> toJson() {
    return <String, dynamic>{'score': score, 'category': category.toJson()};
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is FusedRelativeDepth &&
            runtimeType == other.runtimeType &&
            score == other.score &&
            category == other.category;
  }

  @override
  int get hashCode => Object.hash(score, category);
}

/// OCR text region geometrically associated with a detected object.
class AssociatedTextItem {
  const AssociatedTextItem({
    required this.text,
    required this.confidence,
    required this.boundingBox,
    required this.associationMethod,
    required this.associationConfidence,
  });

  factory AssociatedTextItem.fromJson(Map<String, dynamic> json) {
    return AssociatedTextItem(
      text: parseRequiredString(json, 'text'),
      confidence: parseRequiredDouble(json, 'confidence'),
      boundingBox: BoundingBox.fromJson(parseRequiredMap(json, 'bounding_box')),
      associationMethod: TextAssociationMethod.fromJson(
        json['association_method'],
      ),
      associationConfidence: parseRequiredDouble(
        json,
        'association_confidence',
      ),
    );
  }

  final String text;
  final double confidence;
  final BoundingBox boundingBox;
  final TextAssociationMethod associationMethod;
  final double associationConfidence;

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'text': text,
      'confidence': confidence,
      'bounding_box': boundingBox.toJson(),
      'association_method': associationMethod.toJson(),
      'association_confidence': associationConfidence,
    };
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is AssociatedTextItem &&
            runtimeType == other.runtimeType &&
            text == other.text &&
            confidence == other.confidence &&
            boundingBox == other.boundingBox &&
            associationMethod == other.associationMethod &&
            associationConfidence == other.associationConfidence;
  }

  @override
  int get hashCode => Object.hash(
    text,
    confidence,
    boundingBox,
    associationMethod,
    associationConfidence,
  );
}

/// Structured object representation combining detection, position, depth, and OCR.
class FusedObject {
  const FusedObject({
    required this.objectId,
    required this.label,
    required this.confidence,
    required this.boundingBox,
    this.imagePosition,
    this.relativeDepth,
    this.associatedText = const [],
  });

  factory FusedObject.fromJson(Map<String, dynamic> json) {
    final posMap = parseNullableMap(json, 'image_position');
    final depthMap = parseNullableMap(json, 'relative_depth');
    return FusedObject(
      objectId: parseRequiredString(json, 'object_id'),
      label: parseRequiredString(json, 'label'),
      confidence: parseRequiredDouble(json, 'confidence'),
      boundingBox: BoundingBox.fromJson(parseRequiredMap(json, 'bounding_box')),
      imagePosition: posMap == null ? null : ImagePosition.fromJson(posMap),
      relativeDepth: depthMap == null
          ? null
          : FusedRelativeDepth.fromJson(depthMap),
      associatedText: parseObjectList(
        json,
        'associated_text',
        AssociatedTextItem.fromJson,
      ),
    );
  }

  final String objectId;
  final String label;
  final double confidence;
  final BoundingBox boundingBox;
  final ImagePosition? imagePosition;
  final FusedRelativeDepth? relativeDepth;
  final List<AssociatedTextItem> associatedText;

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'object_id': objectId,
      'label': label,
      'confidence': confidence,
      'bounding_box': boundingBox.toJson(),
      'image_position': imagePosition?.toJson(),
      'relative_depth': relativeDepth?.toJson(),
      'associated_text': associatedText.map((item) => item.toJson()).toList(),
    };
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is FusedObject &&
            runtimeType == other.runtimeType &&
            objectId == other.objectId &&
            label == other.label &&
            confidence == other.confidence &&
            boundingBox == other.boundingBox &&
            imagePosition == other.imagePosition &&
            relativeDepth == other.relativeDepth &&
            listsEqual(associatedText, other.associatedText);
  }

  @override
  int get hashCode => Object.hash(
    objectId,
    label,
    confidence,
    boundingBox,
    imagePosition,
    relativeDepth,
    Object.hashAll(associatedText),
  );
}

/// OCR text region with optional geometric association to an object.
class FusedRecognizedText {
  const FusedRecognizedText({
    required this.text,
    required this.confidence,
    required this.boundingBox,
    this.associatedObjectId,
    this.associationMethod,
    this.associationConfidence,
  });

  factory FusedRecognizedText.fromJson(Map<String, dynamic> json) {
    final rawMethod = json['association_method'];
    return FusedRecognizedText(
      text: parseRequiredString(json, 'text'),
      confidence: parseRequiredDouble(json, 'confidence'),
      boundingBox: BoundingBox.fromJson(parseRequiredMap(json, 'bounding_box')),
      associatedObjectId: parseNullableString(json, 'associated_object_id'),
      associationMethod: rawMethod == null
          ? null
          : TextAssociationMethod.fromJson(rawMethod),
      associationConfidence: parseNullableDouble(
        json,
        'association_confidence',
      ),
    );
  }

  final String text;
  final double confidence;
  final BoundingBox boundingBox;
  final String? associatedObjectId;
  final TextAssociationMethod? associationMethod;
  final double? associationConfidence;

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'text': text,
      'confidence': confidence,
      'bounding_box': boundingBox.toJson(),
      'associated_object_id': associatedObjectId,
      'association_method': associationMethod?.toJson(),
      'association_confidence': associationConfidence,
    };
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is FusedRecognizedText &&
            runtimeType == other.runtimeType &&
            text == other.text &&
            confidence == other.confidence &&
            boundingBox == other.boundingBox &&
            associatedObjectId == other.associatedObjectId &&
            associationMethod == other.associationMethod &&
            associationConfidence == other.associationConfidence;
  }

  @override
  int get hashCode => Object.hash(
    text,
    confidence,
    boundingBox,
    associatedObjectId,
    associationMethod,
    associationConfidence,
  );
}

/// Deterministic geometric or relative-depth relationship between two objects.
class SpatialRelationship {
  const SpatialRelationship({
    required this.subjectId,
    required this.relation,
    required this.objectId,
    this.evidence = const {},
  });

  factory SpatialRelationship.fromJson(Map<String, dynamic> json) {
    final rawEvidence = parseNullableMap(json, 'evidence');
    final parsedEvidence = <String, double>{};
    if (rawEvidence != null) {
      for (final entry in rawEvidence.entries) {
        final val = entry.value;
        if (val is! num) {
          throw FormatException(
            'Expected numeric value for evidence["${entry.key}"], got ${val.runtimeType}.',
          );
        }
        parsedEvidence[entry.key] = val.toDouble();
      }
    }
    return SpatialRelationship(
      subjectId: parseRequiredString(json, 'subject_id'),
      relation: SpatialRelationType.fromJson(json['relation']),
      objectId: parseRequiredString(json, 'object_id'),
      evidence: Map<String, double>.unmodifiable(parsedEvidence),
    );
  }

  final String subjectId;
  final SpatialRelationType relation;
  final String objectId;
  final Map<String, double> evidence;

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'subject_id': subjectId,
      'relation': relation.toJson(),
      'object_id': objectId,
      'evidence': Map<String, double>.from(evidence),
    };
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is SpatialRelationship &&
            runtimeType == other.runtimeType &&
            subjectId == other.subjectId &&
            relation == other.relation &&
            objectId == other.objectId &&
            mapsEqual(evidence, other.evidence);
  }

  @override
  int get hashCode => Object.hash(
    subjectId,
    relation,
    objectId,
    Object.hashAll(evidence.entries.map((e) => Object.hash(e.key, e.value))),
  );
}

/// Structured scene context produced by Phase 4 deterministic fusion.
class ContextFusionResult {
  const ContextFusionResult({
    required this.status,
    this.objects = const [],
    this.recognizedText = const [],
    this.relationships = const [],
    this.sceneFacts = const [],
  });

  factory ContextFusionResult.fromJson(Map<String, dynamic> json) {
    final rawFacts = json['scene_facts'];
    final List<String> facts;
    if (rawFacts == null) {
      facts = const [];
    } else if (rawFacts is List) {
      facts = List<String>.unmodifiable(
        rawFacts.map((item) {
          if (item is! String) {
            throw FormatException(
              'Expected string element in "scene_facts", got ${item.runtimeType}.',
            );
          }
          return item;
        }),
      );
    } else {
      throw FormatException(
        'Expected list field "scene_facts", got ${rawFacts.runtimeType}.',
      );
    }

    return ContextFusionResult(
      status: ModuleRunStatus.fromJson(json['status']),
      objects: parseObjectList(json, 'objects', FusedObject.fromJson),
      recognizedText: parseObjectList(
        json,
        'recognized_text',
        FusedRecognizedText.fromJson,
      ),
      relationships: parseObjectList(
        json,
        'relationships',
        SpatialRelationship.fromJson,
      ),
      sceneFacts: facts,
    );
  }

  final ModuleRunStatus status;
  final List<FusedObject> objects;
  final List<FusedRecognizedText> recognizedText;
  final List<SpatialRelationship> relationships;
  final List<String> sceneFacts;

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'status': status.toJson(),
      'objects': objects.map((obj) => obj.toJson()).toList(),
      'recognized_text': recognizedText.map((item) => item.toJson()).toList(),
      'relationships': relationships.map((rel) => rel.toJson()).toList(),
      'scene_facts': List<String>.from(sceneFacts),
    };
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is ContextFusionResult &&
            runtimeType == other.runtimeType &&
            status == other.status &&
            listsEqual(objects, other.objects) &&
            listsEqual(recognizedText, other.recognizedText) &&
            listsEqual(relationships, other.relationships) &&
            listsEqual(sceneFacts, other.sceneFacts);
  }

  @override
  int get hashCode => Object.hash(
    status,
    Object.hashAll(objects),
    Object.hashAll(recognizedText),
    Object.hashAll(relationships),
    Object.hashAll(sceneFacts),
  );
}
