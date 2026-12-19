import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:vision_assist_app/features/analysis/data/speech_gateway.dart';

class _RecordingFlutterTts extends FlutterTts {
  final List<({String text, bool focus})> recordedSpeaks = [];

  @override
  Future<dynamic> speak(String text, {bool focus = false}) async {
    recordedSpeaks.add((text: text, focus: focus));
    return 1;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('flutter_tts');

  group('selectPreferredEnglishVoice', () {
    test('prefers installed offline en-IN voice with highest quality', () {
      final selected = selectPreferredEnglishVoice(<Map<String, String>>[
        {
          'name': 'en-in-network',
          'locale': 'en-IN',
          'quality': 'very high',
          'network_required': '1',
          'features': '',
        },
        {
          'name': 'en-in-missing',
          'locale': 'en-IN',
          'quality': 'very high',
          'network_required': '0',
          'features': 'notInstalled',
        },
        {
          'name': 'en-us-high',
          'locale': 'en-US',
          'quality': 'very high',
          'network_required': '0',
          'features': '',
        },
        {
          'name': 'en-in-low',
          'locale': 'en-IN',
          'quality': 'low',
          'network_required': '0',
          'features': '',
        },
        {
          'name': 'en-in-high',
          'locale': 'en-IN',
          'quality': 'high',
          'network_required': '0',
          'features': '',
        },
      ]);

      expect(selected, {'name': 'en-in-high', 'locale': 'en-IN'});
    });

    test('falls back to installed en-US or en-GB offline voice', () {
      final selected = selectPreferredEnglishVoice(<Map<String, String>>[
        {
          'name': 'hi-in-offline',
          'locale': 'hi-IN',
          'quality': 'high',
          'network_required': '0',
          'features': '',
        },
        {
          'name': 'en-gb-normal',
          'locale': 'en-GB',
          'quality': 'normal',
          'network_required': '0',
          'features': '',
        },
        {
          'name': 'en-us-high',
          'locale': 'en-US',
          'quality': 'high',
          'network_required': '0',
          'features': '',
        },
      ]);

      expect(selected, {'name': 'en-us-high', 'locale': 'en-US'});
    });

    test('returns null when no installed offline English voice exists', () {
      final selected = selectPreferredEnglishVoice(<Map<String, String>>[
        {
          'name': 'fr-fr',
          'locale': 'fr-FR',
          'quality': 'high',
          'network_required': '0',
          'features': '',
        },
        {
          'name': 'en-in-uninstalled',
          'locale': 'en-IN',
          'quality': 'high',
          'network_required': '0',
          'features': 'notInstalled',
        },
      ]);

      expect(selected, isNull);
    });

    test('prefers requested installed offline voice when available and falls back safely', () {
      const voices = <Map<String, String>>[
        {
          'name': 'en-in-high',
          'locale': 'en-IN',
          'quality': 'high',
          'network_required': '0',
          'features': '',
        },
        {
          'name': 'en-gb-custom',
          'locale': 'en-GB',
          'quality': 'normal',
          'network_required': '0',
          'features': '',
        },
      ];

      expect(
        selectPreferredEnglishVoice(voices, preferredVoiceName: 'en-gb-custom'),
        {'name': 'en-gb-custom', 'locale': 'en-GB'},
      );
      expect(
        selectPreferredEnglishVoice(
          voices,
          preferredVoiceName: 'missing-voice',
        ),
        {'name': 'en-in-high', 'locale': 'en-IN'},
      );
    });

    test(
      'lists deduplicated installed offline English voices in priority order',
      () {
        final voices = listAvailableOfflineEnglishVoices(<Map<String, String>>[
          {
            'name': 'fr-fr',
            'locale': 'fr-FR',
            'quality': 'very high',
            'network_required': '0',
            'features': '',
          },
          {
            'name': 'en-us-high',
            'locale': 'en-US',
            'quality': 'high',
            'network_required': '0',
            'features': '',
          },
          {
            'name': 'en-in-high',
            'locale': 'en-IN',
            'quality': 'high',
            'network_required': '0',
            'features': '',
          },
          {
            'name': 'en-in-high',
            'locale': 'en-IN',
            'quality': 'high',
            'network_required': '0',
            'features': '',
          },
          {
            'name': 'en-in-network',
            'locale': 'en-IN',
            'quality': 'very high',
            'network_required': '1',
            'features': '',
          },
        ]);

        expect(voices, const [
          AvailableSpeechVoice(name: 'en-in-high', locale: 'en-IN'),
          AvailableSpeechVoice(name: 'en-us-high', locale: 'en-US'),
        ]);
      },
    );
  });

  group('FlutterTtsSpeechGateway', () {
    late List<MethodCall> methodCalls;

    setUp(() {
      methodCalls = <MethodCall>[];
    });

    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
    });

    test(
      'configures preferred engine voice, audio properties, and handlers',
      () async {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, (call) async {
              methodCalls.add(call);
              return switch (call.method) {
                'getDefaultEngine' => 'com.google.android.tts',
                'isLanguageAvailable' => true,
                'isLanguageInstalled' => call.arguments == 'en-IN',
                'setLanguage' => 1,
                'getVoices' => <Map<String, String>>[
                  {
                    'name': 'en-in-x-ene-local',
                    'locale': 'en-IN',
                    'quality': 'high',
                    'network_required': '0',
                    'features': '',
                  },
                ],
                'setVoice' => 1,
                'setSpeechRate' => 1,
                'setPitch' => 1,
                'setVolume' => 1,
                'speak' => 1,
                _ => 1,
              };
            });

        var started = 0;
        var completed = 0;
        var cancelled = 0;
        var errored = 0;

        final gateway = FlutterTtsSpeechGateway();
        await gateway.speak(
          'A bus is parked near the curb.',
          onStart: () => started++,
          onComplete: () => completed++,
          onCancel: () => cancelled++,
          onError: () => errored++,
        );

        expect(
          methodCalls.map((c) => c.method),
          containsAllInOrder([
            'getDefaultEngine',
            'isLanguageAvailable',
            'isLanguageInstalled',
            'setLanguage',
            'getVoices',
            'setVoice',
            'setSpeechRate',
            'setPitch',
            'setVolume',
            'speak',
          ]),
        );

        Future<void> dispatch(String method, [Object? arguments]) {
          return TestDefaultBinaryMessengerBinding
              .instance
              .defaultBinaryMessenger
              .handlePlatformMessage(
                channel.name,
                channel.codec.encodeMethodCall(MethodCall(method, arguments)),
                (_) {},
              );
        }

        await dispatch('speak.onStart');
        await dispatch('speak.onContinue');
        await dispatch('speak.onCancel');
        await dispatch('speak.onComplete');
        await dispatch('speak.onError', 'synth error');

        expect(started, 2);
        expect(cancelled, 1);
        expect(completed, 1);
        expect(errored, 1);
      },
    );

    test('throws SpeechException when setLanguage returns failure', () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            return switch (call.method) {
              'isLanguageAvailable' => true,
              'isLanguageInstalled' => true,
              'setLanguage' => 0,
              _ => null,
            };
          });

      final gateway = FlutterTtsSpeechGateway();
      await expectLater(
        () => gateway.speak('Hello', onComplete: () {}, onError: () {}),
        throwsA(isA<SpeechException>()),
      );
    });

    test(
      'honors explicit requestAudioFocus override over SpeechSettings default',
      () async {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, (call) async {
              methodCalls.add(call);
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

        final recordingTts = _RecordingFlutterTts();
        final gateway = FlutterTtsSpeechGateway(tts: recordingTts);
        await gateway.speak(
          'Live update',
          requestAudioFocus: false,
          onComplete: () {},
          onError: () {},
        );
        await gateway.speak('Manual replay', onComplete: () {}, onError: () {});

        expect(recordingTts.recordedSpeaks, [
          (text: 'Live update', focus: false),
          (text: 'Manual replay', focus: true),
        ]);
      },
    );
  });
}
