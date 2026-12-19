import '../../image_acquisition/data/camera_gateway.dart';

/// Audio-focus policy for unsolicited M4 spoken scene updates.
enum LiveSpeechAudioFocusPolicy {
  /// Requests transient audio focus unless TalkBack / accessible navigation
  /// is active, avoiding audio-focus ducking collisions with screen readers.
  auto,

  /// Always requests transient audio focus during live scene updates.
  always,

  /// Never requests audio focus during live scene updates.
  never,
}

/// Configuration controlling periodic sampled-frame capture intervals,
/// resolution, and live spoken audio-focus behavior.
class LiveCaptureConfig {
  const LiveCaptureConfig({
    this.captureInterval = defaultCaptureInterval,
    this.captureInitialFrameImmediately = true,
    this.cameraQuality = defaultCameraQuality,
    this.speechAudioFocusPolicy = defaultSpeechAudioFocusPolicy,
  });

  /// Creates a [LiveCaptureConfig] honoring `--dart-define` overrides:
  ///
  /// - `LIVE_CAPTURE_INTERVAL_SECONDS` (integer seconds, clamped cleanly to
  ///   `>= minCaptureIntervalSeconds` when positive)
  /// - `LIVE_CAMERA_QUALITY` (`high`, `liveBalanced`, or `low`)
  /// - `LIVE_SPEECH_AUDIO_FOCUS` (`auto`, `always`, or `never`)
  factory LiveCaptureConfig.fromEnvironment() {
    return LiveCaptureConfig(
      captureInterval: resolveIntervalSeconds(_envCaptureIntervalSeconds),
      cameraQuality: resolveCameraQuality(_envCameraQuality),
      speechAudioFocusPolicy: resolveSpeechAudioFocus(_envLiveSpeechAudioFocus),
    );
  }

  /// Measured CPU pipeline latency sits around 19–52 s on `480p` frames
  /// (~33–73 s at higher resolution), so 15 s avoids tight polling and wasted
  /// camera captures while refreshing standby frames promptly.
  static const Duration defaultCaptureInterval = Duration(seconds: 15);

  /// Minimum safe interval allowed when reading environment overrides.
  static const int minCaptureIntervalSeconds = 3;

  /// Maximum user-configurable interval allowed when persisting preferences.
  static const int maxCaptureIntervalSeconds = 120;

  /// Default balanced capture preset (~480p) for periodic live frames.
  static const CameraQuality defaultCameraQuality = CameraQuality.liveBalanced;

  /// Default TalkBack-aware audio-focus policy for unsolicited M4 speech.
  static const LiveSpeechAudioFocusPolicy defaultSpeechAudioFocusPolicy =
      LiveSpeechAudioFocusPolicy.auto;

  static const String _envCaptureIntervalSeconds = String.fromEnvironment(
    'LIVE_CAPTURE_INTERVAL_SECONDS',
  );
  static const String _envCameraQuality = String.fromEnvironment(
    'LIVE_CAMERA_QUALITY',
  );
  static const String _envLiveSpeechAudioFocus = String.fromEnvironment(
    'LIVE_SPEECH_AUDIO_FOCUS',
  );

  /// Delay between periodic frame-sampling attempts.
  final Duration captureInterval;

  /// Whether [PeriodicFrameController.start] captures a first frame right away.
  final bool captureInitialFrameImmediately;

  /// Resolution profile requested when initializing the live camera session.
  final CameraQuality cameraQuality;

  /// Audio-focus policy applied to automatic live speech output.
  final LiveSpeechAudioFocusPolicy speechAudioFocusPolicy;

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

  /// Parses an optional live audio-focus policy override, falling back to
  /// [defaultSpeechAudioFocusPolicy].
  static LiveSpeechAudioFocusPolicy resolveSpeechAudioFocus(String rawPolicy) {
    return switch (rawPolicy.trim().toLowerCase()) {
      'always' || 'true' => LiveSpeechAudioFocusPolicy.always,
      'never' || 'false' => LiveSpeechAudioFocusPolicy.never,
      'auto' => LiveSpeechAudioFocusPolicy.auto,
      _ => defaultSpeechAudioFocusPolicy,
    };
  }

  /// Resolves whether unsolicited M4 speech should request Android transient
  /// audio focus given the current [accessibleNavigation] state.
  bool resolveLiveSpeechAudioFocus({required bool accessibleNavigation}) {
    return switch (speechAudioFocusPolicy) {
      LiveSpeechAudioFocusPolicy.always => true,
      LiveSpeechAudioFocusPolicy.never => false,
      LiveSpeechAudioFocusPolicy.auto => !accessibleNavigation,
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

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is LiveCaptureConfig &&
            other.captureInterval == captureInterval &&
            other.captureInitialFrameImmediately ==
                captureInitialFrameImmediately &&
            other.cameraQuality == cameraQuality &&
            other.speechAudioFocusPolicy == speechAudioFocusPolicy;
  }

  @override
  int get hashCode => Object.hash(
    captureInterval,
    captureInitialFrameImmediately,
    cameraQuality,
    speechAudioFocusPolicy,
  );
}
