import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:vision_assist_app/shared/widgets/loading_state_view.dart';

void main() {
  Future<void> pumpView(
    WidgetTester tester,
    LoadingStateView view, {
    Brightness brightness = Brightness.light,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(useMaterial3: true, brightness: brightness),
        home: Scaffold(body: view),
      ),
    );
  }

  testWidgets('renders default message and progress indicator', (tester) async {
    await pumpView(tester, const LoadingStateView());

    expect(find.text('Loading...'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('renders custom message and optional detail', (tester) async {
    await pumpView(
      tester,
      const LoadingStateView(
        message: 'Analyzing image...',
        detail: 'Please wait.',
      ),
    );

    expect(find.text('Analyzing image...'), findsOneWidget);
    expect(find.text('Please wait.'), findsOneWidget);
  });

  testWidgets('exposes live region semantics for status message', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();

    try {
      await pumpView(
        tester,
        const LoadingStateView(message: 'Preparing image...'),
      );

      final liveRegion = find.ancestor(
        of: find.text('Preparing image...'),
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is Semantics && widget.properties.liveRegion == true,
        ),
      );

      expect(liveRegion, findsOneWidget);
      expect(find.bySemanticsLabel('Preparing image...'), findsOneWidget);
    } finally {
      handle.dispose();
    }
  });

  testWidgets('progress indicator has an accessible label', (tester) async {
    await pumpView(tester, const LoadingStateView());

    final indicator = tester.widget<CircularProgressIndicator>(
      find.byType(CircularProgressIndicator),
    );

    expect(indicator.semanticsLabel, 'Loading');
  });

  for (final brightness in Brightness.values) {
    testWidgets('renders correctly in ${brightness.name} theme', (
      tester,
    ) async {
      await pumpView(
        tester,
        const LoadingStateView(detail: 'Please wait.'),
        brightness: brightness,
      );

      expect(find.text('Loading...'), findsOneWidget);
      expect(find.text('Please wait.'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
