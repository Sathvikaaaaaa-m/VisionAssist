import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:vision_assist_app/core/constants/app_routes.dart';
import 'package:vision_assist_app/core/constants/app_spacing.dart';
import 'package:vision_assist_app/core/theme/app_theme.dart';
import 'package:vision_assist_app/features/home/home_screen.dart';
import 'package:vision_assist_app/shared/widgets/app_scaffold.dart';
import 'package:vision_assist_app/shared/widgets/app_section_card.dart';
import 'package:vision_assist_app/shared/widgets/primary_action_button.dart';
import 'package:vision_assist_app/shared/widgets/secondary_action_button.dart';

void main() {
  group('HomeScreen', () {
    testWidgets(
      'composes shared UI foundation widgets and renders all expected actions',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          MaterialApp(theme: AppTheme.lightTheme, home: const HomeScreen()),
        );

        expect(find.byType(AppScaffold), findsOneWidget);
        expect(find.byType(AppSectionCard), findsNWidgets(2));
        expect(find.byType(PrimaryActionButton), findsOneWidget);
        expect(find.byType(SecondaryActionButton), findsNWidgets(3));

        expect(find.text('VisionAssist'), findsOneWidget);
        expect(find.text('AI Visual Assistance'), findsOneWidget);
        expect(find.text('Analyze a Scene'), findsOneWidget);
        expect(find.text('Start Camera Analysis'), findsOneWidget);
        expect(find.text('Start Live Assistance'), findsOneWidget);
        expect(find.text('Choose from Gallery'), findsOneWidget);
        expect(find.text('Analysis History'), findsOneWidget);
        expect(find.byIcon(Icons.camera_alt_outlined), findsOneWidget);
        expect(find.byIcon(Icons.videocam_outlined), findsOneWidget);
        expect(find.byIcon(Icons.photo_library_outlined), findsOneWidget);
        expect(find.byIcon(Icons.history), findsOneWidget);
        expect(find.byIcon(Icons.settings_outlined), findsOneWidget);
        expect(find.byTooltip('Settings'), findsOneWidget);
      },
    );

    testWidgets(
      'meets minimum 48dp touch targets and exposes accessible semantics',
      (WidgetTester tester) async {
        final semanticsHandle = tester.ensureSemantics();
        try {
          await tester.pumpWidget(
            MaterialApp(theme: AppTheme.lightTheme, home: const HomeScreen()),
          );

          final cameraSize = tester.getSize(find.byType(PrimaryActionButton));
          final liveSize = tester.getSize(
            find.widgetWithText(SecondaryActionButton, 'Start Live Assistance'),
          );
          final gallerySize = tester.getSize(
            find.widgetWithText(SecondaryActionButton, 'Choose from Gallery'),
          );
          final settingsSize = tester.getSize(find.byTooltip('Settings'));

          expect(
            cameraSize.height,
            greaterThanOrEqualTo(AppSpacing.minTouchTargetSize),
          );
          expect(
            liveSize.height,
            greaterThanOrEqualTo(AppSpacing.minTouchTargetSize),
          );
          expect(
            gallerySize.height,
            greaterThanOrEqualTo(AppSpacing.minTouchTargetSize),
          );
          expect(
            settingsSize.width,
            greaterThanOrEqualTo(AppSpacing.minTouchTargetSize),
          );
          expect(
            settingsSize.height,
            greaterThanOrEqualTo(AppSpacing.minTouchTargetSize),
          );

          final cameraSemantics = tester.getSemantics(
            find.byType(PrimaryActionButton),
          );
          expect(cameraSemantics.flagsCollection.isButton, isTrue);
          expect(cameraSemantics.label, 'Start Camera Analysis');
          expect(
            cameraSemantics.hint,
            'Opens camera capture for scene analysis',
          );

          final liveSemantics = tester.getSemantics(
            find.widgetWithText(SecondaryActionButton, 'Start Live Assistance'),
          );
          expect(liveSemantics.flagsCollection.isButton, isTrue);
          expect(liveSemantics.label, 'Start Live Assistance');
          expect(liveSemantics.hint, 'Opens periodic live camera assistance');

          final gallerySemantics = tester.getSemantics(
            find.widgetWithText(SecondaryActionButton, 'Choose from Gallery'),
          );
          expect(gallerySemantics.flagsCollection.isButton, isTrue);
          expect(gallerySemantics.label, 'Choose from Gallery');
          expect(
            gallerySemantics.hint,
            'Select an existing image from your device',
          );

          final settingsSemantics = tester.getSemantics(
            find.byTooltip('Settings'),
          );
          expect(settingsSemantics.flagsCollection.isButton, isTrue);
          expect(settingsSemantics.label, 'Settings');
          expect(
            settingsSemantics.hint,
            'Opens application and speech settings',
          );

          final headerSemantics = tester.getSemantics(
            find.text('AI Visual Assistance'),
          );
          expect(headerSemantics.flagsCollection.isHeader, isTrue);
        } finally {
          semanticsHandle.dispose();
        }
      },
    );

    testWidgets(
      'handles Camera, Gallery, and Settings taps safely with placeholder feedback',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          MaterialApp(theme: AppTheme.lightTheme, home: const HomeScreen()),
        );

        await tester.tap(find.text('Start Camera Analysis'));
        await tester.pumpAndSettle();
        expect(
          find.text('Camera analysis will be available in a future update.'),
          findsOneWidget,
        );

        await tester.tap(find.text('Start Live Assistance'));
        await tester.pumpAndSettle();
        expect(
          find.text('Live assistance will be available in a future update.'),
          findsOneWidget,
        );

        ScaffoldMessenger.of(tester.element(find.byType(HomeScreen)))
            .removeCurrentSnackBar();
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('Choose from Gallery'));
        await tester.tap(find.text('Choose from Gallery'));
        await tester.pumpAndSettle();
        expect(
          find.text(
            'Gallery image selection will be available in a future update.',
          ),
          findsOneWidget,
        );

        await tester.tap(find.byTooltip('Settings'));
        await tester.pumpAndSettle();
        expect(
          find.text('Settings will be available in a future update.'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'invokes onNavigate with AppRoutes constants when callback is provided',
      (WidgetTester tester) async {
        final navigatedRoutes = <String>[];

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: HomeScreen(onNavigate: navigatedRoutes.add),
          ),
        );

        await tester.tap(find.text('Start Camera Analysis'));
        await tester.tap(find.text('Start Live Assistance'));
        await tester.tap(find.text('Choose from Gallery'));
        await tester.ensureVisible(find.text('Analysis History'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Analysis History'));
        await tester.ensureVisible(find.byTooltip('Settings'));
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Settings'));
        await tester.pump();

        expect(navigatedRoutes, <String>[
          AppRoutes.camera,
          AppRoutes.liveAssistance,
          AppRoutes.gallery,
          AppRoutes.history,
          AppRoutes.settings,
        ]);
      },
    );

    testWidgets(
      'shows placeholder feedback for routes that are not available',
      (WidgetTester tester) async {
        final navigatedRoutes = <String>[];

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: HomeScreen(
              onNavigate: navigatedRoutes.add,
              availableRoutes: const {AppRoutes.camera},
            ),
          ),
        );

        await tester.tap(find.text('Start Camera Analysis'));
        await tester.tap(find.byTooltip('Settings'));
        await tester.pumpAndSettle();

        expect(navigatedRoutes, <String>[AppRoutes.camera]);
        expect(
          find.text('Settings will be available in a future update.'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'renders cleanly in dark theme under 2.5x text scaling on phone width',
      (WidgetTester tester) async {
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
              child: HomeScreen(),
            ),
          ),
        );

        expect(tester.takeException(), isNull);
        expect(find.text('Start Camera Analysis'), findsOneWidget);
        expect(find.text('Start Live Assistance'), findsOneWidget);
        expect(find.text('Choose from Gallery'), findsOneWidget);
        expect(find.byTooltip('Settings'), findsOneWidget);
      },
    );
  });
}
