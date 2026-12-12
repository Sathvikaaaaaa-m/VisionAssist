import 'api_enums.dart';
import 'bounding_box.dart';

/// Single text region recognized by PaddleOCR.
class RecognizedText {
  const RecognizedText({
    required this.text,
    required this.confidence,
    required this.boundingBox,
  });

  factory RecognizedText.fromJson(Map<String, dynamic> json) {
    return RecognizedText(
      text: parseRequiredString(json, 'text'),
      confidence: parseRequiredDouble(json, 'confidence'),
      boundingBox: BoundingBox.fromJson(parseRequiredMap(json, 'bounding_box')),
    );
  }

  final String text;
  final double confidence;
  final BoundingBox boundingBox;

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'text': text,
      'confidence': confidence,
      'bounding_box': boundingBox.toJson(),
    };
  }

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is RecognizedText &&
            runtimeType == other.runtimeType &&
            text == other.text &&
            confidence == other.confidence &&
            boundingBox == other.boundingBox;
  }

  @override
  int get hashCode => Object.hash(text, confidence, boundingBox);
}
