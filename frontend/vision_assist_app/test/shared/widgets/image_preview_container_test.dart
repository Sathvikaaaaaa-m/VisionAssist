import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:vision_assist_app/core/theme/app_theme.dart';
import 'package:vision_assist_app/shared/widgets/app_scaffold.dart';
import 'package:vision_assist_app/shared/widgets/image_preview_container.dart';

// Minimal valid 1x1 transparent PNG.
final Uint8List _validPngBytes = Uint8List.fromList(<int>[
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, // PNG signature
  0x00, 0x00, 0x00, 0x0D, 0x49, 0x48, 0x44, 0x52, // IHDR length & type
  0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01, // 1x1
  0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, 0x89, // RGBA, CRC
  0x00, 0x00, 0x00, 0x0A, 0x49, 0x44, 0x41, 0x54, // IDAT length & type
  0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00, 0x05, 0x00, 0x01, // compressed data
  0x0D, 0x0A, 0x2D, 0xB4, // IDAT CRC
  0x00, 0x00, 0x00, 0x00, 0x49, 0x45, 0x4E, 0x44, // IEND length & type
  0xAE, 0x42, 0x60, 0x82, // IEND CRC
]);

void main() {
  group('ImagePreviewContainer', () {
    testWidgets(
      'renders default placeholder with accessible label when imagePath is null',
      (WidgetTester tester) async {
        final semanticsHandle = tester.ensureSemantics();
        try {
          await tester.pumpWidget(
            MaterialApp(
              theme: AppTheme.lightTheme,
              home: const Scaffold(
                body: ImagePreviewContainer(
                  placeholderText: 'Capture or choose an image to preview',
                ),
              ),
            ),
          );

          expect(
            find.text('Capture or choose an image to preview'),
            findsOneWidget,
          );
          expect(find.byIcon(Icons.image_outlined), findsOneWidget);
          expect(find.byType(Image), findsNothing);

          final semantics = tester.getSemantics(
            find.bySemanticsLabel('Capture or choose an image to preview'),
          );
          expect(semantics.label, 'Capture or choose an image to preview');
        } finally {
          semanticsHandle.dispose();
        }
      },
    );

    testWidgets('renders placeholder when imagePath is blank or custom', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const Scaffold(
            body: ImagePreviewContainer(
              imagePath: '   ',
              placeholder: Center(child: Text('Custom Placeholder')),
            ),
          ),
        ),
      );

      expect(find.text('Custom Placeholder'), findsOneWidget);
      expect(find.byType(Image), findsNothing);
    });

    testWidgets(
      'renders graceful error fallback when loading a nonexistent file path',
      (WidgetTester tester) async {
        final semanticsHandle = tester.ensureSemantics();
        try {
          final missingPath =
              '${Directory.systemTemp.path}${Platform.pathSeparator}'
              'vision_assist_missing_${DateTime.now().microsecondsSinceEpoch}.jpg';

          await tester.runAsync(() async {
            await tester.pumpWidget(
              MaterialApp(
                theme: AppTheme.lightTheme,
                home: Scaffold(
                  body: ImagePreviewContainer(
                    imagePath: missingPath,
                    semanticLabel: 'Captured street photo',
                    errorText: 'Could not load selected image',
                  ),
                ),
              ),
            );
            await Future<void>.delayed(const Duration(milliseconds: 50));
          });
          await tester.pump();

          expect(find.byIcon(Icons.broken_image_outlined), findsOneWidget);
          expect(find.text('Could not load selected image'), findsOneWidget);

          final semantics = tester.getSemantics(
            find.bySemanticsLabel('Could not load selected image'),
          );
          expect(semantics.label, 'Could not load selected image');
          expect(semantics.flagsCollection.isImage, isFalse);
        } finally {
          semanticsHandle.dispose();
        }
      },
    );

    testWidgets(
      'renders local image file with BoxFit.contain and semantic image label',
      (WidgetTester tester) async {
        final semanticsHandle = tester.ensureSemantics();
        final tempDir = Directory.systemTemp.createTempSync(
          'vision_assist_preview_test_',
        );
        final imageFile = File(
          '${tempDir.path}${Platform.pathSeparator}sample.png',
        )..writeAsBytesSync(_validPngBytes);
        addTearDown(() {
          if (tempDir.existsSync()) {
            tempDir.deleteSync(recursive: true);
          }
        });

        try {
          await tester.runAsync(() async {
            await tester.pumpWidget(
              MaterialApp(
                theme: AppTheme.lightTheme,
                home: Scaffold(
                  body: ImagePreviewContainer(
                    imagePath: imageFile.path,
                    semanticLabel: 'Captured crosswalk photo',
                  ),
                ),
              ),
            );
            // Allow FileImage async decode to complete inside runAsync.
            await Future<void>.delayed(const Duration(milliseconds: 50));
          });
          await tester.pump();

          final imageWidget = tester.widget<Image>(find.byType(Image));
          expect(imageWidget.fit, BoxFit.contain);
          expect(find.byIcon(Icons.broken_image_outlined), findsNothing);

          final semantics = tester.getSemantics(
            find.bySemanticsLabel('Captured crosswalk photo'),
          );
          expect(semantics.flagsCollection.isImage, isTrue);
          expect(semantics.label, 'Captured crosswalk photo');
        } finally {
          semanticsHandle.dispose();
        }
      },
    );

    testWidgets(
      'renders cleanly in dark theme, AppScaffold, and 2.5x text scaling',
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
              child: AppScaffold(
                title: 'Image Preview',
                body: ImagePreviewContainer(
                  placeholderText: 'Select or capture an image to preview before starting scene analysis.',
                ),
              ),
            ),
          ),
        );

        expect(tester.takeException(), isNull);
        expect(find.byType(AspectRatio), findsOneWidget);
        expect(
          find.text(
            'Select or capture an image to preview before starting scene analysis.',
          ),
          findsOneWidget,
        );
      },
    );
  });
}
