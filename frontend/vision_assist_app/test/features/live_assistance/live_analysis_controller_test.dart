import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:vision_assist_app/core/errors/api_exceptions.dart';
import 'package:vision_assist_app/features/analysis/data/analysis_repository.dart';
import 'package:vision_assist_app/features/analysis/providers/analysis_providers.dart';
import 'package:vision_assist_app/features/image_acquisition/data/camera_gateway.dart';
import 'package:vision_assist_app/features/image_acquisition/providers/image_acquisition_providers.dart';
import 'package:vision_assist_app/features/live_assistance/providers/live_analysis_controller.dart';
import 'package:vision_assist_app/features/live_assistance/providers/live_analysis_state.dart';
import 'package:vision_assist_app/features/live_assistance/providers/live_camera_controller.dart';
import 'package:vision_assist_app/features/live_assistance/providers/live_capture_config.dart';
import 'package:vision_assist_app/features/live_assistance/providers/periodic_frame_controller.dart';
import 'package:vision_assist_app/shared/models/analysis_result.dart';
import 'package:vision_assist_app/shared/models/analyze_response.dart';
import 'package:vision_assist_app/shared/models/health_response.dart';
import 'package:vision_assist_app/shared/models/image_input.dart';
import 'package:vision_assist_app/shared/models/image_metadata.dart';
import 'package:vision_assist_app/shared/models/module_status.dart';
import 'package:vision_assist_app/shared/models/timings_metadata.dart';

import '../image_acquisition/fakes.dart';

class _SequentialCameraSession implements CameraSession {
  int _count = 0;

  @override
  Widget buildPreview() => const SizedBox(key: Key('live-preview'));

  @override
  Future<String> capture() async {
    _count++;
    return '/fake/live_$_count.jpg';
  }

  @override
  Future<void> dispose() async {}
}

class _SequentialCameraGateway extends FakeCameraGateway {
  @override
  Future<CameraSession> open({
    CameraQuality quality = CameraQuality.high,
  }) async {
    lastOpenedQuality = quality;
    return _SequentialCameraSession();
  }
}

class _FakePeriodicTimer implements Timer {
  _FakePeriodicTimer(this.callback);

  final void Function(Timer timer) callback;
  bool _active = true;
  int _tick = 0;

  @override
  bool get isActive => _active;

  @override
  int get tick => _tick;

  void fire() {
    if (!_active) return;
    _tick++;
    callback(this);
  }

  @override
  void cancel() {
    _active = false;
  }
}

class _FakeDelayTimer implements Timer {
  _FakeDelayTimer(this.delay, this.callback);

  final Duration delay;
  final void Function() callback;
  bool _active = true;

  @override
  bool get isActive => _active;

  @override
  int get tick => 0;

  void fire() {
    if (!_active) return;
    _active = false;
    callback();
  }

  @override
  void cancel() {
    _active = false;
  }
}

class _LiveFakeRepository implements AnalysisRepository {
  final List<String> submittedPaths = [];
  final List<CancelToken?> cancelTokens = [];
  Completer<AnalyzeResponse>? pendingCompleter;
  Object? nextError;
  AnalyzeOverallStatus nextStatus = AnalyzeOverallStatus.success;
  int _activeCount = 0;
  int maxConcurrent = 0;

  @override
  Future<HealthResponse> checkHealth() async => const HealthResponse(
    status: 'healthy',
    service: 'VisionAssist Backend',
    version: '0.1.0',
  );

  @override
  Future<AnalyzeResponse> analyzeImage(
    ImageInput input, {
    CancelToken? cancelToken,
  }) async {
    submittedPaths.add(input.filePath);
    cancelTokens.add(cancelToken);
    _activeCount++;
    if (_activeCount > maxConcurrent) {
      maxConcurrent = _activeCount;
    }

    try {
      final error = nextError;
      if (error != null) {
        throw error;
      }
      final completer = pendingCompleter;
      if (completer != null) {
        cancelToken?.whenCancel.then((_) {
          if (!completer.isCompleted) {
            completer.completeError(const RequestCancelledException());
          }
        });
        return await completer.future;
      }
      return _responseFor(input.filePath, status: nextStatus);
    } finally {
      _activeCount--;
    }
  }
}

AnalyzeResponse _responseFor(
  String description, {
  AnalyzeOverallStatus status = AnalyzeOverallStatus.success,
}) {
  return AnalyzeResponse(
    requestId: 'req-$description',
    status: status,
    message: 'Analysis completed.',
    image: const ImageMetadata(format: 'JPEG', width: 640, height: 480),
    analysis: AnalysisResult(sceneDescription: description),
    moduleStatus: const ModuleStatusSummary(
      objectDetection: ModuleExecutionStatus(status: ModuleRunStatus.success),
      ocr: ModuleExecutionStatus(status: ModuleRunStatus.success),
      depthEstimation: ModuleExecutionStatus(status: ModuleRunStatus.success),
      contextFusion: ModuleExecutionStatus(status: ModuleRunStatus.success),
      vlm: ModuleExecutionStatus(status: ModuleRunStatus.success),
    ),
    timingsMs: const TimingsMetadata(
      objectDetectionMs: 10,
      ocrMs: 10,
      depthEstimationMs: 10,
      objectDepthAssociationMs: 1,
      contextFusionMs: 1,
      vlmMs: 20,
      totalAnalysisMs: 52,
    ),
  );
}

void main() {
  late _SequentialCameraGateway camera;
  late FakeImageFileService files;
  late _LiveFakeRepository repository;
  late List<_FakePeriodicTimer> captureTimers;
  late List<_FakeDelayTimer> backoffTimers;
  late ProviderContainer container;
  late LiveCameraController cameraController;
  late LiveAnalysisController controller;

  setUp(() {
    camera = _SequentialCameraGateway();
    files = FakeImageFileService();
    repository = _LiveFakeRepository();
    captureTimers = [];
    backoffTimers = [];

    container = ProviderContainer(
      overrides: [
        cameraGatewayProvider.overrideWithValue(camera),
        imageFileServiceProvider.overrideWithValue(files),
        analysisRepositoryProvider.overrideWithValue(repository),
        liveCaptureConfigProvider.overrideWithValue(
          const LiveCaptureConfig(captureInterval: Duration(seconds: 5)),
        ),
        periodicTimerFactoryProvider.overrideWithValue((_, callback) {
          final timer = _FakePeriodicTimer(callback);
          captureTimers.add(timer);
          return timer;
        }),
        liveBackoffTimerFactoryProvider.overrideWithValue((delay, callback) {
          final timer = _FakeDelayTimer(delay, callback);
          backoffTimers.add(timer);
          return timer;
        }),
      ],
    );
    addTearDown(container.dispose);

    container.listen(liveCameraProvider, (_, _) {});
    container.listen(periodicFrameProvider, (_, _) {});
    container.listen(liveAnalysisProvider, (_, _) {});

    cameraController = container.read(liveCameraProvider.notifier);
    controller = container.read(liveAnalysisProvider.notifier);
  });

  LiveAnalysisState state() => container.read(liveAnalysisProvider);

  Future<void> flush() async {
    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(Duration.zero);
  }

  test('does not start when camera is not ready', () async {
    await controller.start();

    expect(state().status, LiveAnalysisStatus.idle);
    expect(repository.submittedPaths, isEmpty);
  });

  test(
    'enforces single-flight throttling and drops stale intermediate frames',
    () async {
      await cameraController.start();

      // First frame blocks in flight while multiple periodic ticks arrive.
      final frame1Completer = Completer<AnalyzeResponse>();
      repository.pendingCompleter = frame1Completer;

      final startFuture = controller.start();
      await flush();

      expect(state().status, LiveAnalysisStatus.analyzing);
      expect(state().activeFrameSequence, 1);
      expect(repository.submittedPaths, ['/fake/live_1.jpg']);
      expect(repository.maxConcurrent, 1);

      // Tick 2 and Tick 3 happen while frame 1 is still analyzing:
      // frame_2 is superseded by frame_3 and frame_2 is deleted before upload.
      captureTimers.single.fire();
      await flush();
      captureTimers.single.fire();
      await flush();

      expect(repository.submittedPaths, ['/fake/live_1.jpg']);
      expect(repository.maxConcurrent, 1);
      expect(files.deletedPaths, contains('/fake/live_2.jpg'));

      // Now complete frame 1; frame 3 (latest) is immediately picked up next.
      final frame3Completer = Completer<AnalyzeResponse>();
      repository.pendingCompleter = frame3Completer;
      frame1Completer.complete(_responseFor('scene-1'));
      await startFuture;
      await flush();

      expect(state().latestResponse?.analysis.sceneDescription, 'scene-1');
      expect(state().latestFrameSequence, 1);
      expect(
        files.deletedPaths,
        containsAll(['/fake/live_1.jpg', '/fake/live_2.jpg']),
      );
      expect(repository.submittedPaths, [
        '/fake/live_1.jpg',
        '/fake/live_3.jpg',
      ]);
      expect(repository.maxConcurrent, 1);

      frame3Completer.complete(_responseFor('scene-3'));
      await flush();

      expect(state().status, LiveAnalysisStatus.ready);
      expect(state().latestResponse?.analysis.sceneDescription, 'scene-3');
      expect(state().latestFrameSequence, 3);
      expect(state().completedCount, 2);
      expect(files.deletedPaths, contains('/fake/live_3.jpg'));
    },
  );

  test(
    'backs off on 503 service_busy using Retry-After and resumes afterward',
    () async {
      await cameraController.start();
      repository.nextError = const HttpApiException(
        statusCode: 503,
        errorCode: 'service_busy',
        message: 'Analysis service is currently busy.',
        retryAfter: Duration(seconds: 7),
      );

      await controller.start();
      await flush();

      expect(state().status, LiveAnalysisStatus.backingOff);
      expect(state().retryAfter, const Duration(seconds: 7));
      expect(state().lastErrorMessage, 'Analysis service is currently busy.');
      expect(backoffTimers.single.delay, const Duration(seconds: 7));

      // New captured frames arriving during backoff wait until backoff expires.
      repository.nextError = null;
      captureTimers.single.fire();
      await flush();
      expect(repository.submittedPaths, ['/fake/live_1.jpg']);

      backoffTimers.single.fire();
      await flush();

      expect(state().status, LiveAnalysisStatus.ready);
      expect(
        state().latestResponse?.analysis.sceneDescription,
        '/fake/live_2.jpg',
      );
      expect(state().lastErrorMessage, isNull);
    },
  );

  test(
    'survives network and timeout errors and recovers on next frame',
    () async {
      await cameraController.start();
      repository.nextError = const RequestTimeoutException(
        timeoutType: RequestTimeoutType.receive,
      );

      await controller.start();
      await flush();

      expect(state().status, LiveAnalysisStatus.ready);
      expect(state().failureCount, 1);
      expect(state().lastErrorMessage, contains('timed out'));
      expect(files.deletedPaths, ['/fake/live_1.jpg']);

      repository.nextError = const NetworkConnectionException();
      captureTimers.single.fire();
      await flush();
      expect(state().failureCount, 2);

      repository.nextError = null;
      captureTimers.single.fire();
      await flush();

      expect(state().status, LiveAnalysisStatus.ready);
      expect(state().completedCount, 1);
      expect(state().lastErrorMessage, isNull);
      expect(
        state().latestResponse?.analysis.sceneDescription,
        '/fake/live_3.jpg',
      );
    },
  );

  test(
    'stop and pause cancel in-flight requests and prevent stale updates',
    () async {
      await cameraController.start();
      final completer = Completer<AnalyzeResponse>();
      repository.pendingCompleter = completer;

      final startFuture = controller.start();
      await flush();
      final firstToken = repository.cancelTokens.single!;
      expect(firstToken.isCancelled, isFalse);

      await controller.pause();
      await startFuture;
      await flush();

      expect(firstToken.isCancelled, isTrue);
      expect(state().status, LiveAnalysisStatus.paused);
      expect(state().latestResponse, isNull);
      expect(state().cancelledCount, 1);
      expect(files.deletedPaths, ['/fake/live_1.jpg']);

      // Resuming after pause starts cleanly with a new token and leaves old generation dead.
      repository.pendingCompleter = null;
      await controller.resume();
      captureTimers.last.fire();
      await flush();

      expect(state().status, LiveAnalysisStatus.ready);
      expect(
        state().latestResponse?.analysis.sceneDescription,
        '/fake/live_2.jpg',
      );

      // Stopping cancels and cleans up remaining state cleanly.
      final thirdCompleter = Completer<AnalyzeResponse>();
      repository.pendingCompleter = thirdCompleter;
      captureTimers.last.fire();
      await flush();

      await controller.stop();
      await flush();

      expect(repository.cancelTokens.last!.isCancelled, isTrue);
      expect(state().status, LiveAnalysisStatus.stopped);
      expect(state().latestResponse, isNull);
      expect(state().latestFrameSequence, isNull);
      expect(captureTimers.last.isActive, isFalse);

      // Reset keeps latestResponse null and start clears any stale state while preserving pause/resume intra-session state.
      controller.reset();
      expect(state().status, LiveAnalysisStatus.idle);
      expect(state().latestResponse, isNull);
      expect(state().latestFrameSequence, isNull);
    },
  );

  test('pauses and cancels active upload when camera suspends', () async {
    await cameraController.start();
    repository.pendingCompleter = Completer<AnalyzeResponse>();

    final startFuture = controller.start();
    await flush();
    final token = repository.cancelTokens.single!;

    await cameraController.suspend();
    await startFuture;
    await flush();

    expect(token.isCancelled, isTrue);
    expect(state().status, LiveAnalysisStatus.paused);
  });

  test(
    'cancels in-flight upload and deletes retained file on dispose',
    () async {
      await cameraController.start();
      repository.pendingCompleter = Completer<AnalyzeResponse>();

      unawaited(controller.start());
      await flush();
      final token = repository.cancelTokens.single!;

      container.dispose();
      await flush();

      expect(token.isCancelled, isTrue);
      expect(files.deletedPaths, contains('/fake/live_1.jpg'));
    },
  );

  test('treats HTTP 200 status=error responses as failures and preserves partial_success', () async {
    await cameraController.start();

    // First frame succeeds so we can verify an error response does not overwrite it.
    await controller.start();
    await flush();
    expect(state().completedCount, 1);
    expect(state().failureCount, 0);
    expect(state().latestFrameSequence, 1);
    expect(
      state().latestResponse?.analysis.sceneDescription,
      '/fake/live_1.jpg',
    );

    // Next frame returns HTTP 200 with status: error.
    repository.nextStatus = AnalyzeOverallStatus.error;
    captureTimers.single.fire();
    await flush();

    expect(state().status, LiveAnalysisStatus.ready);
    expect(state().completedCount, 1);
    expect(state().failureCount, 1);
    expect(
      state().lastErrorMessage,
      'Live scene analysis failed. Trying again shortly.',
    );
    expect(state().latestFrameSequence, 1);
    expect(
      state().latestResponse?.analysis.sceneDescription,
      '/fake/live_1.jpg',
    );

    // Subsequent partial_success response recovers cleanly and updates latestResponse.
    repository.nextStatus = AnalyzeOverallStatus.partialSuccess;
    captureTimers.single.fire();
    await flush();

    expect(state().status, LiveAnalysisStatus.ready);
    expect(state().completedCount, 2);
    expect(state().failureCount, 1);
    expect(state().lastErrorMessage, isNull);
    expect(state().latestFrameSequence, 3);
    expect(
      state().latestResponse?.analysis.sceneDescription,
      '/fake/live_3.jpg',
    );
  });
}
