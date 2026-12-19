import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/config/api_config.dart';
import '../../image_acquisition/data/camera_gateway.dart';
import '../../live_assistance/providers/live_capture_config_model.dart';
import '../data/preferences_repository.dart';
import '../domain/app_settings.dart';

/// Optional preloaded [SharedPreferences] instance injected in `main()`.
///
/// Leaving this `null` in unit or widget tests allows `AppSettingsController`
/// to initialize synchronously with validated defaults without requiring
/// platform-channel setup.
final sharedPreferencesProvider = Provider<SharedPreferences?>((ref) => null);

/// Provides the persistence backend for user settings.
final preferencesRepositoryProvider = Provider<PreferencesRepository>((ref) {
  return SharedPreferencesPreferencesRepository(
    prefs: ref.watch(sharedPreferencesProvider),
  );
});

/// Reactive application settings backed by [PreferencesRepository].
final appSettingsProvider =
    NotifierProvider<AppSettingsController, AppSettings>(
      AppSettingsController.new,
    );

/// Active Material 3 [ThemeMode] selected by the user.
final themeModeProvider = Provider<ThemeMode>((ref) {
  return ref.watch(appSettingsProvider.select((s) => s.themeMode));
});

/// Whether the user has completed or skipped first-run onboarding.
final hasCompletedOnboardingProvider = Provider<bool>((ref) {
  return ref.watch(appSettingsProvider.select((s) => s.hasCompletedOnboarding));
});

/// Coordinates persisted and reactive updates across [AppSettings].
class AppSettingsController extends Notifier<AppSettings> {
  late PreferencesRepository _repository;

  @override
  AppSettings build() {
    _repository = ref.watch(preferencesRepositoryProvider);
    return _repository.loadSync();
  }

  /// Reloads preferences asynchronously from [PreferencesRepository].
  Future<void> reload() async {
    final loaded = await _repository.load();
    if (!ref.mounted) return;
    state = loaded;
  }

  Future<void> setThemeMode(ThemeMode themeMode) {
    return _commit(state.copyWith(themeMode: themeMode));
  }

  Future<void> setOnboardingCompleted(bool completed) {
    return _commit(state.copyWith(hasCompletedOnboarding: completed));
  }

  Future<void> setSpeechRate(double rate) {
    return _commit(
      state.copyWith(speechRate: AppSettings.clampSpeechRate(rate)),
    );
  }

  Future<void> setSpeechPitch(double pitch) {
    return _commit(
      state.copyWith(speechPitch: AppSettings.clampSpeechPitch(pitch)),
    );
  }

  Future<void> setSpeechVolume(double volume) {
    return _commit(
      state.copyWith(speechVolume: AppSettings.clampSpeechVolume(volume)),
    );
  }

  Future<void> setSpeechPreferredLocale(String? locale) {
    final trimmed = locale?.trim();
    return _commit(
      trimmed == null || trimmed.isEmpty
          ? state.copyWith(clearSpeechPreferredLocale: true)
          : state.copyWith(speechPreferredLocale: trimmed),
    );
  }

  Future<void> setSpeechVoiceName(String? voiceName) {
    final trimmed = voiceName?.trim();
    return _commit(
      trimmed == null || trimmed.isEmpty
          ? state.copyWith(clearSpeechVoiceName: true)
          : state.copyWith(speechVoiceName: trimmed),
    );
  }

  Future<void> setLiveCaptureIntervalSeconds(int seconds) {
    return _commit(
      state.copyWith(
        liveCaptureIntervalSeconds: AppSettings.clampLiveCaptureIntervalSeconds(
          seconds,
        ),
      ),
    );
  }

  Future<void> setLiveCameraQuality(CameraQuality quality) {
    return _commit(state.copyWith(liveCameraQuality: quality));
  }

  Future<void> setLiveSpeechAudioFocusPolicy(
    LiveSpeechAudioFocusPolicy policy,
  ) {
    return _commit(state.copyWith(liveSpeechAudioFocusPolicy: policy));
  }

  /// Saves a validated custom backend URL override, or clears it when blank.
  ///
  /// Returns `false` if a non-blank [rawUrl] is invalid or disallowed under the
  /// active scheme rules (leaving existing settings unchanged).
  Future<bool> setCustomApiBaseUrl(
    String? rawUrl, {
    bool allowHttp = !kReleaseMode,
  }) async {
    final trimmed = rawUrl?.trim();
    if (trimmed == null || trimmed.isEmpty) {
      await _commit(state.copyWith(clearCustomApiBaseUrl: true));
      return true;
    }
    final validated = ApiConfig.validateCustomBaseUrl(
      trimmed,
      allowHttp: allowHttp,
    );
    if (validated == null) {
      return false;
    }
    await _commit(state.copyWith(customApiBaseUrl: validated));
    return true;
  }

  /// Restores defaults, preserving onboarding completion unless
  /// [preserveOnboarding] is set to `false`.
  Future<void> resetToDefaults({bool preserveOnboarding = true}) async {
    final next = AppSettings.defaults(
      hasCompletedOnboarding:
          preserveOnboarding && state.hasCompletedOnboarding,
    );
    state = next;
    await _repository.clear(preserveOnboarding: preserveOnboarding);
  }

  Future<void> _commit(AppSettings next) async {
    state = next;
    await _repository.save(next);
  }
}
