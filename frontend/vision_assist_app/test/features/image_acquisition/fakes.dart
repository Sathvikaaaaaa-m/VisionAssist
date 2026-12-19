import 'dart:async';

import 'package:dio/dio.dart' show CancelToken;
import 'package:flutter/widgets.dart';

import 'package:vision_assist_app/core/errors/api_exceptions.dart';
import 'package:vision_assist_app/features/analysis/data/analysis_repository.dart';
import 'package:vision_assist_app/features/image_acquisition/data/camera_gateway.dart';
import 'package:vision_assist_app/features/image_acquisition/data/gallery_gateway.dart';
import 'package:vision_assist_app/features/image_acquisition/data/image_file_service.dart';
import 'package:vision_assist_app/shared/models/analysis_result.dart';
import 'package:vision_assist_app/shared/models/analyze_response.dart';
import 'package:vision_assist_app/shared/models/health_response.dart';
import 'package:vision_assist_app/shared/models/image_input.dart';
import 'package:vision_assist_app/shared/models/image_metadata.dart';
import 'package:vision_assist_app/shared/models/module_status.dart';
import 'package:vision_assist_app/shared/models/timings_metadata.dart';

class FakeCameraSession implements CameraSession {
  int disposeCount = 0;
  Object? captureError;

  @override
  Widget buildPreview() => const SizedBox(key: Key('camera-preview'));

  @override
  Future<String> capture() async {
    final error = captureError;
    if (error != null) throw error;
    return '/fake/photo.jpg';
  }

  @override
  Future<void> dispose() async => disposeCount++;
}

class FakeCameraGateway implements CameraGateway {
  CameraAccess access = CameraAccess.granted;
  Object? openError;

  /// When set, [open] waits for it before returning.
  Completer<void>? openGate;
  int settingsOpened = 0;
  CameraQuality? lastOpenedQuality;
  final List<FakeCameraSession> sessions = [];

  @override
  Future<bool> hasAccess() async => access == CameraAccess.granted;

  @override
  Future<CameraAccess> requestAccess() async => access;

  @override
  Future<void> openSettings() async => settingsOpened++;

  @override
  Future<CameraSession> open({
    CameraQuality quality = CameraQuality.high,
  }) async {
    lastOpenedQuality = quality;
    await openGate?.future;
    final error = openError;
    if (error != null) throw error;
    final session = FakeCameraSession();
    sessions.add(session);
    return session;
  }
}

class FakeGalleryGateway implements GalleryGateway {
  String? path = '/fake/gallery.png';
  Object? error;

  @override
  Future<String?> pickImage() async {
    final pickError = error;
    if (pickError != null) throw pickError;
    return path;
  }
}

/// Avoids real file access, which never completes inside widget tests.
class FakeImageFileService implements ImageFileService {
  Object? error;
  final List<String> deletedPaths = [];

  @override
  Future<ImageInput> prepare(
    String path, {
    required ImageSourceType source,
  }) async {
    final prepareError = error;
    if (prepareError != null) throw prepareError;
    return ImageInput(
      filePath: path,
      fileName: 'scene.jpg',
      mimeType: 'image/jpeg',
      source: source,
    );
  }

  @override
  Future<void> deleteCapture(ImageInput image) async {
    if (image.source == ImageSourceType.camera) {
      deletedPaths.add(image.filePath);
    }
  }
}

class FakeAnalysisRepository implements AnalysisRepository {
  final List<ImageInput> submitted = [];
  final List<CancelToken?> cancelTokens = [];
  Object? error;
  AnalyzeResponse response = analyzeResponse();

  /// When set, [analyzeImage] waits for it before returning.
  Completer<void>? gate;

  /// When `true`, cancelling [cancelToken] fails an awaiting [gate] with
  /// [RequestCancelledException], simulating Dio cancellation.
  bool throwOnCancel = false;

  @override
  Future<AnalyzeResponse> analyzeImage(
    ImageInput input, {
    CancelToken? cancelToken,
  }) async {
    submitted.add(input);
    cancelTokens.add(cancelToken);
    final pending = gate;
    if (pending != null) {
      if (throwOnCancel && cancelToken != null) {
        unawaited(
          cancelToken.whenCancel.then((_) {
            if (!pending.isCompleted) {
              pending.completeError(const RequestCancelledException());
            }
          }),
        );
      }
      await pending.future;
    }
    final analyzeError = error;
    if (analyzeError != null) throw analyzeError;
    return response;
  }

  @override
  Future<HealthResponse> checkHealth() => throw UnimplementedError();
}

AnalyzeResponse analyzeResponse({
  AnalyzeOverallStatus status = AnalyzeOverallStatus.success,
}) {
  const module = ModuleExecutionStatus(status: ModuleRunStatus.success);
  return AnalyzeResponse(
    requestId: 'req-1',
    status: status,
    message: 'Completed.',
    image: const ImageMetadata(format: 'JPEG', width: 640, height: 480),
    analysis: const AnalysisResult(
      sceneDescription: 'A quiet street is visible.',
    ),
    moduleStatus: const ModuleStatusSummary(
      objectDetection: module,
      ocr: module,
      depthEstimation: module,
      contextFusion: module,
      vlm: module,
    ),
    timingsMs: const TimingsMetadata(totalAnalysisMs: 100),
  );
}
