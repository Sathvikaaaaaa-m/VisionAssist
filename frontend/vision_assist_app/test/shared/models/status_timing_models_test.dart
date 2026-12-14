import 'package:flutter_test/flutter_test.dart';

import 'package:vision_assist_app/shared/models/module_status.dart';
import 'package:vision_assist_app/shared/models/timings_metadata.dart';

void main() {
  group('ModuleStatusSummary & ModuleExecutionStatus', () {
    test(
      'supports success, disabled, error, and unknown states across 5 modules',
      () {
        final json = <String, dynamic>{
          'object_detection': <String, dynamic>{
            'status': 'success',
            'error': null,
          },
          'ocr': <String, dynamic>{
            'status': 'error',
            'error': 'OCR module failed during processing.',
          },
          'depth_estimation': <String, dynamic>{
            'status': 'success',
            'error': null,
          },
          'context_fusion': <String, dynamic>{
            'status': 'success',
            'error': null,
          },
          'vlm': <String, dynamic>{'status': 'disabled', 'error': null},
        };

        final summary = ModuleStatusSummary.fromJson(json);

        expect(summary.objectDetection.status, ModuleRunStatus.success);
        expect(summary.objectDetection.error, isNull);
        expect(summary.ocr.status, ModuleRunStatus.error);
        expect(summary.ocr.error, 'OCR module failed during processing.');
        expect(summary.depthEstimation.status, ModuleRunStatus.success);
        expect(summary.contextFusion.status, ModuleRunStatus.success);
        expect(summary.vlm.status, ModuleRunStatus.disabled);
        expect(summary.toJson(), equals(json));
        expect(ModuleStatusSummary.fromJson(summary.toJson()), equals(summary));

        final unknown = ModuleExecutionStatus.fromJson(<String, dynamic>{
          'status': 'queued',
          'error': null,
        });
        expect(unknown.status, ModuleRunStatus.unknown);
        expect(unknown.status.isUnknown, isTrue);
      },
    );
  });

  group('TimingsMetadata', () {
    test('handles populated timings, nullable fields, and int coercion', () {
      final fullJson = <String, dynamic>{
        'object_detection_ms': 153.25,
        'ocr_ms': 9769.17,
        'depth_estimation_ms': 1480.67,
        'depth_postprocess_ms': 19.59,
        'object_depth_association_ms': 2.62,
        'context_fusion_ms': 0.45,
        'vlm_ms': 6735.76,
        'total_analysis_ms': 18162,
      };

      final full = TimingsMetadata.fromJson(fullJson);
      expect(full.totalAnalysisMs, 18162.0);
      expect(full.vlmMs, 6735.76);
      expect(TimingsMetadata.fromJson(full.toJson()), equals(full));

      final partial = TimingsMetadata.fromJson(<String, dynamic>{
        'object_detection_ms': null,
        'ocr_ms': null,
        'depth_estimation_ms': null,
        'depth_postprocess_ms': null,
        'object_depth_association_ms': null,
        'context_fusion_ms': null,
        'vlm_ms': null,
        'total_analysis_ms': 12.5,
      });

      expect(partial.objectDetectionMs, isNull);
      expect(partial.vlmMs, isNull);
      expect(partial.totalAnalysisMs, 12.5);
    });
  });
}
