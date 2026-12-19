import 'package:flutter_test/flutter_test.dart';

import 'package:vision_assist_app/features/image_acquisition/data/camera_gateway.dart';
import 'package:vision_assist_app/features/live_assistance/providers/live_capture_config.dart';

void main() {
  group('LiveCaptureConfig', () {
    test('uses measured CPU-safe defaults', () {
      const config = LiveCaptureConfig();

      expect(config.captureInterval, const Duration(seconds: 15));
      expect(config.captureInitialFrameImmediately, isTrue);
      expect(config.cameraQuality, CameraQuality.liveBalanced);
      expect(config.speechAudioFocusPolicy, LiveSpeechAudioFocusPolicy.auto);
      expect(config.validatedInterval, const Duration(seconds: 15));
    });

    test(
      'parses environment interval overrides and enforces minimum bound',
      () {
        expect(
          LiveCaptureConfig.resolveIntervalSeconds(''),
          LiveCaptureConfig.defaultCaptureInterval,
        );
        expect(
          LiveCaptureConfig.resolveIntervalSeconds('invalid'),
          LiveCaptureConfig.defaultCaptureInterval,
        );
        expect(
          LiveCaptureConfig.resolveIntervalSeconds('0'),
          LiveCaptureConfig.defaultCaptureInterval,
        );
        expect(
          LiveCaptureConfig.resolveIntervalSeconds('-4'),
          LiveCaptureConfig.defaultCaptureInterval,
        );
        expect(
          LiveCaptureConfig.resolveIntervalSeconds('1'),
          const Duration(seconds: LiveCaptureConfig.minCaptureIntervalSeconds),
        );
        expect(
          LiveCaptureConfig.resolveIntervalSeconds('25'),
          const Duration(seconds: 25),
        );
      },
    );

    test('parses environment camera quality overrides safely', () {
      expect(
        LiveCaptureConfig.resolveCameraQuality(''),
        CameraQuality.liveBalanced,
      );
      expect(
        LiveCaptureConfig.resolveCameraQuality('unknown'),
        CameraQuality.liveBalanced,
      );
      expect(
        LiveCaptureConfig.resolveCameraQuality('high'),
        CameraQuality.high,
      );
      expect(
        LiveCaptureConfig.resolveCameraQuality('medium'),
        CameraQuality.liveBalanced,
      );
      expect(
        LiveCaptureConfig.resolveCameraQuality('live_balanced'),
        CameraQuality.liveBalanced,
      );
      expect(LiveCaptureConfig.resolveCameraQuality('LOW'), CameraQuality.low);
    });

    test('rejects non-positive capture intervals', () {
      const zeroConfig = LiveCaptureConfig(captureInterval: Duration.zero);
      expect(() => zeroConfig.validatedInterval, throwsArgumentError);

      const negativeConfig = LiveCaptureConfig(
        captureInterval: Duration(seconds: -1),
      );
      expect(() => negativeConfig.validatedInterval, throwsArgumentError);
    });

    test('parses LIVE_SPEECH_AUDIO_FOCUS policy overrides safely', () {
      expect(
        LiveCaptureConfig.resolveSpeechAudioFocus(''),
        LiveSpeechAudioFocusPolicy.auto,
      );
      expect(
        LiveCaptureConfig.resolveSpeechAudioFocus('unknown'),
        LiveSpeechAudioFocusPolicy.auto,
      );
      expect(
        LiveCaptureConfig.resolveSpeechAudioFocus('always'),
        LiveSpeechAudioFocusPolicy.always,
      );
      expect(
        LiveCaptureConfig.resolveSpeechAudioFocus('NEVER'),
        LiveSpeechAudioFocusPolicy.never,
      );
    });

    test('resolves audio focus relative to TalkBack accessible navigation', () {
      const autoConfig = LiveCaptureConfig();
      expect(
        autoConfig.resolveLiveSpeechAudioFocus(accessibleNavigation: false),
        isTrue,
      );
      expect(
        autoConfig.resolveLiveSpeechAudioFocus(accessibleNavigation: true),
        isFalse,
      );

      const alwaysConfig = LiveCaptureConfig(
        speechAudioFocusPolicy: LiveSpeechAudioFocusPolicy.always,
      );
      expect(
        alwaysConfig.resolveLiveSpeechAudioFocus(accessibleNavigation: true),
        isTrue,
      );

      const neverConfig = LiveCaptureConfig(
        speechAudioFocusPolicy: LiveSpeechAudioFocusPolicy.never,
      );
      expect(
        neverConfig.resolveLiveSpeechAudioFocus(accessibleNavigation: false),
        isFalse,
      );
    });
  });
}
