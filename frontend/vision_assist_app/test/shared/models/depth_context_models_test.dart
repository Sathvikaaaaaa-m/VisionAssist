import 'package:flutter_test/flutter_test.dart';

import 'package:vision_assist_app/shared/models/bounding_box.dart';
import 'package:vision_assist_app/shared/models/context_fusion_result.dart';
import 'package:vision_assist_app/shared/models/depth_analysis.dart';

void main() {
  group('DepthAnalysis', () {
    test('deserializes nested range and summary and round-trips', () {
      final json = <String, dynamic>{
        'status': 'success',
        'width': 810,
        'height': 1080,
        'relative_depth_range': <String, dynamic>{'minimum': 0, 'maximum': 1},
        'summary': <String, dynamic>{
          'near_region_ratio': 0.1835,
          'middle_region_ratio': 0.3563,
          'far_region_ratio': 0.4602,
        },
      };

      final model = DepthAnalysis.fromJson(json);

      expect(model.status, ModuleRunStatus.success);
      expect(model.width, 810);
      expect(model.height, 1080);
      expect(model.relativeDepthRange.minimum, 0.0);
      expect(model.relativeDepthRange.maximum, 1.0);
      expect(model.summary.nearRegionRatio, 0.1835);
      expect(DepthAnalysis.fromJson(model.toJson()), equals(model));
    });
  });

  group('ContextFusionResult', () {
    test(
      'deserializes full nested objects, OCR, relationships, and scene_facts',
      () {
        final json = <String, dynamic>{
          'status': 'success',
          'objects': <dynamic>[
            <String, dynamic>{
              'object_id': 'object_1',
              'label': 'bus',
              'confidence': 0.9402,
              'bounding_box': <String, dynamic>{
                'x1': 4,
                'y1': 229,
                'x2': 796,
                'y2': 728,
              },
              'image_position': <String, dynamic>{
                'horizontal': 'center',
                'vertical': 'middle',
              },
              'relative_depth': <String, dynamic>{
                'score': 0.3614,
                'category': 'middle',
              },
              'associated_text': <dynamic>[
                <String, dynamic>{
                  'text': 'EMT',
                  'confidence': 0.9999,
                  'bounding_box': <String, dynamic>{
                    'x1': 453,
                    'y1': 327,
                    'x2': 476,
                    'y2': 338,
                  },
                  'association_method': 'containment',
                  'association_confidence': 1,
                },
              ],
            },
            <String, dynamic>{
              'object_id': 'object_2',
              'label': 'person',
              'confidence': 0.72,
              'bounding_box': <String, dynamic>{
                'x1': 0,
                'y1': 556,
                'x2': 69,
                'y2': 872,
              },
              'image_position': null,
              'relative_depth': null,
            },
          ],
          'recognized_text': <dynamic>[
            <String, dynamic>{
              'text': 'EXIT',
              'confidence': 0.95,
              'bounding_box': <String, dynamic>{
                'x1': 10,
                'y1': 10,
                'x2': 50,
                'y2': 30,
              },
              'associated_object_id': null,
              'association_method': null,
              'association_confidence': null,
            },
          ],
          'relationships': <dynamic>[
            <String, dynamic>{
              'subject_id': 'object_2',
              'relation': 'closer_than',
              'object_id': 'object_1',
              'evidence': <String, dynamic>{'relative_depth_delta': 0.31},
            },
          ],
          'scene_facts': <String>['1 bus detection is present.'],
        };

        final model = ContextFusionResult.fromJson(json);

        expect(model.status, ModuleRunStatus.success);
        expect(model.objects, hasLength(2));
        expect(
          model.objects.first.imagePosition,
          const ImagePosition(
            horizontal: HorizontalPosition.center,
            vertical: VerticalPosition.middle,
          ),
        );
        expect(
          model.objects.first.associatedText.first.associationMethod,
          TextAssociationMethod.containment,
        );
        expect(model.objects[1].imagePosition, isNull);
        expect(model.objects[1].relativeDepth, isNull);
        expect(model.objects[1].associatedText, isEmpty);
        expect(model.recognizedText.first.associatedObjectId, isNull);
        expect(
          model.relationships.first.relation,
          SpatialRelationType.closerThan,
        );
        expect(
          model.relationships.first.evidence['relative_depth_delta'],
          0.31,
        );
        expect(ContextFusionResult.fromJson(model.toJson()), equals(model));
      },
    );

    test('handles empty/omitted lists and unrecognized enum values safely', () {
      final json = <String, dynamic>{
        'status': 'success',
        'objects': <dynamic>[
          <String, dynamic>{
            'object_id': 'object_1',
            'label': 'sign',
            'confidence': 0.8,
            'bounding_box': const BoundingBox(
              x1: 1,
              y1: 2,
              x2: 10,
              y2: 20,
            ).toJson(),
            'image_position': <String, dynamic>{
              'horizontal': 'far_left',
              'vertical': 'upper',
            },
          },
        ],
        'relationships': <dynamic>[
          <String, dynamic>{
            'subject_id': 'object_1',
            'relation': 'behind',
            'object_id': 'object_2',
          },
        ],
      };

      final model = ContextFusionResult.fromJson(json);

      expect(
        model.objects.first.imagePosition?.horizontal,
        HorizontalPosition.unknown,
      );
      expect(
        model.objects.first.imagePosition?.vertical,
        VerticalPosition.unknown,
      );
      expect(model.relationships.first.relation, SpatialRelationType.unknown);
      expect(model.relationships.first.evidence, isEmpty);
      expect(model.recognizedText, isEmpty);
      expect(model.sceneFacts, isEmpty);
    });
  });
}
