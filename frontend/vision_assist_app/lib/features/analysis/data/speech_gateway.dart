import 'dart:async';
import 'dart:developer' as developer;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';

/// Raised when text cannot be read aloud.
class SpeechException implements Exception {
  const SpeechException(this.message);

  final String message;

  @override
  String toString() => 'SpeechException: $message';
}

/// Configuration for natural, accessible English text-to-speech playback.
class SpeechSettings {
  const SpeechSettings({
    this.preferredLocales = defaultPreferredLocales,
    this.preferredVoiceName,
    this.speechRate = defaultSpeechRate,
    this.pitch = defaultPitch,
    this.volume = defaultVolume,
    this.requestAudioFocus = true,
  });

  static const List<String> defaultPreferredLocales = <String>[
    'en-IN',
    'en-US',
    'en-GB',
  ];

  /// FlutterTts scales Android speech rate by 2.0, so 0.48 is ~0.96x speed.
  static const double defaultSpeechRate = 0.48;
  static const double defaultPitch = 1.0;
  static const double defaultVolume = 1.0;

  final List<String> preferredLocales;
  final String? preferredVoiceName;
  final double speechRate;
  final double pitch;
  final double volume;
  final bool requestAudioFocus;

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is SpeechSettings &&
            listEquals(other.preferredLocales, preferredLocales) &&
            other.preferredVoiceName == preferredVoiceName &&
            other.speechRate == speechRate &&
            other.pitch == pitch &&
            other.volume == volume &&
            other.requestAudioFocus == requestAudioFocus;
  }

  @override
  int get hashCode => Object.hash(
    Object.hashAll(preferredLocales),
    preferredVoiceName,
    speechRate,
    pitch,
    volume,
    requestAudioFocus,
  );
}

/// Descriptor for an installed offline English voice reported by the TTS engine.
class AvailableSpeechVoice {
  const AvailableSpeechVoice({required this.name, required this.locale});

  final String name;
  final String locale;

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is AvailableSpeechVoice &&
            other.name == name &&
            other.locale == locale;
  }

  @override
  int get hashCode => Object.hash(name, locale);
}

({
  String name,
  String locale,
  String normalizedLocale,
  Map<Object?, Object?> raw,
})?
_extractOfflineEnglishEntry(Object? entry) {
  if (entry is! Map<Object?, Object?>) return null;

  final name = entry['name']?.toString().trim();
  final locale = entry['locale']?.toString().trim();
  if (name == null || name.isEmpty || locale == null || locale.isEmpty) {
    return null;
  }

  final networkRequired = entry['network_required']
      ?.toString()
      .trim()
      .toLowerCase();
  if (networkRequired == '1' || networkRequired == 'true') {
    return null;
  }

  final features = (entry['features']?.toString() ?? '').toLowerCase().split(
    RegExp(r'[\s,]+'),
  );
  if (features.contains('notinstalled')) {
    return null;
  }

  final normalizedLocale = _normalizeLocale(locale);
  if (normalizedLocale != 'en' && !normalizedLocale.startsWith('en-')) {
    return null;
  }

  return (
    name: name,
    locale: locale,
    normalizedLocale: normalizedLocale,
    raw: entry,
  );
}

/// Lists deduplicated, installed offline English voices ranked by quality and
/// preferred locale priority.
List<AvailableSpeechVoice> listAvailableOfflineEnglishVoices(
  Iterable<Object?> rawVoices, {
  List<String> preferredLocales = SpeechSettings.defaultPreferredLocales,
}) {
  final localePriority = <String, int>{
    for (var i = 0; i < preferredLocales.length; i++)
      _normalizeLocale(preferredLocales[i]): i,
  };
  final ranked = <_RankedVoice>[];
  final seen = <String>{};

  for (final entry in rawVoices) {
    final parsed = _extractOfflineEnglishEntry(entry);
    if (parsed == null) continue;
    if (!seen.add('${parsed.name}|${parsed.locale}')) continue;
    ranked.add(
      _RankedVoice(
        name: parsed.name,
        locale: parsed.locale,
        localeRank:
            localePriority[parsed.normalizedLocale] ?? preferredLocales.length,
        qualityRank: _qualityRank(parsed.raw['quality']?.toString()),
        latencyRank: _latencyRank(parsed.raw['latency']?.toString()),
      ),
    );
  }

  ranked.sort((a, b) => a.compareTo(b));
  return [
    for (final item in ranked)
      AvailableSpeechVoice(name: item.name, locale: item.locale),
  ];
}

/// Safely queries installed offline English voices from [FlutterTts].
Future<List<AvailableSpeechVoice>> queryAvailableOfflineEnglishVoices({
  FlutterTts? tts,
  List<String> preferredLocales = SpeechSettings.defaultPreferredLocales,
}) async {
  final client = tts ?? FlutterTts();
  try {
    final raw = await client.getVoices;
    if (raw is! Iterable<Object?>) {
      return const <AvailableSpeechVoice>[];
    }
    return listAvailableOfflineEnglishVoices(
      raw,
      preferredLocales: preferredLocales,
    );
  } on MissingPluginException {
    return const <AvailableSpeechVoice>[];
  } on PlatformException {
    return const <AvailableSpeechVoice>[];
  } on TimeoutException {
    return const <AvailableSpeechVoice>[];
  }
}

/// Selects the highest-quality installed offline English voice matching
/// [preferredVoiceName] (when installed) or [preferredLocales] in priority
/// order.
Map<String, String>? selectPreferredEnglishVoice(
  Iterable<Object?> rawVoices, {
  List<String> preferredLocales = SpeechSettings.defaultPreferredLocales,
  String? preferredVoiceName,
}) {
  final localePriority = <String, int>{
    for (var i = 0; i < preferredLocales.length; i++)
      _normalizeLocale(preferredLocales[i]): i,
  };
  final normalizedRequestedVoice = preferredVoiceName?.trim();

  _RankedVoice? best;
  for (final entry in rawVoices) {
    final parsed = _extractOfflineEnglishEntry(entry);
    if (parsed == null) continue;

    if (normalizedRequestedVoice != null &&
        normalizedRequestedVoice.isNotEmpty &&
        parsed.name == normalizedRequestedVoice) {
      return <String, String>{'name': parsed.name, 'locale': parsed.locale};
    }

    final candidate = _RankedVoice(
      name: parsed.name,
      locale: parsed.locale,
      localeRank:
          localePriority[parsed.normalizedLocale] ?? preferredLocales.length,
      qualityRank: _qualityRank(parsed.raw['quality']?.toString()),
      latencyRank: _latencyRank(parsed.raw['latency']?.toString()),
    );

    if (best == null || candidate.compareTo(best) < 0) {
      best = candidate;
    }
  }

  if (best == null) return null;
  return <String, String>{'name': best.name, 'locale': best.locale};
}

String _normalizeLocale(String locale) =>
    locale.trim().replaceAll('_', '-').toLowerCase();

int _qualityRank(String? quality) => switch (quality?.trim().toLowerCase()) {
  'very high' => 4,
  'high' => 3,
  'normal' => 2,
  'low' => 1,
  'very low' => 0,
  _ => 1,
};

int _latencyRank(String? latency) => switch (latency?.trim().toLowerCase()) {
  'very low' => 4,
  'low' => 3,
  'normal' => 2,
  'high' => 1,
  'very high' => 0,
  _ => 1,
};

class _RankedVoice implements Comparable<_RankedVoice> {
  const _RankedVoice({
    required this.name,
    required this.locale,
    required this.localeRank,
    required this.qualityRank,
    required this.latencyRank,
  });

  final String name;
  final String locale;
  final int localeRank;
  final int qualityRank;
  final int latencyRank;

  @override
  int compareTo(_RankedVoice other) {
    final byLocale = localeRank.compareTo(other.localeRank);
    if (byLocale != 0) return byLocale;
    final byQuality = other.qualityRank.compareTo(qualityRank);
    if (byQuality != 0) return byQuality;
    return other.latencyRank.compareTo(latencyRank);
  }
}

/// Plugin-independent text-to-speech output.
abstract interface class SpeechGateway {
  /// Starts reading [text] and invokes lifecycle handlers as playback runs.
  ///
  /// When [requestAudioFocus] is omitted, implementations fall back to their
  /// configured default audio-focus behavior.
  ///
  /// Throws a [SpeechException] when speech cannot be queued.
  Future<void> speak(
    String text, {
    void Function()? onStart,
    required void Function() onComplete,
    void Function()? onCancel,
    required void Function() onError,
    bool? requestAudioFocus,
  });

  Future<void> pause();

  Future<void> stop();
}

/// [SpeechGateway] backed by the `flutter_tts` plugin.
class FlutterTtsSpeechGateway implements SpeechGateway {
  FlutterTtsSpeechGateway({
    FlutterTts? tts,
    this._settings = const SpeechSettings(),
  }) : _tts = tts ?? FlutterTts();

  static const String _logName = 'visionassist.tts';
  static const Duration _timeout = Duration(seconds: 8);
  static const SpeechException _unavailable = SpeechException(
    'Speech is not available. Check the text-to-speech settings on your '
    'device, then try again.',
  );
  static const SpeechException _missingEnglish = SpeechException(
    'English speech is not installed. Add it in the text-to-speech '
    'settings on your device, then try again.',
  );

  final FlutterTts _tts;
  final SpeechSettings _settings;
  bool _isConfigured = false;
  String? _activeLocale;
  String? _activeVoiceName;

  @override
  Future<void> speak(
    String text, {
    void Function()? onStart,
    required void Function() onComplete,
    void Function()? onCancel,
    required void Function() onError,
    bool? requestAudioFocus,
  }) async {
    _tts.setStartHandler(() {
      developer.log('TTS utterance started.', name: _logName);
      onStart?.call();
    });
    _tts.setContinueHandler(() {
      developer.log('TTS utterance resumed.', name: _logName);
      onStart?.call();
    });
    _tts.setCompletionHandler(() {
      developer.log('TTS utterance completed.', name: _logName);
      onComplete();
    });
    _tts.setCancelHandler(() {
      developer.log('TTS utterance cancelled.', name: _logName);
      onCancel?.call();
    });
    _tts.setErrorHandler((dynamic error) {
      developer.log('TTS engine error callback.', name: _logName, error: error);
      onError();
    });

    await _guard(() async {
      if (!_isConfigured) {
        await _configureEngine();
        _isConfigured = true;
      }
      final shouldRequestFocus =
          requestAudioFocus ?? _settings.requestAudioFocus;
      developer.log(
        'Queueing TTS utterance (chars=${text.length}, '
        'locale=${_activeLocale ?? 'unset'}, '
        'voice=${_activeVoiceName ?? 'default'}, '
        'focus=$shouldRequestFocus).',
        name: _logName,
      );
      if (await _tts.speak(text, focus: shouldRequestFocus) != 1) {
        throw _unavailable;
      }
    });
  }

  Future<void> _configureEngine() async {
    final defaultEngine = await _runOptional(() => _tts.getDefaultEngine);
    developer.log(
      'Initializing TTS engine (defaultEngine=${defaultEngine ?? 'unknown'}).',
      name: _logName,
    );

    final selectedLocale = await _selectAndSetLanguage();
    _activeLocale = selectedLocale;

    await _configurePreferredVoice();
    await _configureAudioProperties();

    developer.log(
      'TTS configured (locale=$_activeLocale, '
      'voice=${_activeVoiceName ?? 'engine-default'}, '
      'rate=${_settings.speechRate}, '
      'pitch=${_settings.pitch}, '
      'volume=${_settings.volume}).',
      name: _logName,
    );
  }

  Future<String> _selectAndSetLanguage() async {
    final availableLocales = <String>[];
    final installedLocales = <String>[];

    for (final locale in _settings.preferredLocales) {
      if (await _tts.isLanguageAvailable(locale) != true) {
        continue;
      }
      availableLocales.add(locale);

      final installed = await _runOptional(
        () => _tts.isLanguageInstalled(locale),
      );
      if (installed != false) {
        installedLocales.add(locale);
      }
    }

    if (availableLocales.isEmpty) {
      throw _missingEnglish;
    }

    // Prefer locales confirmed installed offline; fall back to any available
    // locale if engine installation checks return false for all candidates.
    final candidates = <String>[
      ...installedLocales,
      ...availableLocales.where((locale) => !installedLocales.contains(locale)),
    ];

    for (final locale in candidates) {
      final result = await _tts.setLanguage(locale);
      if (result == 1) {
        return locale;
      }
      developer.log(
        'TTS setLanguage rejected locale=$locale (result=$result).',
        name: _logName,
      );
    }

    throw _unavailable;
  }

  Future<void> _configurePreferredVoice() async {
    final rawVoices = await _runOptional(() => _tts.getVoices);
    if (rawVoices is! Iterable<Object?>) {
      return;
    }

    final preferredVoice = selectPreferredEnglishVoice(
      rawVoices,
      preferredLocales: _settings.preferredLocales,
      preferredVoiceName: _settings.preferredVoiceName,
    );
    if (preferredVoice == null) {
      developer.log(
        'No installed offline English voice found; using locale default.',
        name: _logName,
      );
      return;
    }

    final result = await _runOptional(() => _tts.setVoice(preferredVoice));
    if (result == 1) {
      _activeVoiceName = preferredVoice['name'];
      _activeLocale = preferredVoice['locale'];
    } else {
      developer.log(
        'TTS setVoice fell back to locale default '
        '(voice=${preferredVoice['name']}, result=$result).',
        name: _logName,
      );
    }
  }

  Future<void> _configureAudioProperties() async {
    final rateResult = await _runOptional(
      () => _tts.setSpeechRate(_settings.speechRate),
    );
    final pitchResult = await _runOptional(
      () => _tts.setPitch(_settings.pitch),
    );
    final volumeResult = await _runOptional(
      () => _tts.setVolume(_settings.volume),
    );
    if ((rateResult != null && rateResult != 1) ||
        (pitchResult != null && pitchResult != 1) ||
        (volumeResult != null && volumeResult != 1)) {
      developer.log(
        'TTS audio parameter warning (rate=$rateResult, '
        'pitch=$pitchResult, volume=$volumeResult).',
        name: _logName,
      );
    }
  }

  Future<dynamic> _runOptional(Future<dynamic> Function() action) async {
    try {
      return await action();
    } on MissingPluginException {
      return null;
    } on PlatformException catch (exc) {
      developer.log(
        'Optional TTS query failed: ${exc.code}',
        name: _logName,
        error: exc.message,
      );
      return null;
    }
  }

  @override
  Future<void> pause() => _guard(() async {
    if (await _tts.pause() != 1) {
      throw const SpeechException(
        'Pause is not supported by the text-to-speech engine on this device. '
        'Use Stop to silence speech.',
      );
    }
  });

  @override
  Future<void> stop() => _guard(() async => await _tts.stop());

  /// Reports plugin errors, and an engine that never responds, the same way.
  Future<void> _guard(Future<void> Function() action) async {
    try {
      await action().timeout(_timeout);
    } on PlatformException {
      throw _unavailable;
    } on MissingPluginException {
      throw _unavailable;
    } on TimeoutException {
      throw _unavailable;
    }
  }
}
