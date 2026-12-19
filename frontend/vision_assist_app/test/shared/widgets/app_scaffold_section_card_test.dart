import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:vision_assist_app/core/constants/app_spacing.dart';
import 'package:vision_assist_app/core/theme/app_theme.dart';
import 'package:vision_assist_app/shared/widgets/app_scaffold.dart';
import 'package:vision_assist_app/shared/widgets/app_section_card.dart';

void main() {
  group('AppScaffold', () {
    testWidgets('renders title, actions, SafeArea, and scrollable body', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: AppScaffold(
            title: 'Scene Analysis',
            actions: [
              IconButton(
                onPressed: () {},
                icon: const Icon(Icons.settings_outlined),
                tooltip: 'Settings',
              ),
            ],
            body: const Text('Body content'),
          ),
        ),
      );

      expect(find.byType(AppBar), findsOneWidget);
      expect(find.text('Scene Analysis'), findsOneWidget);
      expect(find.byIcon(Icons.settings_outlined), findsOneWidget);
      expect(find.byType(SafeArea), findsWidgets);
      expect(find.byType(SingleChildScrollView), findsOneWidget);
      expect(find.text('Body content'), findsOneWidget);
    });

    testWidgets(
      'supports omitting AppBar and using fixed non-scrollable body',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: const AppScaffold(
              scrollable: false,
              body: Column(
                children: [
                  Text('Top'),
                  Expanded(child: Center(child: Text('Camera Preview Area'))),
                ],
              ),
            ),
          ),
        );

        expect(find.byType(AppBar), findsNothing);
        expect(find.byType(SingleChildScrollView), findsNothing);
        expect(find.byType(SafeArea), findsOneWidget);
        expect(find.text('Camera Preview Area'), findsOneWidget);
      },
    );

    testWidgets(
      'constrains content width to AppSpacing.maxContentWidth on tablet',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1024, 768);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: const AppScaffold(
              title: 'Tablet Layout',
              body: SizedBox(key: Key('inner-body'), height: 100),
            ),
          ),
        );

        final size = tester.getSize(find.byKey(const Key('inner-body')));
        expect(size.width, AppSpacing.maxContentWidth);
      },
    );

    testWidgets(
      'remains stable without overflow under large textScaler on phone width',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(360, 640);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: MediaQuery(
              data: const MediaQueryData(
                size: Size(360, 640),
                textScaler: TextScaler.linear(2.5),
              ),
              child: AppScaffold(
                title: 'Accessibility Check',
                body: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AppSectionCard(
                      title: 'Detected Objects With Very Long Wrapping Heading',
                      subtitle: 'Large system font scaling should wrap cleanly without overflowing horizontally.',
                      icon: Icons.visibility_outlined,
                      child: Text(
                        'Multiple descriptive lines inside the section card should scroll cleanly at 2.5x scale.',
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );

        expect(tester.takeException(), isNull);
        expect(
          find.text('Detected Objects With Very Long Wrapping Heading'),
          findsOneWidget,
        );
      },
    );
  });

  group('AppSectionCard', () {
    testWidgets('exposes semantic header flag on section title', (
      WidgetTester tester,
    ) async {
      final semanticsHandle = tester.ensureSemantics();
      try {
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: const AppScaffold(
              body: AppSectionCard(
                title: 'Recognized Text',
                child: Text('EXIT'),
              ),
            ),
          ),
        );

        final semantics = tester.getSemantics(find.text('Recognized Text'));
        expect(semantics.flagsCollection.isHeader, isTrue);
        expect(semantics.label, 'Recognized Text');
        expect(find.text('EXIT'), findsOneWidget);
      } finally {
        semanticsHandle.dispose();
      }
    });

    testWidgets(
      'renders child cleanly when title and header props are omitted',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: const AppScaffold(
              body: AppSectionCard(child: Text('Content Only')),
            ),
          ),
        );

        expect(find.byType(Card), findsOneWidget);
        expect(find.text('Content Only'), findsOneWidget);
      },
    );
  });
}
