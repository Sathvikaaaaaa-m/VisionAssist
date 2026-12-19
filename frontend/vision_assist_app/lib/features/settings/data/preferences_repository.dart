import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/config/api_config.dart';
import '../../image_acquisition/data/camera_gateway.dart';
import '../../live_assistance/providers/live_capture_config_model.dart';
import '../domain/app_settings.dart';

/// Persistence boundary for VisionAssist user preferences.
abstract interface class PreferencesRepository {
  /// Synchronously loads persisted settings when backed by a preloaded store,
  /// returning validated defaults otherwise.
  AppSettings loadSync();

  /// Loads persisted settings asynchronously, falling back to safe defaults on
  /// corrupted or missing entries.
  Future<AppSettings> load();

  /// Persists the complete [settings] snapshot.
  Future<void> save(AppSettings settings);

  /// Clears stored preference overrides, optionally keeping onboarding status.
  Future<void> clear({bool preserveOnboarding = true});
}

/// [PreferencesRepository] backed by `shared_preferences`.
class SharedPreferencesPreferencesRepository implements PreferencesRepository {
  SharedPreferencesPreferencesRepository({
    this._prefs,
    this.allowHttpBaseUrl = !kReleaseMode,
  });

  static const String keyThemeMode = 'settings.theme_mode';
  static const String keyOnboardingCompleted = 'settings.onboarding_completed';
  static const String keySpeechRate = 'settings.speech_rate';
  static const String keySpeechPitch = 'settings.speech_pitch';
  static const String keySpeechVolume = 'settings.speech_volume';
  static const String keySpeechPreferredLocale =
      'settings.speech_preferred_locale';
  static const String keySpeechVoiceName = 'settings.speech_voice_name';
  static const String keyLiveCaptureIntervalSeconds =
      'settings.live_capture_interval_seconds';
  static const String keyLiveCameraQuality = 'settings.live_camera_quality';
  static const String keyLiveSpeechAudioFocus =
      'settings.live_speech_audio_focus';
  static const String keyCustomApiBaseUrl = 'settings.custom_api_base_url';

  static const List<String> _resettableKeys = <String>[
    keyThemeMode,
    keySpeechRate,
    keySpeechPitch,
    keySpeechVolume,
    keySpeechPreferredLocale,
    keySpeechVoiceName,
    keyLiveCaptureIntervalSeconds,
    keyLiveCameraQuality,
    keyLiveSpeechAudioFocus,
    keyCustomApiBaseUrl,
  ];

  SharedPreferences? _prefs;
  final bool allowHttpBaseUrl;

  @override
  AppSettings loadSync() {
    final prefs = _prefs;
    if (prefs == null) {
      return AppSettings.defaults();
    }
    return _readFrom(prefs);
  }

  @override
  Future<AppSettings> load() async {
    final prefs = await _resolvePrefs();
    if (prefs == null) {
      return AppSettings.defaults();
    }
    return _readFrom(prefs);
  }

  @override
  Future<void> save(AppSettings settings) async {
    final prefs = await _resolvePrefs();
    if (prefs == null) {
      return;
    }

    await prefs.setString(keyThemeMode, settings.themeMode.name);
    await prefs.setBool(
      keyOnboardingCompleted,
      settings.hasCompletedOnboarding,
    );
    await prefs.setDouble(
      keySpeechRate,
      AppSettings.clampSpeechRate(settings.speechRate),
    );
    await prefs.setDouble(
      keySpeechPitch,
      AppSettings.clampSpeechPitch(settings.speechPitch),
    );
    await prefs.setDouble(
      keySpeechVolume,
      AppSettings.clampSpeechVolume(settings.speechVolume),
    );

    await _writeOptionalString(
      prefs,
      keySpeechPreferredLocale,
      settings.speechPreferredLocale,
    );
    await _writeOptionalString(
      prefs,
      keySpeechVoiceName,
      settings.speechVoiceName,
    );

    await prefs.setInt(
      keyLiveCaptureIntervalSeconds,
      AppSettings.clampLiveCaptureIntervalSeconds(
        settings.liveCaptureIntervalSeconds,
      ),
    );
    await prefs.setString(
      keyLiveCameraQuality,
      settings.liveCameraQuality.name,
    );
    await prefs.setString(
      keyLiveSpeechAudioFocus,
      settings.liveSpeechAudioFocusPolicy.name,
    );

    final validatedUrl = ApiConfig.validateCustomBaseUrl(
      settings.customApiBaseUrl,
      allowHttp: allowHttpBaseUrl,
    );
    await _writeOptionalString(prefs, keyCustomApiBaseUrl, validatedUrl);
  }

  @override
  Future<void> clear({bool preserveOnboarding = true}) async {
    final prefs = await _resolvePrefs();
    if (prefs == null) {
      return;
    }
    for (final key in _resettableKeys) {
      await prefs.remove(key);
    }
    if (!preserveOnboarding) {
      await prefs.remove(keyOnboardingCompleted);
    }
  }

  Future<SharedPreferences?> _resolvePrefs() async {
    final existing = _prefs;
    if (existing != null) {
      return existing;
    }
    try {
      final loaded = await SharedPreferences.getInstance();
      _prefs = loaded;
      return loaded;
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }

  AppSettings _readFrom(SharedPreferences prefs) {
    final defaults = AppSettings.defaults();
    return AppSettings(
      themeMode: _readThemeMode(prefs, defaults.themeMode),
      hasCompletedOnboarding: _readBool(
        prefs,
        keyOnboardingCompleted,
        defaults.hasCompletedOnboarding,
      ),
      speechRate: _readDouble(
        prefs,
        keySpeechRate,
        defaults.speechRate,
        min: AppSettings.minSpeechRate,
        max: AppSettings.maxSpeechRate,
      ),
      speechPitch: _readDouble(
        prefs,
        keySpeechPitch,
        defaults.speechPitch,
        min: AppSettings.minSpeechPitch,
        max: AppSettings.maxSpeechPitch,
      ),
      speechVolume: _readDouble(
        prefs,
        keySpeechVolume,
        defaults.speechVolume,
        min: AppSettings.minSpeechVolume,
        max: AppSettings.maxSpeechVolume,
      ),
      speechPreferredLocale: _readString(prefs, keySpeechPreferredLocale),
      speechVoiceName: _readString(prefs, keySpeechVoiceName),
      liveCaptureIntervalSeconds: _readInt(
        prefs,
        keyLiveCaptureIntervalSeconds,
        defaults.liveCaptureIntervalSeconds,
        min: LiveCaptureConfig.minCaptureIntervalSeconds,
        max: LiveCaptureConfig.maxCaptureIntervalSeconds,
      ),
      liveCameraQuality: _readCameraQuality(prefs, defaults.liveCameraQuality),
      liveSpeechAudioFocusPolicy: _readSpeechAudioFocusPolicy(
        prefs,
        defaults.liveSpeechAudioFocusPolicy,
      ),
      customApiBaseUrl: ApiConfig.validateCustomBaseUrl(
        _readString(prefs, keyCustomApiBaseUrl),
        allowHttp: allowHttpBaseUrl,
      ),
    );
  }

  Future<void> _writeOptionalString(
    SharedPreferences prefs,
    String key,
    String? value,
  ) async {
    final trimmed = value?.trim();
    if (trimmed == null || trimmed.isEmpty) {
      await prefs.remove(key);
    } else {
      await prefs.setString(key, trimmed);
    }
  }

  static ThemeMode _readThemeMode(SharedPreferences prefs, ThemeMode fallback) {
    final raw = _readString(prefs, keyThemeMode)?.toLowerCase();
    return switch (raw) {
      'system' => ThemeMode.system,
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => fallback,
    };
  }

  static CameraQuality _readCameraQuality(
    SharedPreferences prefs,
    CameraQuality fallback,
  ) {
    final raw = _readString(prefs, keyLiveCameraQuality)?.toLowerCase();
    return switch (raw) {
      'high' => CameraQuality.high,
      'livebalanced' || 'live_balanced' => CameraQuality.liveBalanced,
      'low' => CameraQuality.low,
      _ => fallback,
    };
  }

  static LiveSpeechAudioFocusPolicy _readSpeechAudioFocusPolicy(
    SharedPreferences prefs,
    LiveSpeechAudioFocusPolicy fallback,
  ) {
    final raw = _readString(prefs, keyLiveSpeechAudioFocus)?.toLowerCase();
    return switch (raw) {
      'auto' => LiveSpeechAudioFocusPolicy.auto,
      'always' => LiveSpeechAudioFocusPolicy.always,
      'never' => LiveSpeechAudioFocusPolicy.never,
      _ => fallback,
    };
  }

  static bool _readBool(SharedPreferences prefs, String key, bool fallback) {
    final raw = prefs.get(key);
    return raw is bool ? raw : fallback;
  }

  static int _readInt(
    SharedPreferences prefs,
    String key,
    int fallback, {
    required int min,
    required int max,
  }) {
    final raw = prefs.get(key);
    if (raw is! int || raw < min || raw > max) {
      return fallback;
    }
    return raw;
  }

  static double _readDouble(
    SharedPreferences prefs,
    String key,
    double fallback, {
    required double min,
    required double max,
  }) {
    final raw = prefs.get(key);
    if (raw is! num) {
      return fallback;
    }
    final value = raw.toDouble();
    if (!value.isFinite || value < min || value > max) {
      return fallback;
    }
    return value;
  }

  static String? _readString(SharedPreferences prefs, String key) {
    final raw = prefs.get(key);
    if (raw is! String) {
      return null;
    }
    final trimmed = raw.trim();
    return trimmed.isEmpty ? null : trimmed;
  }
}
