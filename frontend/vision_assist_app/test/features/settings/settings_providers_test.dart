import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:vision_assist_app/app/app.dart';
import 'package:vision_assist_app/core/config/api_config.dart';
import 'package:vision_assist_app/features/analysis/providers/analysis_providers.dart';
import 'package:vision_assist_app/features/analysis/providers/speech_controller.dart';
import 'package:vision_assist_app/features/image_acquisition/data/camera_gateway.dart';
import 'package:vision_assist_app/features/live_assistance/providers/live_capture_config.dart';
import 'package:vision_assist_app/features/settings/providers/settings_providers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Settings providers reactivity', () {
    test('propagates speech, live capture, API config, and resetToDefaults reactively', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final prefs = await SharedPreferences.getInstance();
      final container = ProviderContainer(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      );
      addTearDown(container.dispose);

      final controller = container.read(appSettingsProvider.notifier);

      // Initial defaults match baseline constants.
      expect(
        container.read(apiConfigProvider).baseUrl,
        ApiConfig.defaultEmulatorBaseUrl,
      );
      expect(
        container.read(liveCaptureConfigProvider).cameraQuality,
        CameraQuality.liveBalanced,
      );

      await controller.setSpeechRate(0.62);
      await controller.setSpeechPitch(1.25);
      await controller.setSpeechVolume(0.8);
      await controller.setSpeechPreferredLocale('en-GB');
      await controller.setSpeechVoiceName('en-gb-x-rjs-local');
      await controller.setLiveCaptureIntervalSeconds(30);
      await controller.setLiveCameraQuality(CameraQuality.high);
      await controller.setLiveSpeechAudioFocusPolicy(
        LiveSpeechAudioFocusPolicy.never,
      );
      await controller.setOnboardingCompleted(true);

      final speechSettings = container.read(speechSettingsProvider);
      expect(speechSettings.speechRate, 0.62);
      expect(speechSettings.pitch, 1.25);
      expect(speechSettings.volume, 0.8);
      expect(speechSettings.preferredLocales.first, 'en-GB');
      expect(speechSettings.preferredVoiceName, 'en-gb-x-rjs-local');

      final liveConfig = container.read(liveCaptureConfigProvider);
      expect(liveConfig.captureInterval, const Duration(seconds: 30));
      expect(liveConfig.cameraQuality, CameraQuality.high);
      expect(
        liveConfig.speechAudioFocusPolicy,
        LiveSpeechAudioFocusPolicy.never,
      );
      expect(container.read(hasCompletedOnboardingProvider), isTrue);

      // Invalid backend URL is rejected cleanly without mutating state.
      final rejected = await controller.setCustomApiBaseUrl(
        'not a valid url',
        allowHttp: true,
      );
      expect(rejected, isFalse);
      expect(
        container.read(apiConfigProvider).baseUrl,
        ApiConfig.defaultEmulatorBaseUrl,
      );

      // Valid custom URL updates apiConfigProvider and Dio baseUrl immediately.
      final accepted = await controller.setCustomApiBaseUrl(
        'http://192.168.1.77:8000/',
        allowHttp: true,
      );
      expect(accepted, isTrue);
      expect(
        container.read(apiConfigProvider).baseUrl,
        'http://192.168.1.77:8000',
      );
      expect(
        container.read(dioProvider).options.baseUrl,
        'http://192.168.1.77:8000',
      );

      // Reset restores defaults while preserving onboarding by default.
      await controller.resetToDefaults();
      expect(container.read(themeModeProvider), ThemeMode.system);
      expect(
        container.read(apiConfigProvider).baseUrl,
        ApiConfig.defaultEmulatorBaseUrl,
      );
      expect(
        container.read(liveCaptureConfigProvider).captureInterval,
        const Duration(seconds: 15),
      );
      expect(container.read(hasCompletedOnboardingProvider), isTrue);
    });

    test('applies updated speech rate and pitch on next SpeechController.play() without restart', () async {
      const channel = MethodChannel('flutter_tts');
      final calls = <MethodCall>[];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            calls.add(call);
            return switch (call.method) {
              'isLanguageAvailable' => true,
              'isLanguageInstalled' => true,
              'setLanguage' => 1,
              'getVoices' => <Map<String, String>>[],
              'setSpeechRate' => 1,
              'setPitch' => 1,
              'setVolume' => 1,
              'speak' => 1,
              _ => 1,
            };
          });
      addTearDown(() {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, null);
      });

      SharedPreferences.setMockInitialValues(<String, Object>{});
      final prefs = await SharedPreferences.getInstance();
      final container = ProviderContainer(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      );
      addTearDown(container.dispose);
      container.listen(speechProvider, (_, _) {});

      await container.read(speechProvider.notifier).play('First sample');
      expect(
        calls
            .where((c) => c.method == 'setSpeechRate')
            .map((c) => c.arguments)
            .toList(),
        [0.48],
      );

      calls.clear();
      await container.read(appSettingsProvider.notifier).setSpeechRate(0.75);
      await container.read(appSettingsProvider.notifier).setSpeechPitch(1.3);

      await container.read(speechProvider.notifier).play('Second sample');
      expect(
        calls
            .where((c) => c.method == 'setSpeechRate')
            .map((c) => c.arguments)
            .toList(),
        [0.75],
      );
      expect(
        calls
            .where((c) => c.method == 'setPitch')
            .map((c) => c.arguments)
            .toList(),
        [1.3],
      );
    });
  });

  testWidgets('VisionAssistApp switches ThemeMode reactively', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        child: const VisionAssistApp(),
      ),
    );
    await tester.pumpAndSettle();

    MaterialApp readApp() =>
        tester.widget<MaterialApp>(find.byType(MaterialApp));

    expect(readApp().themeMode, ThemeMode.system);

    final container = ProviderScope.containerOf(
      tester.element(find.byType(VisionAssistApp)),
    );
    await container
        .read(appSettingsProvider.notifier)
        .setThemeMode(ThemeMode.dark);
    await tester.pumpAndSettle();
    expect(readApp().themeMode, ThemeMode.dark);

    await container
        .read(appSettingsProvider.notifier)
        .setThemeMode(ThemeMode.light);
    await tester.pumpAndSettle();
    expect(readApp().themeMode, ThemeMode.light);
  });
}
