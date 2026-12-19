import 'dart:async';
import 'dart:developer' as developer;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tts/flutter_tts.dart';

import '../../settings/providers/settings_providers.dart';
import '../data/speech_gateway.dart';

/// Shared singleton [FlutterTts] plugin client so secondary queries (such as
/// voice enumeration) never overwrite the static `MethodChannel` handler used
/// by [speechGatewayProvider].
final flutterTtsProvider = Provider<FlutterTts>((ref) => FlutterTts());

/// Provides reactive speech synthesis settings derived from persisted preferences.
final speechSettingsProvider = Provider<SpeechSettings>((ref) {
  return ref.watch(
    appSettingsProvider.select((settings) => settings.toSpeechSettings()),
  );
});

/// Provides text-to-speech output.
final speechGatewayProvider = Provider<SpeechGateway>((ref) {
  return FlutterTtsSpeechGateway(
    tts: ref.watch(flutterTtsProvider),
    settings: ref.watch(speechSettingsProvider),
  );
});

/// Enumerates installed offline English voices available to the TTS engine,
/// cancelling its timeout cleanly if the listener disposes.
final availableSpeechVoicesProvider =
    FutureProvider.autoDispose<List<AvailableSpeechVoice>>((ref) {
      final tts = ref.watch(flutterTtsProvider);
      final preferredLocales = ref.watch(
        speechSettingsProvider.select((s) => s.preferredLocales),
      );
      var cancelled = false;
      final completer = Completer<List<AvailableSpeechVoice>>();
      final timeoutTimer = Timer(const Duration(seconds: 5), () {
        if (!cancelled && !completer.isCompleted) {
          completer.complete(const <AvailableSpeechVoice>[]);
        }
      });

      ref.onDispose(() {
        cancelled = true;
        timeoutTimer.cancel();
        if (!completer.isCompleted) {
          completer.complete(const <AvailableSpeechVoice>[]);
        }
      });

      unawaited(
        queryAvailableOfflineEnglishVoices(
          tts: tts,
          preferredLocales: preferredLocales,
        ).then((voices) {
          timeoutTimer.cancel();
          if (!cancelled && !completer.isCompleted) {
            completer.complete(voices);
          }
        }),
      );

      return completer.future;
    });

/// Controls spoken descriptions and stops them when the results close.
final speechProvider =
    NotifierProvider.autoDispose<SpeechController, SpeechState>(
      SpeechController.new,
    );

enum SpeechStatus { idle, starting, speaking, paused, finished, failed }

/// Identifies which section triggered speech controls.
enum SpeechTarget { description, ocrText }

class SpeechState {
  const SpeechState(this.status, {this.target, this.errorMessage});

  final SpeechStatus status;
  final SpeechTarget? target;

  /// Set only when [status] is [SpeechStatus.failed].
  final String? errorMessage;

  bool isFor(SpeechTarget candidate) => target == candidate;

  bool get isActive => switch (status) {
    SpeechStatus.starting ||
    SpeechStatus.speaking ||
    SpeechStatus.paused => true,
    SpeechStatus.idle || SpeechStatus.finished || SpeechStatus.failed => false,
  };
}

/// Plays, pauses, resumes, and stops one spoken utterance at a time.
///
/// Speech never starts by itself, so it does not talk over TalkBack.
class SpeechController extends Notifier<SpeechState> {
  static const _logName = 'visionassist.tts';
  static const _genericError = 'The description could not be read aloud.';

  late SpeechGateway _gateway;
  String _text = '';
  SpeechTarget _target = SpeechTarget.description;
  bool? _requestAudioFocus;

  /// Identifies the latest request, so events from older ones are ignored.
  int _request = 0;

  @override
  SpeechState build() {
    final gateway = ref.watch(speechGatewayProvider);
    _gateway = gateway;
    ref.onDispose(() {
      if (_request > 0) {
        unawaited(_silence(gateway));
      }
    });
    return const SpeechState(SpeechStatus.idle);
  }

  /// Reads [text] from the beginning for [target].
  Future<void> play(
    String text, {
    SpeechTarget target = SpeechTarget.description,
    bool? requestAudioFocus,
  }) async {
    final request = ++_request;
    _text = text;
    _target = target;
    _requestAudioFocus = requestAudioFocus;
    state = SpeechState(SpeechStatus.starting, target: target);
    // Clears any paused position, so speech starts from the beginning.
    await _silence(_gateway);
    if (!_isCurrent(request)) return;
    await _speak(request);
  }

  Future<void> pause() async {
    if (state.status != SpeechStatus.speaking) return;
    final request = _request;
    state = SpeechState(SpeechStatus.paused, target: _target);
    try {
      await _gateway.pause();
    } on SpeechException catch (exc) {
      _fail(request, exc.message);
    }
  }

  /// Continues from the paused position.
  Future<void> resume() async {
    if (state.status != SpeechStatus.paused) return;
    final request = ++_request;
    state = SpeechState(SpeechStatus.starting, target: _target);
    await _speak(request);
  }

  Future<void> stop() async {
    if (!state.isActive) return;
    _request++;
    state = SpeechState(SpeechStatus.idle, target: _target);
    await _silence(_gateway);
  }

  Future<void> _speak(int request) async {
    try {
      await _gateway.speak(
        _text,
        requestAudioFocus: _requestAudioFocus,
        onStart: () {
          if (_isCurrent(request) && state.status == SpeechStatus.starting) {
            state = SpeechState(SpeechStatus.speaking, target: _target);
          }
        },
        onComplete: () {
          if (_isCurrent(request)) {
            state = SpeechState(SpeechStatus.finished, target: _target);
          }
        },
        onCancel: () {
          if (_isCurrent(request) && state.isActive) {
            state = SpeechState(SpeechStatus.idle, target: _target);
          }
        },
        onError: () => _fail(request, _genericError),
      );
    } on SpeechException catch (exc) {
      _fail(request, exc.message);
      return;
    }

    if (!_isCurrent(request)) {
      // Stopped or closed while speech was starting.
      if (!ref.mounted || !state.isActive) {
        await _silence(_gateway);
      }
      return;
    }
  }

  bool _isCurrent(int request) => ref.mounted && request == _request;

  void _fail(int request, String message) {
    if (_isCurrent(request)) {
      state = SpeechState(
        SpeechStatus.failed,
        target: _target,
        errorMessage: message,
      );
    }
  }

  static Future<void> _silence(SpeechGateway gateway) async {
    try {
      await gateway.stop();
    } on SpeechException catch (exc) {
      developer.log(
        'Could not stop previous TTS utterance: ${exc.message}',
        name: _logName,
      );
    }
  }
}
