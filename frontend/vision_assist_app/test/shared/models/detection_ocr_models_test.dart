import 'package:flutter_test/flutter_test.dart';

import 'package:vision_assist_app/shared/models/bounding_box.dart';
import 'package:vision_assist_app/shared/models/detected_object.dart';
import 'package:vision_assist_app/shared/models/recognized_text.dart';
import 'package:vision_assist_app/shared/models/relative_depth_estimate.dart';

void main() {
  group('DetectedObject', () {
    test('deserializes object with nested relative_depth and round-trips', () {
      final json = <String, dynamic>{
        'label': 'bus',
        'confidence': 0.9402,
        'bounding_box': <String, dynamic>{
          'x1': 4,
          'y1': 229,
          'x2': 796,
          'y2': 728,
        },
        'relative_depth': <String, dynamic>{
          'value': 0.3614,
          'category': 'middle',
        },
      };

      final model = DetectedObject.fromJson(json);

      expect(model.label, 'bus');
      expect(model.confidence, 0.9402);
      expect(
        model.boundingBox,
        const BoundingBox(x1: 4, y1: 229, x2: 796, y2: 728),
      );
      expect(
        model.relativeDepth,
        const RelativeDepthEstimate(
          value: 0.3614,
          category: RelativeDepthCategory.middle,
        ),
      );
      expect(model.toJson(), equals(json));
      expect(DetectedObject.fromJson(model.toJson()), equals(model));
    });

    test('handles nullable relative_depth and integer confidence', () {
      final json = <String, dynamic>{
        'label': 'person',
        'confidence': 1,
        'bounding_box': <String, dynamic>{
          'x1': 0,
          'y1': 10,
          'x2': 50,
          'y2': 100,
        },
        'relative_depth': null,
      };

      final model = DetectedObject.fromJson(json);

      expect(model.confidence, 1.0);
      expect(model.relativeDepth, isNull);
      expect(model.toJson(), equals(json));
    });
  });

  group('RecognizedText', () {
    test('deserializes valid JSON and round-trips', () {
      final json = <String, dynamic>{
        'text': 'EMT',
        'confidence': 0.9999,
        'bounding_box': <String, dynamic>{
          'x1': 453,
          'y1': 327,
          'x2': 476,
          'y2': 338,
        },
      };

      final model = RecognizedText.fromJson(json);

      expect(model.text, 'EMT');
      expect(model.confidence, 0.9999);
      expect(
        model.boundingBox,
        const BoundingBox(x1: 453, y1: 327, x2: 476, y2: 338),
      );
      expect(model.toJson(), equals(json));
      expect(RecognizedText.fromJson(model.toJson()), equals(model));
    });
  });
}
