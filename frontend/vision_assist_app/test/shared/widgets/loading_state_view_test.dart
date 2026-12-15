import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:vision_assist_app/core/theme/app_theme.dart';
import 'package:vision_assist_app/shared/widgets/app_scaffold.dart';
import 'package:vision_assist_app/shared/widgets/app_section_card.dart';
import 'package:vision_assist_app/shared/widgets/loading_state_view.dart';

void main() {
  group('LoadingStateView', () {
    testWidgets(
      'renders default message and progress indicator without detail',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: const Scaffold(body: LoadingStateView()),
          ),
        );

        expect(find.byType(CircularProgressIndicator), findsOneWidget);
        expect(find.text('Loading...'), findsOneWidget);
      },
    );

    testWidgets('renders custom message and optional detail text', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const Scaffold(
            body: LoadingStateView(
              message: 'Analyzing scene...',
              detail: 'Detecting objects, text, and relative depth.',
            ),
          ),
        ),
      );

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text('Analyzing scene...'), findsOneWidget);
      expect(
        find.text('Detecting objects, text, and relative depth.'),
        findsOneWidget,
      );
    });

    testWidgets('omits empty or whitespace-only detail text', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const Scaffold(
            body: LoadingStateView(
              message: 'Preparing image...',
              detail: '   ',
            ),
          ),
        ),
      );

      expect(find.text('Preparing image...'), findsOneWidget);
      expect(find.text('   '), findsNothing);
    });

    testWidgets('exposes liveRegion semantics on status text', (
      WidgetTester tester,
    ) async {
      final semanticsHandle = tester.ensureSemantics();
      try {
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: const Scaffold(
              body: LoadingStateView(
                message: 'Analyzing scene...',
                detail: 'Please wait.',
              ),
            ),
          ),
        );

        final semantics = tester.getSemantics(find.text('Analyzing scene...'));
        expect(semantics.flagsCollection.isLiveRegion, isTrue);
        expect(semantics.label, contains('Analyzing scene...'));
        expect(semantics.label, contains('Please wait.'));
      } finally {
        semanticsHandle.dispose();
      }
    });

    testWidgets(
      'uses custom semanticLabel without duplicating visible text in live region',
      (WidgetTester tester) async {
        final semanticsHandle = tester.ensureSemantics();
        try {
          await tester.pumpWidget(
            MaterialApp(
              theme: AppTheme.lightTheme,
              home: const Scaffold(
                body: LoadingStateView(
                  message: 'Analyzing...',
                  detail: 'Step 2 of 3',
                  semanticLabel: 'Analyzing scene, step 2 of 3',
                ),
              ),
            ),
          );

          final semantics = tester.getSemantics(
            find.bySemanticsLabel('Analyzing scene, step 2 of 3'),
          );
          expect(semantics.flagsCollection.isLiveRegion, isTrue);
          expect(semantics.label, 'Analyzing scene, step 2 of 3');
        } finally {
          semanticsHandle.dispose();
        }
      },
    );

    testWidgets('renders cleanly in dark theme and under large text scaling', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: const MediaQuery(
            data: MediaQueryData(
              size: Size(360, 640),
              textScaler: TextScaler.linear(2.5),
            ),
            child: Scaffold(
              body: LoadingStateView(
                message: 'Analyzing a Very Detailed Scene Description',
                detail: 'Checking nearby objects, recognized signs, and depth context.',
              ),
            ),
          ),
        ),
      );

      expect(tester.takeException(), isNull);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(
        find.text('Analyzing a Very Detailed Scene Description'),
        findsOneWidget,
      );
    });

    testWidgets('renders cleanly inside AppScaffold and AppSectionCard', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const AppScaffold(
            title: 'Scene Analysis',
            body: AppSectionCard(
              title: 'Progress',
              child: LoadingStateView(
                message: 'Preparing image...',
                detail: 'Validating size and dimensions.',
              ),
            ),
          ),
        ),
      );

      expect(tester.takeException(), isNull);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text('Preparing image...'), findsOneWidget);
    });
  });
}
