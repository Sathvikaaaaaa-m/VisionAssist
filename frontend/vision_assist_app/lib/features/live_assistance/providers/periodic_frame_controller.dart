import 'dart:async';
import 'dart:developer' as developer;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/api_exceptions.dart';
import '../../../shared/models/image_input.dart';
import '../../image_acquisition/data/camera_gateway.dart';
import '../../image_acquisition/data/image_file_service.dart';
import '../../image_acquisition/providers/image_acquisition_providers.dart';
import 'live_camera_controller.dart';
import 'live_camera_state.dart';
import 'live_capture_config.dart';
import 'periodic_frame_state.dart';

/// Factory used to create periodic capture timers (overridable in tests).
typedef PeriodicTimerFactory = Timer Function(
  Duration interval,
  void Function(Timer timer) callback,
);

/// Provides the timer factory for periodic frame capture.
final periodicTimerFactoryProvider = Provider<PeriodicTimerFactory>(
  (ref) => Timer.periodic,
);

/// Provides the current timestamp for captured frame metadata.
final liveClockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

/// Controls controlled periodic frame sampling and temp-file disposal on top
/// of [liveCameraProvider].
final periodicFrameProvider =
    NotifierProvider.autoDispose<PeriodicFrameController, PeriodicFrameState>(
      PeriodicFrameController.new,
    );

/// Samples frames from [liveCameraProvider] at configurable intervals while
/// keeping at most one unconsumed frame retained on disk.
class PeriodicFrameController extends Notifier<PeriodicFrameState> {
  Timer? _timer;
  int _captureEpoch = 0;
  int _sequence = 0;
  bool _isCaptureInFlight = false;
  CapturedFrame? _retainedFrame;

  @override
  PeriodicFrameState build() {
    final files = ref.read(imageFileServiceProvider);

    // Pause frame scheduling automatically whenever the camera leaves ready
    // state (e.g., background suspend or hardware error).
    ref.listen<LiveCameraState>(liveCameraProvider, (previous, next) {
      if (next is! LiveCameraReady && state.isRunning) {
        unawaited(pause());
      }
    });

    ref.onDispose(() {
      _cancelTimer();
      _captureEpoch++;
      final frame = _retainedFrame;
      _retainedFrame = null;
      if (frame != null) {
        unawaited(files.deleteCapture(frame.image));
      }
    });

    return const PeriodicFrameState();
  }

  /// Starts periodic capture if an active [LiveCameraReady] session exists.
  ///
  /// Repeated calls cancel any existing timer first so duplicate loops cannot
  /// accumulate.
  Future<void> start() async {
    final session = _readySession;
    if (session == null) {
      return;
    }

    final config = ref.read(liveCaptureConfigProvider);
    final interval = config.validatedInterval;

    _cancelTimer();
    final epoch = ++_captureEpoch;
    _isCaptureInFlight = false;
    state = state.copyWith(
      status: FrameSchedulerStatus.running,
      isCapturing: false,
      clearError: true,
    );

    _startTimer(interval);

    if (config.captureInitialFrameImmediately && _isActiveEpoch(epoch)) {
      await captureNow();
    }
  }

  /// Pauses scheduled captures and invalidates any in-flight capture attempt.
  Future<void> pause() async {
    if (state.status != FrameSchedulerStatus.running) {
      return;
    }
    _cancelTimer();
    _captureEpoch++;
    _isCaptureInFlight = false;
    state = state.copyWith(
      status: FrameSchedulerStatus.paused,
      isCapturing: false,
    );
  }

  /// Resumes periodic capture after [pause] when the camera is still ready.
  Future<void> resume() async {
    if (state.status != FrameSchedulerStatus.paused) {
      return;
    }
    final session = _readySession;
    if (session == null) {
      return;
    }

    final config = ref.read(liveCaptureConfigProvider);
    final interval = config.validatedInterval;

    _cancelTimer();
    _captureEpoch++;
    _isCaptureInFlight = false;
    state = state.copyWith(
      status: FrameSchedulerStatus.running,
      isCapturing: false,
      clearError: true,
    );
    _startTimer(interval);
  }

  /// Stops scheduling, invalidates in-flight captures, and deletes any
  /// unconsumed retained frame.
  Future<void> stop() async {
    _cancelTimer();
    _captureEpoch++;
    _isCaptureInFlight = false;

    final removed = await _disposeRetainedFrame();
    if (!ref.mounted) return;

    state = state.copyWith(
      status: FrameSchedulerStatus.stopped,
      isCapturing: false,
      clearLatestFrame: true,
      discardedCount: state.discardedCount + (removed ? 1 : 0),
      clearError: true,
    );
  }

  /// Transfers ownership of the latest unconsumed frame to a consumer (such as
  /// live analysis orchestration) without deleting its underlying file.
  ///
  /// The caller should pass the returned frame to [releaseFrame] when finished.
  CapturedFrame? takeLatestFrame() {
    final frame = _retainedFrame;
    if (frame == null) {
      return null;
    }
    _retainedFrame = null;
    state = state.copyWith(clearLatestFrame: true);
    return frame;
  }

  /// Deletes the temporary capture file backing a consumed or discarded [frame].
  Future<void> releaseFrame(CapturedFrame frame) {
    return ref.read(imageFileServiceProvider).deleteCapture(frame.image);
  }

  /// Attempts one sampled capture immediately when running and idle.
  ///
  /// Skips overlapping calls so back-to-back timer ticks never queue multiple
  /// concurrent `capture()` operations.
  Future<void> captureNow() async {
    if (state.status != FrameSchedulerStatus.running || _isCaptureInFlight) {
      return;
    }

    final session = _readySession;
    if (session == null) {
      await pause();
      return;
    }

    final files = ref.read(imageFileServiceProvider);
    final now = ref.read(liveClockProvider);
    final epoch = _captureEpoch;
    _isCaptureInFlight = true;
    state = state.copyWith(isCapturing: true, clearError: true);

    String? capturedPath;
    ImageInput? prepared;
    final captureStartedAt = now();
    try {
      final path = await session.capture();
      final rawDurationMs = now().difference(captureStartedAt).inMilliseconds;
      final captureDurationMs = rawDurationMs < 0 ? 0 : rawDurationMs;
      capturedPath = path;
      if (!_isActiveEpoch(epoch)) {
        await _deleteRawPath(files, path);
        return;
      }

      developer.log(
        'Live frame capture completed (${captureDurationMs}ms).',
        name: 'visionassist.live_camera',
      );

      prepared = await files.prepare(path, source: ImageSourceType.camera);
      if (!_isActiveEpoch(epoch)) {
        await files.deleteCapture(prepared);
        return;
      }

      final nextFrame = CapturedFrame(
        image: prepared,
        capturedAt: now(),
        sequence: ++_sequence,
      );
      final superseded = await _replaceRetainedFrame(nextFrame, files);
      if (!_isActiveEpoch(epoch)) {
        return;
      }

      state = state.copyWith(
        latestFrame: nextFrame,
        isCapturing: false,
        capturedCount: state.capturedCount + 1,
        discardedCount: state.discardedCount + (superseded ? 1 : 0),
        lastCaptureDurationMs: captureDurationMs,
        clearError: true,
      );
    } on CameraGatewayException catch (exc) {
      await _cleanupFailedCapture(
        files,
        prepared: prepared,
        rawPath: capturedPath,
      );
      _recordCaptureError(epoch, exc.message);
    } on RequestValidationException catch (exc) {
      await _cleanupFailedCapture(
        files,
        prepared: prepared,
        rawPath: capturedPath,
      );
      _recordCaptureError(epoch, exc.message);
    } catch (_) {
      await _cleanupFailedCapture(
        files,
        prepared: prepared,
        rawPath: capturedPath,
      );
      _recordCaptureError(epoch, 'Could not capture a camera frame.');
    } finally {
      if (_isActiveEpoch(epoch)) {
        _isCaptureInFlight = false;
        if (state.isCapturing) {
          state = state.copyWith(isCapturing: false);
        }
      }
    }
  }

  CameraSession? get _readySession {
    final cameraState = ref.read(liveCameraProvider);
    return cameraState is LiveCameraReady ? cameraState.session : null;
  }

  void _startTimer(Duration interval) {
    final createTimer = ref.read(periodicTimerFactoryProvider);
    _timer = createTimer(interval, (_) {
      unawaited(captureNow());
    });
  }

  void _cancelTimer() {
    _timer?.cancel();
    _timer = null;
  }

  bool _isActiveEpoch(int epoch) =>
      ref.mounted &&
      epoch == _captureEpoch &&
      state.status == FrameSchedulerStatus.running;

  void _recordCaptureError(int epoch, String message) {
    if (!_isActiveEpoch(epoch)) return;
    state = state.copyWith(isCapturing: false, lastErrorMessage: message);
  }

  Future<bool> _replaceRetainedFrame(
    CapturedFrame next,
    ImageFileService files,
  ) async {
    final previous = _retainedFrame;
    _retainedFrame = next;
    if (previous != null) {
      await files.deleteCapture(previous.image);
      return true;
    }
    return false;
  }

  Future<bool> _disposeRetainedFrame() async {
    final previous = _retainedFrame;
    _retainedFrame = null;
    if (previous != null) {
      await ref.read(imageFileServiceProvider).deleteCapture(previous.image);
      return true;
    }
    return false;
  }

  Future<void> _cleanupFailedCapture(
    ImageFileService files, {
    required ImageInput? prepared,
    required String? rawPath,
  }) async {
    if (prepared != null) {
      await files.deleteCapture(prepared);
    } else if (rawPath != null) {
      await _deleteRawPath(files, rawPath);
    }
  }

  Future<void> _deleteRawPath(ImageFileService files, String path) async {
    await files.deleteCapture(
      ImageInput(
        filePath: path,
        fileName: 'frame.jpg',
        mimeType: 'image/jpeg',
        source: ImageSourceType.camera,
      ),
    );
  }
}
