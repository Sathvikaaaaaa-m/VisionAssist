import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../image_acquisition/data/camera_gateway.dart';

/// Provides timing and capture-resolution configuration for periodic live camera
/// assistance.
final liveCaptureConfigProvider = Provider<LiveCaptureConfig>((ref) {
  return LiveCaptureConfig.fromEnvironment();
});

/// Configuration controlling periodic sampled-frame capture intervals and resolution.
class LiveCaptureConfig {
  const LiveCaptureConfig({
    this.captureInterval = defaultCaptureInterval,
    this.captureInitialFrameImmediately = true,
    this.cameraQuality = defaultCameraQuality,
  });

  /// Creates a [LiveCaptureConfig] honoring `--dart-define` overrides:
  ///
  /// - `LIVE_CAPTURE_INTERVAL_SECONDS` (integer seconds, clamped cleanly to
  ///   `>= minCaptureIntervalSeconds` when positive)
  /// - `LIVE_CAMERA_QUALITY` (`high`, `liveBalanced`, or `low`)
  factory LiveCaptureConfig.fromEnvironment() {
    return LiveCaptureConfig(
      captureInterval: resolveIntervalSeconds(_envCaptureIntervalSeconds),
      cameraQuality: resolveCameraQuality(_envCameraQuality),
    );
  }

  /// Measured CPU pipeline latency sits around 19–52 s on `480p` frames
  /// (~33–73 s at higher resolution), so 15 s avoids tight polling and wasted
  /// camera captures while refreshing standby frames promptly.
  static const Duration defaultCaptureInterval = Duration(seconds: 15);

  /// Minimum safe interval allowed when reading environment overrides.
  static const int minCaptureIntervalSeconds = 3;

  /// Default balanced capture preset (~480p) for periodic live frames.
  static const CameraQuality defaultCameraQuality = CameraQuality.liveBalanced;

  static const String _envCaptureIntervalSeconds = String.fromEnvironment(
    'LIVE_CAPTURE_INTERVAL_SECONDS',
  );
  static const String _envCameraQuality = String.fromEnvironment(
    'LIVE_CAMERA_QUALITY',
  );

  /// Delay between periodic frame-sampling attempts.
  final Duration captureInterval;

  /// Whether [PeriodicFrameController.start] captures a first frame right away.
  final bool captureInitialFrameImmediately;

  /// Resolution profile requested when initializing the live camera session.
  final CameraQuality cameraQuality;

  /// Parses an optional seconds override, returning [defaultCaptureInterval]
  /// when empty or invalid and enforcing at least [minCaptureIntervalSeconds].
  static Duration resolveIntervalSeconds(String rawSeconds) {
    final trimmed = rawSeconds.trim();
    if (trimmed.isEmpty) {
      return defaultCaptureInterval;
    }
    final parsed = int.tryParse(trimmed);
    if (parsed == null || parsed <= 0) {
      return defaultCaptureInterval;
    }
    final clamped = parsed < minCaptureIntervalSeconds
        ? minCaptureIntervalSeconds
        : parsed;
    return Duration(seconds: clamped);
  }

  /// Parses an optional [CameraQuality] override, falling back to
  /// [defaultCameraQuality].
  static CameraQuality resolveCameraQuality(String rawQuality) {
    return switch (rawQuality.trim().toLowerCase()) {
      'high' => CameraQuality.high,
      'livebalanced' ||
      'live_balanced' ||
      'medium' => CameraQuality.liveBalanced,
      'low' => CameraQuality.low,
      _ => defaultCameraQuality,
    };
  }

  /// Validates that [captureInterval] is strictly positive.
  Duration get validatedInterval {
    if (captureInterval <= Duration.zero) {
      throw ArgumentError.value(
        captureInterval,
        'captureInterval',
        'Capture interval must be greater than zero.',
      );
    }
    return captureInterval;
  }
}
