import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:vision_assist_app/core/theme/app_theme.dart';
import 'package:vision_assist_app/features/analysis/analysis_results_screen.dart';
import 'package:vision_assist_app/features/analysis/data/speech_gateway.dart';
import 'package:vision_assist_app/features/analysis/providers/speech_controller.dart';
import 'package:vision_assist_app/shared/widgets/empty_state_view.dart';
import 'package:vision_assist_app/shared/widgets/error_state_view.dart';

import 'analysis_fixtures.dart';

void main() {
  late FakeSpeechGateway gateway;

  setUp(() => gateway = FakeSpeechGateway());

  Future<void> pumpResults(
    WidgetTester tester,
    Map<String, dynamic> json, {
    double textScale = 1,
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [speechGatewayProvider.overrideWithValue(gateway)],
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(textScale)),
            child: child!,
          ),
          home: AnalysisResultsScreen(
            response: parse(json),
            imagePath: '/fake/photo.jpg',
            onAnalyzeAnother: () {},
            onExit: () {},
          ),
        ),
      ),
    );
    await tester.pump();
  }

  Future<void> tapButton(WidgetTester tester, String label) async {
    await tester.ensureVisible(find.text(label));
    await tester.pump();
    await tester.tap(find.text(label));
    await tester.pump();
    await tester.pump();
  }

  testWidgets('shows every section of a full result', (tester) async {
    await pumpResults(tester, successJson());

    expect(find.textContaining('An electric transit bus'), findsOneWidget);
    expect(find.text('Objects (2)'), findsOneWidget);
    expect(find.text('EMT'), findsOneWidget);
    expect(find.text('Relative depth'), findsOneWidget);
    expect(
      find.textContaining('does not measure real distance'),
      findsOneWidget,
    );
    expect(find.text('Some details are missing'), findsNothing);
    expect(gateway.calls, isEmpty, reason: 'Speech must not start by itself.');
  });

  for (final module in [
    'object_detection',
    'ocr',
    'depth_estimation',
    'context_fusion',
    'vlm',
  ]) {
    testWidgets('stays usable when $module fails', (tester) async {
      await pumpResults(tester, withModule(successJson(), module));

      expect(tester.takeException(), isNull);
      expect(find.text('Some details are missing'), findsOneWidget);
      expect(find.textContaining('Internal module detail'), findsNothing);
      expect(find.text('Play Description'), findsOneWidget);
    });
  }

  testWidgets('shows the empty state when nothing was recognized', (
    tester,
  ) async {
    final json = withModule(successJson(), 'vlm', status: 'disabled');
    final analysis = json['analysis'] as Map<String, dynamic>;
    analysis['objects'] = <dynamic>[];
    analysis['recognized_text'] = <dynamic>[];
    analysis['context'] = null;
    await pumpResults(tester, json);

    expect(find.byType(EmptyStateView), findsOneWidget);
  });

  testWidgets('plays, pauses, resumes, stops, and replays', (tester) async {
    await pumpResults(tester, successJson());

    await tapButton(tester, 'Play Description');
    await tapButton(tester, 'Pause');
    await tapButton(tester, 'Resume');
    await tapButton(tester, 'Stop');
    expect(find.text('Play Description'), findsOneWidget);

    await tapButton(tester, 'Play Description');
    gateway.complete!();
    await tester.pump();
    expect(find.text('Replay Description'), findsOneWidget);
  });

  testWidgets('shows speech failures and keeps the results', (tester) async {
    gateway.error = const SpeechException('No voice installed.');
    await pumpResults(tester, successJson());
    await tapButton(tester, 'Play Description');

    expect(find.byType(ErrorStateView), findsOneWidget);
    expect(find.text('No voice installed.'), findsOneWidget);
    expect(find.text('Objects (2)'), findsOneWidget);

    gateway.error = null;
    await tapButton(tester, 'Try Again');
    expect(find.text('Pause'), findsOneWidget);
  });

  testWidgets('announces the result and reads each object as one item', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    try {
      await pumpResults(tester, successJson());

      final description = tester.getSemantics(
        find.textContaining('An electric transit bus'),
      );
      expect(description.flagsCollection.isLiveRegion, isTrue);
      expect(
        find.bySemanticsLabel(RegExp(r'Person\s+Relatively near')),
        findsOneWidget,
      );
    } finally {
      handle.dispose();
    }
  });

  testWidgets('plays recognized text separately with Read Text controls', (
    tester,
  ) async {
    await pumpResults(tester, successJson());

    expect(find.text('Read Text'), findsOneWidget);
    await tapButton(tester, 'Read Text');

    expect(gateway.calls.last, 'speak: EMT.');
    expect(find.text('Play Description'), findsOneWidget);
    expect(find.text('Pause'), findsOneWidget);
    expect(find.text('Stop'), findsOneWidget);

    gateway.complete!();
    await tester.pump();
    expect(find.text('Read Text Again'), findsOneWidget);
    expect(find.text('Play Description'), findsOneWidget);
  });

  testWidgets('fits large text on a small phone', (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await pumpResults(tester, successJson(), textScale: 2.5);
    expect(tester.takeException(), isNull);
  });
}
