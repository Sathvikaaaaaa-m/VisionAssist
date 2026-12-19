import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:vision_assist_app/features/analysis/data/speech_gateway.dart';
import 'package:vision_assist_app/features/analysis/providers/speech_controller.dart';

import 'analysis_fixtures.dart';

void main() {
  late FakeSpeechGateway gateway;
  late ProviderContainer container;
  late SpeechController controller;

  setUp(() {
    gateway = FakeSpeechGateway();
    container = ProviderContainer(
      overrides: [speechGatewayProvider.overrideWithValue(gateway)],
    );
    addTearDown(container.dispose);
    container.listen(speechProvider, (_, _) {});
    controller = container.read(speechProvider.notifier);
  });

  SpeechStatus status() => container.read(speechProvider).status;

  test('plays to the end and can replay', () async {
    expect(status(), SpeechStatus.idle);
    await controller.play('Hello');
    expect(status(), SpeechStatus.speaking);

    gateway.complete!();
    expect(status(), SpeechStatus.finished);

    await controller.play('Hello');
    expect(status(), SpeechStatus.speaking);
    expect(gateway.calls, ['stop', 'speak: Hello', 'stop', 'speak: Hello']);
  });

  test('resumes without clearing the paused position', () async {
    await controller.play('Hello');
    await controller.pause();
    expect(status(), SpeechStatus.paused);

    await controller.resume();
    expect(status(), SpeechStatus.speaking);
    expect(gateway.calls, ['stop', 'speak: Hello', 'pause', 'speak: Hello']);
  });

  test('stops and ignores late events', () async {
    await controller.play('Hello');
    await controller.stop();
    gateway.complete!();

    expect(status(), SpeechStatus.idle);
    expect(gateway.calls.last, 'stop');
  });

  test('reports startup and runtime failures, then recovers', () async {
    gateway.error = const SpeechException('No voice installed.');
    await controller.play('Hello');
    expect(status(), SpeechStatus.failed);
    expect(container.read(speechProvider).errorMessage, 'No voice installed.');

    gateway.error = null;
    await controller.play('Hello');
    expect(status(), SpeechStatus.speaking);

    gateway.fail!();
    expect(status(), SpeechStatus.failed);
  });

  test('stays starting until engine onStart fires, then finishes', () async {
    gateway.autoStart = false;
    await controller.play('Hello', target: SpeechTarget.ocrText);

    expect(status(), SpeechStatus.starting);
    expect(container.read(speechProvider).target, SpeechTarget.ocrText);

    gateway.start!();
    expect(status(), SpeechStatus.speaking);

    gateway.complete!();
    expect(status(), SpeechStatus.finished);
  });

  test('returns to idle when engine cancels an active utterance', () async {
    await controller.play('Hello');
    expect(status(), SpeechStatus.speaking);

    gateway.cancel!();
    expect(status(), SpeechStatus.idle);
  });

  test('stops speaking when the results close', () async {
    await controller.play('Hello');
    container.dispose();
    expect(gateway.calls.last, 'stop');
  });

  test('preserves requestAudioFocus override across play and resume', () async {
    await controller.play('Hello', requestAudioFocus: false);
    expect(gateway.focusCalls, [false]);

    await controller.pause();
    await controller.resume();
    expect(gateway.focusCalls, [false, false]);
  });
}
