import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:vision_assist_app/app/router.dart';
import 'package:vision_assist_app/core/constants/app_spacing.dart';
import 'package:vision_assist_app/core/theme/app_theme.dart';
import 'package:vision_assist_app/features/analysis/analysis_results_screen.dart';
import 'package:vision_assist_app/features/analysis/providers/speech_controller.dart';
import 'package:vision_assist_app/features/history/domain/analysis_history_entry.dart';
import 'package:vision_assist_app/features/history/history_screen.dart';
import 'package:vision_assist_app/features/history/providers/analysis_history_providers.dart';
import 'package:vision_assist_app/features/settings/providers/settings_providers.dart';
import 'package:vision_assist_app/shared/models/image_input.dart';
import 'package:vision_assist_app/shared/widgets/empty_state_view.dart';
import 'package:vision_assist_app/shared/widgets/image_preview_container.dart';

import '../analysis/analysis_fixtures.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late SharedPreferences prefs;
  late FakeSpeechGateway speechGateway;

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    prefs = await SharedPreferences.getInstance();
    speechGateway = FakeSpeechGateway();
  });

  Future<ProviderContainer> pumpHistory(
    WidgetTester tester, {
    List<AnalysisHistoryEntry> seedEntries = const [],
    ValueChanged<AnalysisHistoryEntry>? onOpenEntry,
    VoidCallback? onStartNewAnalysis,
    double textScale = 1.0,
    ThemeData? theme,
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          speechGatewayProvider.overrideWithValue(speechGateway),
        ],
        child: MaterialApp(
          theme: theme ?? AppTheme.lightTheme,
          home: HistoryScreen(
            onOpenEntry: onOpenEntry ?? (_) {},
            onStartNewAnalysis: onStartNewAnalysis ?? () {},
          ),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(textScale)),
            child: child!,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final container = ProviderScope.containerOf(
      tester.element(find.byType(HistoryScreen)),
    );
    for (final entry in seedEntries.reversed) {
      await container
          .read(analysisHistoryProvider.notifier)
          .recordAnalysis(
            image: ImageInput(
              filePath: entry.imagePath ?? '',
              fileName: 'sample.jpg',
              source: entry.source,
            ),
            response: entry.response,
            createdAt: entry.createdAt,
          );
    }
    await tester.pumpAndSettle();
    return container;
  }

  AnalysisHistoryEntry sampleEntry({
    ImageSourceType source = ImageSourceType.camera,
    String? imagePath = '/nonexistent/deleted_capture.jpg',
  }) {
    return AnalysisHistoryEntry(
      id: 'seed-${source.name}',
      createdAt: DateTime.utc(2026, 12, 20, 9, 15),
      source: source,
      imagePath: imagePath,
      response: parse(successJson()),
    );
  }

  testWidgets('renders EmptyStateView when history is empty and handles CTA', (
    WidgetTester tester,
  ) async {
    var startedNew = 0;
    await pumpHistory(tester, onStartNewAnalysis: () => startedNew++);

    expect(find.byType(EmptyStateView), findsOneWidget);
    expect(find.text('No saved analyses yet'), findsOneWidget);
    await tester.tap(find.text('Start an Analysis'));
    await tester.pumpAndSettle();
    expect(startedNew, 1);
  });

  testWidgets(
    'supports viewing entry on /analysis with missing image fallback, TTS playback, delete, and clear all confirmation',
    (WidgetTester tester) async {
      final router = createAppRouter();
      addTearDown(router.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            speechGatewayProvider.overrideWithValue(speechGateway),
          ],
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.pumpAndSettle();

      final container = ProviderScope.containerOf(
        tester.element(find.byType(MaterialApp)),
      );
      await container
          .read(analysisHistoryProvider.notifier)
          .recordAnalysis(
            image: const ImageInput(
              filePath: '/nonexistent/deleted_capture.jpg',
              fileName: 'deleted_capture.jpg',
              source: ImageSourceType.camera,
            ),
            response: parse(successJson()),
          );
      await container
          .read(analysisHistoryProvider.notifier)
          .recordAnalysis(
            image: const ImageInput(
              filePath: '/nonexistent/gallery_photo.jpg',
              fileName: 'gallery_photo.jpg',
              source: ImageSourceType.gallery,
            ),
            response: parse(successJson()),
          );
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Analysis History'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Analysis History'));
      await tester.pumpAndSettle();
      expect(find.byType(HistoryScreen), findsOneWidget);
      expect(find.text('Showing 2 saved analyses.'), findsOneWidget);

      // Open the first saved entry on standalone /analysis route.
      await tester.tap(find.text('View Results').first);
      await tester.pumpAndSettle();
      expect(router.state.uri.toString(), AppRoutes.analysis);
      expect(find.byType(AnalysisResultsScreen), findsOneWidget);

      // Missing local file falls back cleanly in ImagePreviewContainer.
      await tester.ensureVisible(find.byType(ImagePreviewContainer));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pumpAndSettle();
      expect(
        find.text('Saved image file is no longer available on this device.'),
        findsOneWidget,
      );

      // TTS Play Description and Read Text controls work cleanly.
      await tester.ensureVisible(find.text('Play Description'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Play Description'));
      await tester.pump();
      expect(speechGateway.calls.last, startsWith('speak: An electric'));
      speechGateway.complete!();
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Read Text'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Read Text'));
      await tester.pump();
      expect(speechGateway.calls.last, 'speak: EMT.');

      // Return to History via Back to History button.
      await tester.ensureVisible(find.text('Back to History'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Back to History'));
      await tester.pumpAndSettle();
      expect(find.byType(HistoryScreen), findsOneWidget);

      // Delete one item.
      await tester.ensureVisible(find.text('Delete').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete').first);
      await tester.pumpAndSettle();
      expect(find.text('Showing 1 saved analysis.'), findsOneWidget);

      // Clear All History confirmation dialog: Cancel preserves, Clear All clears.
      await tester.ensureVisible(find.text('Clear All History'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Clear All History'));
      await tester.pumpAndSettle();
      expect(find.text('Clear all history?'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.text('Showing 1 saved analysis.'), findsOneWidget);

      await tester.ensureVisible(find.text('Clear All History'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Clear All History'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Clear All'));
      await tester.pumpAndSettle();
      expect(find.byType(EmptyStateView), findsOneWidget);
    },
  );

  testWidgets(
    'exposes semantic headings, 48dp buttons, and renders cleanly at 2.5x text scale',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final semanticsHandle = tester.ensureSemantics();
      try {
        await pumpHistory(
          tester,
          seedEntries: [sampleEntry()],
          textScale: 2.5,
          theme: AppTheme.darkTheme,
        );
        expect(tester.takeException(), isNull);

        final header = tester.getSemantics(find.text('Camera'));
        expect(header.flagsCollection.isHeader, isTrue);

        final viewButtonSize = tester.getSize(
          find.widgetWithText(FilledButton, 'View Results'),
        );
        expect(
          viewButtonSize.height,
          greaterThanOrEqualTo(AppSpacing.minTouchTargetSize),
        );

        final deleteButtonSize = tester.getSize(
          find.widgetWithText(OutlinedButton, 'Delete'),
        );
        expect(
          deleteButtonSize.height,
          greaterThanOrEqualTo(AppSpacing.minTouchTargetSize),
        );
      } finally {
        semanticsHandle.dispose();
      }
    },
  );
}
