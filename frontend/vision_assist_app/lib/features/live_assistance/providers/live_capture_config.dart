import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Provides timing configuration for periodic live-camera frame capture.
final liveCaptureConfigProvider = Provider<LiveCaptureConfig>((ref) {
  return const LiveCaptureConfig();
});

/// Configuration controlling periodic sampled-frame capture intervals.
class LiveCaptureConfig {
  const LiveCaptureConfig({
    this.captureInterval = defaultCaptureInterval,
    this.captureInitialFrameImmediately = true,
  });

  /// Conservative interval suited to CPU-only backend inference latency.
  static const Duration defaultCaptureInterval = Duration(seconds: 8);

  /// Delay between periodic frame-sampling attempts.
  final Duration captureInterval;

  /// Whether [PeriodicFrameController.start] captures a first frame right away.
  final bool captureInitialFrameImmediately;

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
