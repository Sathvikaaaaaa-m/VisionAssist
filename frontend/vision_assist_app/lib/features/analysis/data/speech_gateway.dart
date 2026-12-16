import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';

/// Raised when text cannot be read aloud.
class SpeechException implements Exception {
  const SpeechException(this.message);

  final String message;

  @override
  String toString() => 'SpeechException: $message';
}

/// Plugin-independent text-to-speech output.
abstract interface class SpeechGateway {
  /// Starts reading [text] and returns once speech has been requested.
  ///
  /// After [pause], calling this with the same text continues from the paused
  /// position. Throws a [SpeechException] when speech cannot start.
  Future<void> speak(
    String text, {
    required void Function() onComplete,
    required void Function() onError,
  });

  Future<void> pause();

  Future<void> stop();
}

/// [SpeechGateway] backed by the `flutter_tts` plugin.
class FlutterTtsSpeechGateway implements SpeechGateway {
  FlutterTtsSpeechGateway({FlutterTts? tts}) : _tts = tts ?? FlutterTts();

  static const String _language = 'en-US';
  static const Duration _timeout = Duration(seconds: 8);
  static const SpeechException _unavailable = SpeechException(
    'Speech is not available. Check the text-to-speech settings on your '
    'device, then try again.',
  );

  final FlutterTts _tts;
  bool _hasLanguage = false;

  @override
  Future<void> speak(
    String text, {
    required void Function() onComplete,
    required void Function() onError,
  }) async {
    _tts.setCompletionHandler(onComplete);
    _tts.setErrorHandler((_) => onError());
    await _guard(() async {
      if (!_hasLanguage) {
        if (await _tts.isLanguageAvailable(_language) != true) {
          throw const SpeechException(
            'English speech is not installed. Add it in the text-to-speech '
            'settings on your device, then try again.',
          );
        }
        await _tts.setLanguage(_language);
        _hasLanguage = true;
      }
      if (await _tts.speak(text) != 1) {
        throw _unavailable;
      }
    });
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
