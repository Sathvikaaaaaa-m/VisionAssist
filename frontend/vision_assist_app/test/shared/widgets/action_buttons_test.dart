import 'dart:ui' show Tristate;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:vision_assist_app/core/constants/app_spacing.dart';
import 'package:vision_assist_app/core/theme/app_theme.dart';
import 'package:vision_assist_app/shared/widgets/primary_action_button.dart';
import 'package:vision_assist_app/shared/widgets/secondary_action_button.dart';

void main() {
  group('PrimaryActionButton', () {
    testWidgets('invokes onPressed, renders icon, and meets 48dp min height', (
      WidgetTester tester,
    ) async {
      var taps = 0;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: PrimaryActionButton(
              label: 'Start Camera Analysis',
              icon: Icons.camera_alt_outlined,
              onPressed: () => taps++,
            ),
          ),
        ),
      );

      expect(find.byType(FilledButton), findsOneWidget);
      expect(find.text('Start Camera Analysis'), findsOneWidget);
      expect(find.byIcon(Icons.camera_alt_outlined), findsOneWidget);

      final size = tester.getSize(find.byType(PrimaryActionButton));
      expect(size.height, greaterThanOrEqualTo(AppSpacing.minTouchTargetSize));

      await tester.tap(find.byType(PrimaryActionButton));
      expect(taps, 1);
    });

    testWidgets('is disabled when onPressed is null', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const Scaffold(
            body: PrimaryActionButton(
              label: 'Unavailable Action',
              onPressed: null,
            ),
          ),
        ),
      );

      final button = tester.widget<FilledButton>(find.byType(FilledButton));
      expect(button.onPressed, isNull);
    });

    testWidgets(
      'loading state disables taps, shows indicator, and updates semantics',
      (WidgetTester tester) async {
        final semanticsHandle = tester.ensureSemantics();
        var taps = 0;
        try {
          await tester.pumpWidget(
            MaterialApp(
              theme: AppTheme.lightTheme,
              home: Scaffold(
                body: PrimaryActionButton(
                  label: 'Analyze Scene',
                  icon: Icons.visibility_outlined,
                  isLoading: true,
                  onPressed: () => taps++,
                ),
              ),
            ),
          );

          expect(find.byType(CircularProgressIndicator), findsOneWidget);
          expect(find.byIcon(Icons.visibility_outlined), findsNothing);

          final button = tester.widget<FilledButton>(find.byType(FilledButton));
          expect(button.onPressed, isNull);

          await tester.tap(find.byType(PrimaryActionButton));
          expect(taps, 0);

          final semantics = tester.getSemantics(
            find.byType(PrimaryActionButton),
          );
          expect(semantics.flagsCollection.isButton, isTrue);
          expect(semantics.flagsCollection.isEnabled, Tristate.isFalse);
          expect(semantics.label, 'Analyze Scene, loading');
        } finally {
          semanticsHandle.dispose();
        }
      },
    );

    testWidgets(
      'exposes custom semanticLabel, hint, and button traits when enabled',
      (WidgetTester tester) async {
        final semanticsHandle = tester.ensureSemantics();
        try {
          await tester.pumpWidget(
            MaterialApp(
              theme: AppTheme.lightTheme,
              home: Scaffold(
                body: PrimaryActionButton(
                  label: 'Capture',
                  semanticLabel: 'Capture photo for analysis',
                  semanticHint: 'Double tap to take a picture',
                  onPressed: () {},
                ),
              ),
            ),
          );

          final semantics = tester.getSemantics(
            find.byType(PrimaryActionButton),
          );
          expect(semantics.flagsCollection.isButton, isTrue);
          expect(semantics.flagsCollection.isEnabled, Tristate.isTrue);
          expect(semantics.label, 'Capture photo for analysis');
          expect(semantics.hint, 'Double tap to take a picture');
        } finally {
          semanticsHandle.dispose();
        }
      },
    );
  });

  group('SecondaryActionButton', () {
    testWidgets(
      'invokes onPressed, renders OutlinedButton, and meets 48dp min height',
      (WidgetTester tester) async {
        var taps = 0;

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.darkTheme,
            home: Scaffold(
              body: SecondaryActionButton(
                label: 'Choose from Gallery',
                icon: Icons.photo_library_outlined,
                onPressed: () => taps++,
              ),
            ),
          ),
        );

        expect(find.byType(OutlinedButton), findsOneWidget);
        expect(find.text('Choose from Gallery'), findsOneWidget);
        expect(find.byIcon(Icons.photo_library_outlined), findsOneWidget);

        final size = tester.getSize(find.byType(SecondaryActionButton));
        expect(
          size.height,
          greaterThanOrEqualTo(AppSpacing.minTouchTargetSize),
        );

        await tester.tap(find.byType(SecondaryActionButton));
        expect(taps, 1);
      },
    );

    testWidgets(
      'disables OutlinedButton when onPressed is null or isLoading is true',
      (WidgetTester tester) async {
        final semanticsHandle = tester.ensureSemantics();
        var taps = 0;
        try {
          await tester.pumpWidget(
            MaterialApp(
              theme: AppTheme.lightTheme,
              home: Scaffold(
                body: Column(
                  children: [
                    const SecondaryActionButton(
                      label: 'Disabled Secondary',
                      onPressed: null,
                    ),
                    SecondaryActionButton(
                      label: 'Loading Secondary',
                      isLoading: true,
                      onPressed: () => taps++,
                    ),
                  ],
                ),
              ),
            ),
          );

          final buttons = tester
              .widgetList<OutlinedButton>(find.byType(OutlinedButton))
              .toList();
          expect(buttons[0].onPressed, isNull);
          expect(buttons[1].onPressed, isNull);
          expect(find.byType(CircularProgressIndicator), findsOneWidget);

          await tester.tap(find.text('Loading Secondary'));
          expect(taps, 0);

          final semantics = tester.getSemantics(
            find.widgetWithText(SecondaryActionButton, 'Loading Secondary'),
          );
          expect(semantics.flagsCollection.isButton, isTrue);
          expect(semantics.flagsCollection.isEnabled, Tristate.isFalse);
          expect(semantics.label, 'Loading Secondary, loading');
        } finally {
          semanticsHandle.dispose();
        }
      },
    );
  });
}
