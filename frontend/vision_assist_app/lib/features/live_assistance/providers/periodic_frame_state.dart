import '../../../shared/models/image_input.dart';

/// Lifecycle status of periodic camera frame scheduling.
enum FrameSchedulerStatus { idle, running, paused, stopped }

/// A single validated frame sampled from the live camera preview.
class CapturedFrame {
  const CapturedFrame({
    required this.image,
    required this.capturedAt,
    required this.sequence,
  });

  final ImageInput image;
  final DateTime capturedAt;
  final int sequence;
}

/// Observable state of [PeriodicFrameController].
class PeriodicFrameState {
  const PeriodicFrameState({
    this.status = FrameSchedulerStatus.idle,
    this.latestFrame,
    this.isCapturing = false,
    this.capturedCount = 0,
    this.discardedCount = 0,
    this.lastCaptureDurationMs,
    this.lastErrorMessage,
  });

  final FrameSchedulerStatus status;

  /// Most recent unconsumed frame awaiting analysis, if any.
  final CapturedFrame? latestFrame;

  /// Whether an asynchronous `capture()` call is currently in progress.
  final bool isCapturing;

  /// Total frames successfully captured during this scheduler lifecycle.
  final int capturedCount;

  /// Number of unconsumed frames disposed because a newer frame or stop
  /// event superseded them.
  final int discardedCount;

  /// Elapsed duration of the most recent completed `capture()` call, in
  /// milliseconds, used to evaluate camera HAL capture latency on hardware.
  final int? lastCaptureDurationMs;

  /// Non-fatal error message from the most recent failed capture attempt.
  final String? lastErrorMessage;

  bool get isRunning => status == FrameSchedulerStatus.running;
  bool get isPaused => status == FrameSchedulerStatus.paused;

  PeriodicFrameState copyWith({
    FrameSchedulerStatus? status,
    CapturedFrame? latestFrame,
    bool clearLatestFrame = false,
    bool? isCapturing,
    int? capturedCount,
    int? discardedCount,
    int? lastCaptureDurationMs,
    String? lastErrorMessage,
    bool clearError = false,
  }) {
    return PeriodicFrameState(
      status: status ?? this.status,
      latestFrame: clearLatestFrame ? null : (latestFrame ?? this.latestFrame),
      isCapturing: isCapturing ?? this.isCapturing,
      capturedCount: capturedCount ?? this.capturedCount,
      discardedCount: discardedCount ?? this.discardedCount,
      lastCaptureDurationMs:
          lastCaptureDurationMs ?? this.lastCaptureDurationMs,
      lastErrorMessage: clearError
          ? null
          : (lastErrorMessage ?? this.lastErrorMessage),
    );
  }
}
