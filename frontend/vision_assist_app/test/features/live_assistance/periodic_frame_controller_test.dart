import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:vision_assist_app/core/errors/api_exceptions.dart';
import 'package:vision_assist_app/features/image_acquisition/data/camera_gateway.dart';
import 'package:vision_assist_app/features/image_acquisition/providers/image_acquisition_providers.dart';
import 'package:vision_assist_app/features/live_assistance/providers/live_camera_controller.dart';
import 'package:vision_assist_app/features/live_assistance/providers/live_capture_config.dart';
import 'package:vision_assist_app/features/live_assistance/providers/periodic_frame_controller.dart';
import 'package:vision_assist_app/features/live_assistance/providers/periodic_frame_state.dart';

import '../image_acquisition/fakes.dart';

class _SequentialCameraSession implements CameraSession {
  int _counter = 0;
  int disposeCount = 0;
  Completer<String>? captureGate;
  Object? captureError;

  @override
  Widget buildPreview() => const SizedBox(key: Key('live-preview'));

  @override
  Future<String> capture() async {
    final gate = captureGate;
    if (gate != null) {
      return gate.future;
    }
    final error = captureError;
    if (error != null) throw error;
    _counter++;
    return '/fake/frame_$_counter.jpg';
  }

  @override
  Future<void> dispose() async => disposeCount++;
}

class _SequentialCameraGateway extends FakeCameraGateway {
  final List<_SequentialCameraSession> liveSessions = [];

  @override
  Future<CameraSession> open({
    CameraQuality quality = CameraQuality.high,
  }) async {
    lastOpenedQuality = quality;
    await openGate?.future;
    final error = openError;
    if (error != null) throw error;
    final session = _SequentialCameraSession();
    liveSessions.add(session);
    return session;
  }
}

class _FakeTimer implements Timer {
  _FakeTimer(this.interval, this._callback);

  final Duration interval;
  final void Function(Timer timer) _callback;
  int _tick = 0;
  bool _active = true;
  int cancelCount = 0;

  @override
  bool get isActive => _active;

  @override
  int get tick => _tick;

  void fire() {
    if (!_active) return;
    _tick++;
    _callback(this);
  }

  @override
  void cancel() {
    _active = false;
    cancelCount++;
  }
}

void main() {
  late _SequentialCameraGateway camera;
  late FakeImageFileService files;
  late List<_FakeTimer> timers;
  late DateTime fakeNow;
  late ProviderContainer container;
  late LiveCameraController cameraController;
  late PeriodicFrameController controller;

  ProviderContainer createContainer({
    LiveCaptureConfig config = const LiveCaptureConfig(
      captureInterval: Duration(seconds: 6),
    ),
  }) {
    final c = ProviderContainer(
      overrides: [
        cameraGatewayProvider.overrideWithValue(camera),
        imageFileServiceProvider.overrideWithValue(files),
        liveCaptureConfigProvider.overrideWithValue(config),
        liveClockProvider.overrideWithValue(() => fakeNow),
        periodicTimerFactoryProvider.overrideWithValue((interval, callback) {
          final timer = _FakeTimer(interval, callback);
          timers.add(timer);
          return timer;
        }),
      ],
    );
    c.listen(liveCameraProvider, (_, _) {});
    c.listen(periodicFrameProvider, (_, _) {});
    return c;
  }

  setUp(() {
    camera = _SequentialCameraGateway();
    files = FakeImageFileService();
    timers = [];
    fakeNow = DateTime(2026, 12, 18, 2, 0);
    container = createContainer();
    addTearDown(container.dispose);
    cameraController = container.read(liveCameraProvider.notifier);
    controller = container.read(periodicFrameProvider.notifier);
  });

  PeriodicFrameState state() => container.read(periodicFrameProvider);

  test('rejects non-positive capture intervals', () async {
    final invalid = createContainer(
      config: const LiveCaptureConfig(captureInterval: Duration.zero),
    );
    addTearDown(invalid.dispose);
    await invalid.read(liveCameraProvider.notifier).start();

    expect(
      () => invalid.read(periodicFrameProvider.notifier).start(),
      throwsArgumentError,
    );
  });

  test('does not start scheduling until camera is ready', () async {
    await controller.start();

    expect(state().status, FrameSchedulerStatus.idle);
    expect(timers, isEmpty);
  });

  test(
    'captures frames at configured intervals and skips overlapping ticks',
    () async {
      await cameraController.start();
      final session = camera.liveSessions.single;

      await controller.start();
      expect(timers, hasLength(1));
      expect(timers.single.interval, const Duration(seconds: 6));
      expect(state().isRunning, isTrue);
      expect(state().capturedCount, 1);
      expect(state().latestFrame!.image.filePath, '/fake/frame_1.jpg');

      // Simulate slow capture in progress when next tick fires.
      session.captureGate = Completer<String>();
      fakeNow = fakeNow.add(const Duration(seconds: 6));
      timers.single.fire();
      await Future<void>.delayed(Duration.zero);
      expect(state().isCapturing, isTrue);

      // Extra ticks while in flight must be ignored (no concurrent captures).
      timers.single.fire();
      await Future<void>.delayed(Duration.zero);
      expect(state().capturedCount, 1);

      session.captureGate!.complete('/fake/frame_2.jpg');
      await Future<void>.delayed(Duration.zero);

      expect(state().isCapturing, isFalse);
      expect(state().capturedCount, 2);
      expect(state().discardedCount, 1);
      expect(state().latestFrame!.image.filePath, '/fake/frame_2.jpg');
      // Unconsumed frame_1 was automatically cleaned up when frame_2 arrived.
      expect(files.deletedPaths, ['/fake/frame_1.jpg']);
    },
  );

  test('transfers frame ownership via takeLatestFrame and cleans up on releaseFrame', () async {
    await cameraController.start();
    await controller.start();

    final frame = controller.takeLatestFrame();
    expect(frame, isNotNull);
    expect(frame!.image.filePath, '/fake/frame_1.jpg');
    expect(state().latestFrame, isNull);
    expect(files.deletedPaths, isEmpty);

    // Next captured frame does not delete the already-taken frame.
    timers.single.fire();
    await Future<void>.delayed(Duration.zero);
    expect(files.deletedPaths, isEmpty);
    expect(state().latestFrame!.image.filePath, '/fake/frame_2.jpg');

    await controller.releaseFrame(frame);
    expect(files.deletedPaths, ['/fake/frame_1.jpg']);
  });

  test('pauses, drops late in-flight capture, and resumes without duplicate timers', () async {
    await cameraController.start();
    final session = camera.liveSessions.single;
    await controller.start();
    expect(timers, hasLength(1));

    session.captureGate = Completer<String>();
    timers.single.fire();
    await Future<void>.delayed(Duration.zero);
    expect(state().isCapturing, isTrue);

    await controller.pause();
    expect(state().isPaused, isTrue);
    expect(state().isCapturing, isFalse);
    expect(timers.single.isActive, isFalse);

    // Late capture resolving after pause is immediately deleted, not retained.
    session.captureGate!.complete('/fake/late_frame.jpg');
    await Future<void>.delayed(Duration.zero);
    expect(files.deletedPaths, contains('/fake/late_frame.jpg'));
    expect(state().latestFrame!.image.filePath, '/fake/frame_1.jpg');

    // Resume creates a single fresh timer without duplicating active timers.
    session.captureGate = null;
    await controller.resume();
    expect(state().isRunning, isTrue);
    expect(timers, hasLength(2));
    expect(timers.first.isActive, isFalse);
    expect(timers.last.isActive, isTrue);

    timers.last.fire();
    await Future<void>.delayed(Duration.zero);
    expect(state().capturedCount, 2);
  });

  test(
    'stop and dispose clean up timers and retained unconsumed frames',
    () async {
      await cameraController.start();
      await controller.start();
      expect(state().latestFrame, isNotNull);

      await controller.stop();
      expect(state().status, FrameSchedulerStatus.stopped);
      expect(state().latestFrame, isNull);
      expect(timers.single.isActive, isFalse);
      expect(files.deletedPaths, ['/fake/frame_1.jpg']);

      // Start again then dispose container to verify onDispose cleanup too.
      await controller.start();
      expect(state().latestFrame!.image.filePath, '/fake/frame_2.jpg');

      container.dispose();
      expect(timers.last.isActive, isFalse);
      expect(files.deletedPaths, ['/fake/frame_1.jpg', '/fake/frame_2.jpg']);
    },
  );

  test(
    'pauses automatically when camera suspends and survives transient errors',
    () async {
      await cameraController.start();
      final session = camera.liveSessions.single;
      await controller.start();

      session.captureError = const CameraGatewayException('Busy sensor');
      timers.single.fire();
      await Future<void>.delayed(Duration.zero);
      expect(state().isRunning, isTrue);
      expect(state().lastErrorMessage, 'Busy sensor');

      session.captureError = null;
      files.error = const RequestValidationException(
        errorCode: 'empty_file',
        message: 'This image file is empty.',
      );
      timers.single.fire();
      await Future<void>.delayed(Duration.zero);
      expect(state().lastErrorMessage, 'This image file is empty.');

      files.error = null;
      timers.single.fire();
      await Future<void>.delayed(Duration.zero);
      expect(state().lastErrorMessage, isNull);
      expect(state().capturedCount, 2);

      // Backgrounding the camera suspends liveCameraProvider and pauses scheduling.
      await cameraController.suspend();
      await Future<void>.delayed(Duration.zero);
      expect(state().isPaused, isTrue);
      expect(timers.single.isActive, isFalse);
    },
  );

  test(
    'deletes raw captured file when prepare fails with validation error',
    () async {
      await cameraController.start();
      await controller.start();
      expect(files.deletedPaths, isEmpty);

      files.error = const RequestValidationException(
        errorCode: 'payload_too_large',
        message: 'Image exceeds upload limit.',
      );
      timers.single.fire();
      await Future<void>.delayed(Duration.zero);

      expect(state().lastErrorMessage, 'Image exceeds upload limit.');
      expect(files.deletedPaths, contains('/fake/frame_2.jpg'));
    },
  );

  test(
    'records elapsed capture duration milliseconds from injected clock',
    () async {
      await cameraController.start();
      final session = camera.liveSessions.single;
      final gate = Completer<String>();
      session.captureGate = gate;

      final startFuture = controller.start();
      await Future<void>.delayed(Duration.zero);
      expect(state().isCapturing, isTrue);

      fakeNow = fakeNow.add(const Duration(milliseconds: 245));
      gate.complete('/fake/timed_frame.jpg');
      await startFuture;

      expect(state().lastCaptureDurationMs, 245);
    },
  );
}
