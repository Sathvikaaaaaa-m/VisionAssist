import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:vision_assist_app/features/analysis/data/speech_gateway.dart';
import 'package:vision_assist_app/features/image_acquisition/data/camera_gateway.dart';
import 'package:vision_assist_app/features/live_assistance/providers/live_capture_config.dart';
import 'package:vision_assist_app/features/settings/data/preferences_repository.dart';
import 'package:vision_assist_app/features/settings/domain/app_settings.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('SharedPreferencesPreferencesRepository', () {
    test('loads default AppSettings when storage is empty', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final prefs = await SharedPreferences.getInstance();
      final repo = SharedPreferencesPreferencesRepository(
        prefs: prefs,
        allowHttpBaseUrl: true,
      );

      final syncLoaded = repo.loadSync();
      final asyncLoaded = await repo.load();

      expect(syncLoaded, AppSettings.defaults());
      expect(asyncLoaded, AppSettings.defaults());
      expect(syncLoaded.themeMode, ThemeMode.system);
      expect(syncLoaded.hasCompletedOnboarding, isFalse);
      expect(syncLoaded.speechRate, SpeechSettings.defaultSpeechRate);
      expect(syncLoaded.speechPitch, SpeechSettings.defaultPitch);
      expect(syncLoaded.speechVolume, SpeechSettings.defaultVolume);
      expect(syncLoaded.liveCaptureIntervalSeconds, 15);
      expect(syncLoaded.liveCameraQuality, CameraQuality.liveBalanced);
      expect(
        syncLoaded.liveSpeechAudioFocusPolicy,
        LiveSpeechAudioFocusPolicy.auto,
      );
      expect(syncLoaded.customApiBaseUrl, isNull);
    });

    test('persists and restores complete settings round-trip', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final prefs = await SharedPreferences.getInstance();
      final repo = SharedPreferencesPreferencesRepository(
        prefs: prefs,
        allowHttpBaseUrl: true,
      );

      const updated = AppSettings(
        themeMode: ThemeMode.dark,
        hasCompletedOnboarding: true,
        speechRate: 0.65,
        speechPitch: 1.15,
        speechVolume: 0.85,
        speechPreferredLocale: 'en-US',
        speechVoiceName: 'en-us-x-sfg-local',
        liveCaptureIntervalSeconds: 25,
        liveCameraQuality: CameraQuality.high,
        liveSpeechAudioFocusPolicy: LiveSpeechAudioFocusPolicy.never,
        customApiBaseUrl: 'http://192.168.1.42:8000///',
      );

      await repo.save(updated);

      // Simulate cold restart reading from the same SharedPreferences backend.
      final reloadedRepo = SharedPreferencesPreferencesRepository(
        prefs: await SharedPreferences.getInstance(),
        allowHttpBaseUrl: true,
      );
      final loaded = reloadedRepo.loadSync();

      expect(loaded.themeMode, ThemeMode.dark);
      expect(loaded.hasCompletedOnboarding, isTrue);
      expect(loaded.speechRate, 0.65);
      expect(loaded.speechPitch, 1.15);
      expect(loaded.speechVolume, 0.85);
      expect(loaded.speechPreferredLocale, 'en-US');
      expect(loaded.speechVoiceName, 'en-us-x-sfg-local');
      expect(loaded.liveCaptureIntervalSeconds, 25);
      expect(loaded.liveCameraQuality, CameraQuality.high);
      expect(
        loaded.liveSpeechAudioFocusPolicy,
        LiveSpeechAudioFocusPolicy.never,
      );
      expect(loaded.customApiBaseUrl, 'http://192.168.1.42:8000');
    });

    test(
      'falls back safely on corrupted, wrong-type, or out-of-range values',
      () async {
        SharedPreferences.setMockInitialValues(<String, Object>{
          SharedPreferencesPreferencesRepository.keyThemeMode: 'neon',
          SharedPreferencesPreferencesRepository.keyOnboardingCompleted:
              'not-a-bool',
          SharedPreferencesPreferencesRepository.keySpeechRate: 'fast',
          SharedPreferencesPreferencesRepository.keySpeechPitch: 99.0,
          SharedPreferencesPreferencesRepository.keySpeechVolume: -0.5,
          SharedPreferencesPreferencesRepository.keySpeechPreferredLocale:
              '   ',
          SharedPreferencesPreferencesRepository.keySpeechVoiceName: 123,
          SharedPreferencesPreferencesRepository.keyLiveCaptureIntervalSeconds:
              1,
          SharedPreferencesPreferencesRepository.keyLiveCameraQuality: 'ultra',
          SharedPreferencesPreferencesRepository.keyLiveSpeechAudioFocus:
              'loud',
          SharedPreferencesPreferencesRepository.keyCustomApiBaseUrl:
              'ftp://invalid.host',
        });
        final prefs = await SharedPreferences.getInstance();
        final repo = SharedPreferencesPreferencesRepository(
          prefs: prefs,
          allowHttpBaseUrl: true,
        );

        final loaded = repo.loadSync();
        expect(loaded, AppSettings.defaults());
      },
    );

    test(
      'rejects cleartext http custom URL when allowHttpBaseUrl is false',
      () async {
        SharedPreferences.setMockInitialValues(<String, Object>{
          SharedPreferencesPreferencesRepository.keyCustomApiBaseUrl:
              'http://192.168.1.42:8000',
        });
        final prefs = await SharedPreferences.getInstance();
        final releaseRepo = SharedPreferencesPreferencesRepository(
          prefs: prefs,
          allowHttpBaseUrl: false,
        );

        expect(releaseRepo.loadSync().customApiBaseUrl, isNull);

        await releaseRepo.save(
          const AppSettings(customApiBaseUrl: 'https://api.visionassist.app/'),
        );
        expect(
          releaseRepo.loadSync().customApiBaseUrl,
          'https://api.visionassist.app',
        );
      },
    );

    test('clear preserves onboarding by default and resets everything when requested', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final prefs = await SharedPreferences.getInstance();
      final repo = SharedPreferencesPreferencesRepository(
        prefs: prefs,
        allowHttpBaseUrl: true,
      );

      await repo.save(
        const AppSettings(
          themeMode: ThemeMode.light,
          hasCompletedOnboarding: true,
          speechRate: 0.7,
          customApiBaseUrl: 'http://192.168.1.99:8000',
        ),
      );

      await repo.clear(preserveOnboarding: true);
      final afterPreserve = repo.loadSync();
      expect(afterPreserve.themeMode, ThemeMode.system);
      expect(afterPreserve.speechRate, SpeechSettings.defaultSpeechRate);
      expect(afterPreserve.customApiBaseUrl, isNull);
      expect(afterPreserve.hasCompletedOnboarding, isTrue);

      await repo.clear(preserveOnboarding: false);
      final afterFullClear = repo.loadSync();
      expect(afterFullClear.hasCompletedOnboarding, isFalse);
    });
  });
}
