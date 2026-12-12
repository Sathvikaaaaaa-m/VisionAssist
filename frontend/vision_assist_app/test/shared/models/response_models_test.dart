import 'package:flutter_test/flutter_test.dart';

import 'package:vision_assist_app/shared/models/analysis_result.dart';
import 'package:vision_assist_app/shared/models/analyze_response.dart';
import 'package:vision_assist_app/shared/models/error_response.dart';
import 'package:vision_assist_app/shared/models/module_status.dart';

Map<String, dynamic> _sampleAnalyzeJson({
  required String overallStatus,
  Map<String, dynamic>? depth,
  Map<String, dynamic>? context,
  String? sceneDescription,
  String vlmStatus = 'success',
  String? vlmError,
}) {
  return <String, dynamic>{
    'request_id': 'ce807be118c247c290a1e680f3b031d8',
    'status': overallStatus,
    'message': 'Image analyzed.',
    'image': <String, dynamic>{'format': 'JPEG', 'width': 810, 'height': 1080},
    'analysis': <String, dynamic>{
      'objects': <dynamic>[],
      'recognized_text': <dynamic>[],
      'depth': depth,
      'context': context,
      'scene_description': sceneDescription,
    },
    'module_status': <String, dynamic>{
      'object_detection': <String, dynamic>{'status': 'success', 'error': null},
      'ocr': <String, dynamic>{'status': 'success', 'error': null},
      'depth_estimation': <String, dynamic>{'status': 'success', 'error': null},
      'context_fusion': <String, dynamic>{'status': 'success', 'error': null},
      'vlm': <String, dynamic>{'status': vlmStatus, 'error': vlmError},
    },
    'timings_ms': <String, dynamic>{
      'object_detection_ms': 153.25,
      'ocr_ms': 9769.17,
      'depth_estimation_ms': 1480.67,
      'depth_postprocess_ms': 19.59,
      'object_depth_association_ms': 0.0,
      'context_fusion_ms': 0.45,
      'vlm_ms': null,
      'total_analysis_ms': 11423.13,
    },
  };
}

void main() {
  group('AnalyzeResponse & AnalysisResult', () {
    test('parses success response with populated scene_description and round-trips', () {
      final json = _sampleAnalyzeJson(
        overallStatus: 'success',
        sceneDescription: 'An electric transit bus is parked on the street.',
      );

      final response = AnalyzeResponse.fromJson(json);

      expect(response.status, AnalyzeOverallStatus.success);
      expect(
        response.analysis.sceneDescription,
        'An electric transit bus is parked on the street.',
      );
      expect(AnalyzeResponse.fromJson(response.toJson()), equals(response));
    });

    test('parses partial_success and error HTTP 200 responses safely with nullables', () {
      final partial = AnalyzeResponse.fromJson(
        _sampleAnalyzeJson(
          overallStatus: 'partial_success',
          vlmStatus: 'error',
          vlmError: 'VLM service is unavailable.',
        ),
      );
      expect(partial.status, AnalyzeOverallStatus.partialSuccess);
      expect(partial.analysis.depth, isNull);
      expect(partial.analysis.context, isNull);
      expect(partial.analysis.sceneDescription, isNull);
      expect(partial.moduleStatus.vlm.status, ModuleRunStatus.error);

      final totalError = AnalyzeResponse.fromJson(
        _sampleAnalyzeJson(overallStatus: 'error'),
      );
      expect(totalError.status, AnalyzeOverallStatus.error);
    });

    test('handles missing optional analysis lists defensively', () {
      final result = AnalysisResult.fromJson(<String, dynamic>{});
      expect(result.objects, isEmpty);
      expect(result.recognizedText, isEmpty);
      expect(result.depth, isNull);
      expect(result.context, isNull);
      expect(result.sceneDescription, isNull);
    });
  });

  group('ErrorResponse', () {
    test('parses with and without request_id and round-trips', () {
      final withId = ErrorResponse.fromJson(<String, dynamic>{
        'request_id': 'req-123',
        'status': 'error',
        'error_code': 'service_busy',
        'message': 'Analysis service is currently busy. Please retry shortly.',
      });
      expect(withId.requestId, 'req-123');
      expect(withId.errorCode, 'service_busy');
      expect(ErrorResponse.fromJson(withId.toJson()), equals(withId));

      final withoutId = ErrorResponse.fromJson(<String, dynamic>{
        'request_id': null,
        'status': 'error',
        'error_code': 'invalid_image',
        'message': 'Uploaded file is corrupted or not a valid image.',
      });
      expect(withoutId.requestId, isNull);
      expect(withoutId.errorCode, 'invalid_image');
    });
  });
}
