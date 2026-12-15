import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:vision_assist_app/core/theme/app_theme.dart';
import 'package:vision_assist_app/shared/widgets/app_scaffold.dart';
import 'package:vision_assist_app/shared/widgets/empty_state_view.dart';
import 'package:vision_assist_app/shared/widgets/error_state_view.dart';
import 'package:vision_assist_app/shared/widgets/primary_action_button.dart';

void main() {
  group('ErrorStateView', () {
    testWidgets(
      'renders title, message, icon, and retry button callback when onRetry is provided',
      (WidgetTester tester) async {
        var retryTaps = 0;

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              body: ErrorStateView(
                title: 'Connection Error',
                message: 'Could not reach the analysis service.',
                retryLabel: 'Retry Analysis',
                onRetry: () => retryTaps++,
              ),
            ),
          ),
        );

        expect(find.byIcon(Icons.error_outline), findsOneWidget);
        expect(find.text('Connection Error'), findsOneWidget);
        expect(
          find.text('Could not reach the analysis service.'),
          findsOneWidget,
        );
        expect(find.byType(PrimaryActionButton), findsOneWidget);
        expect(find.text('Retry Analysis'), findsOneWidget);

        await tester.tap(find.byType(PrimaryActionButton));
        await tester.pump();
        expect(retryTaps, 1);
      },
    );

    testWidgets('omits retry button when onRetry is null', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const Scaffold(
            body: ErrorStateView(
              message: 'Camera access was denied in system settings.',
            ),
          ),
        ),
      );

      expect(find.text('Something went wrong'), findsOneWidget);
      expect(
        find.text('Camera access was denied in system settings.'),
        findsOneWidget,
      );
      expect(find.byType(PrimaryActionButton), findsNothing);
    });

    testWidgets(
      'exposes liveRegion semantics without swallowing retry button',
      (WidgetTester tester) async {
        final semanticsHandle = tester.ensureSemantics();
        try {
          await tester.pumpWidget(
            MaterialApp(
              theme: AppTheme.lightTheme,
              home: Scaffold(
                body: ErrorStateView(
                  title: 'Analysis Failed',
                  message: 'Please check your connection and try again.',
                  onRetry: () {},
                ),
              ),
            ),
          );

          final messageSemantics = tester.getSemantics(
            find.text('Analysis Failed'),
          );
          expect(messageSemantics.flagsCollection.isLiveRegion, isTrue);
          expect(messageSemantics.label, contains('Analysis Failed'));
          expect(
            messageSemantics.label,
            contains('Please check your connection and try again.'),
          );

          final buttonSemantics = tester.getSemantics(
            find.byType(PrimaryActionButton),
          );
          expect(buttonSemantics.flagsCollection.isButton, isTrue);
          expect(buttonSemantics.flagsCollection.isLiveRegion, isFalse);
        } finally {
          semanticsHandle.dispose();
        }
      },
    );

    testWidgets('supports custom semanticLabel and disabling liveRegion', (
      WidgetTester tester,
    ) async {
      final semanticsHandle = tester.ensureSemantics();
      try {
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: const Scaffold(
              body: ErrorStateView(
                title: 'Server Busy',
                message: 'Try again shortly.',
                liveRegion: false,
                semanticLabel: 'Error: Server is currently busy.',
              ),
            ),
          ),
        );

        final semantics = tester.getSemantics(
          find.bySemanticsLabel('Error: Server is currently busy.'),
        );
        expect(semantics.flagsCollection.isLiveRegion, isFalse);
        expect(semantics.label, 'Error: Server is currently busy.');
      } finally {
        semanticsHandle.dispose();
      }
    });

    testWidgets(
      'renders cleanly in dark theme, AppScaffold, and 2.5x text scaling',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(360, 640);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.darkTheme,
            home: MediaQuery(
              data: const MediaQueryData(
                size: Size(360, 640),
                textScaler: TextScaler.linear(2.5),
              ),
              child: AppScaffold(
                title: 'Error Check',
                body: ErrorStateView(
                  title: 'Unable to Complete Request',
                  message: 'The backend took too long to respond on the local network.',
                  onRetry: () {},
                ),
              ),
            ),
          ),
        );

        expect(tester.takeException(), isNull);
        expect(find.text('Unable to Complete Request'), findsOneWidget);
        expect(find.byType(PrimaryActionButton), findsOneWidget);
      },
    );
  });

  group('EmptyStateView', () {
    testWidgets(
      'renders title, description, icon, and primary action button callback',
      (WidgetTester tester) async {
        var actionTaps = 0;

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              body: EmptyStateView(
                title: 'No Objects Detected',
                description: 'Move closer or adjust lighting and scan again.',
                icon: Icons.search_off_outlined,
                actionLabel: 'Scan Again',
                actionIcon: Icons.camera_alt_outlined,
                onAction: () => actionTaps++,
              ),
            ),
          ),
        );

        expect(find.byIcon(Icons.search_off_outlined), findsOneWidget);
        expect(find.text('No Objects Detected'), findsOneWidget);
        expect(
          find.text('Move closer or adjust lighting and scan again.'),
          findsOneWidget,
        );
        expect(find.byType(PrimaryActionButton), findsOneWidget);
        expect(find.text('Scan Again'), findsOneWidget);

        await tester.tap(find.byType(PrimaryActionButton));
        await tester.pump();
        expect(actionTaps, 1);
      },
    );

    testWidgets(
      'omits action button and blank description when optional params are absent',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: const Scaffold(
              body: EmptyStateView(
                title: 'No Recent Captures',
                description: ' ',
              ),
            ),
          ),
        );

        expect(find.byIcon(Icons.inbox_outlined), findsOneWidget);
        expect(find.text('No Recent Captures'), findsOneWidget);
        expect(find.text(' '), findsNothing);
        expect(find.byType(PrimaryActionButton), findsNothing);
      },
    );

    testWidgets(
      'keeps liveRegion false by default and renders cleanly in dark theme',
      (WidgetTester tester) async {
        final semanticsHandle = tester.ensureSemantics();
        try {
          await tester.pumpWidget(
            MaterialApp(
              theme: AppTheme.darkTheme,
              home: const Scaffold(
                body: EmptyStateView(
                  title: 'No Recognized Text',
                  description: 'No readable text was found in this frame.',
                ),
              ),
            ),
          );

          final semantics = tester.getSemantics(
            find.text('No Recognized Text'),
          );
          expect(semantics.flagsCollection.isLiveRegion, isFalse);
          expect(semantics.label, contains('No Recognized Text'));
          expect(
            semantics.label,
            contains('No readable text was found in this frame.'),
          );
        } finally {
          semanticsHandle.dispose();
        }
      },
    );
  });
}
