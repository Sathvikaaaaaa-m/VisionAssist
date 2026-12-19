import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:vision_assist_app/app/router.dart';
import 'package:vision_assist_app/features/history/history_screen.dart';
import 'package:vision_assist_app/features/home/home_screen.dart';
import 'package:vision_assist_app/features/image_acquisition/image_acquisition_screen.dart';
import 'package:vision_assist_app/features/image_acquisition/providers/image_acquisition_providers.dart';
import 'package:vision_assist_app/features/live_assistance/live_camera_screen.dart';
import 'package:vision_assist_app/features/settings/settings_screen.dart';

import '../features/image_acquisition/fakes.dart';

void main() {
  group('AppRoutes', () {
    const coreRoutes = <String>[
      AppRoutes.home,
      AppRoutes.onboarding,
      AppRoutes.camera,
      AppRoutes.liveAssistance,
      AppRoutes.gallery,
      AppRoutes.analysis,
      AppRoutes.history,
      AppRoutes.settings,
    ];

    test('exposes expected core route constants', () {
      expect(AppRoutes.home, '/');
      expect(AppRoutes.onboarding, '/onboarding');
      expect(AppRoutes.camera, '/camera');
      expect(AppRoutes.liveAssistance, '/live-assistance');
      expect(AppRoutes.gallery, '/gallery');
      expect(AppRoutes.analysis, '/analysis');
      expect(AppRoutes.history, '/history');
      expect(AppRoutes.settings, '/settings');
    });

    test(
      'all route constants are non-empty, lowercase, unique, and start with /',
      () {
        for (final route in coreRoutes) {
          expect(route, isNotEmpty);
          expect(route, startsWith('/'));
          expect(route, equals(route.toLowerCase()));
        }
        expect(coreRoutes.toSet().length, equals(coreRoutes.length));
      },
    );
  });

  testWidgets('createAppRouter starts at / and renders HomeScreen', (
    WidgetTester tester,
  ) async {
    final router = createAppRouter();
    addTearDown(router.dispose);

    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();

    expect(router.state.uri.toString(), AppRoutes.home);
    expect(find.byType(HomeScreen), findsOneWidget);
  });

  testWidgets(
    'navigates from HomeScreen to configured camera and gallery routes',
    (WidgetTester tester) async {
      final camera = FakeCameraGateway();
      final gallery = FakeGalleryGateway();
      final files = FakeImageFileService();
      final router = createAppRouter();
      addTearDown(router.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            cameraGatewayProvider.overrideWithValue(camera),
            galleryGatewayProvider.overrideWithValue(gallery),
            imageFileServiceProvider.overrideWithValue(files),
          ],
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.pumpAndSettle();

      // Tap Camera action -> navigates to /camera cleanly.
      await tester.tap(find.text('Start Camera Analysis'));
      await tester.pumpAndSettle();
      expect(router.state.uri.toString(), AppRoutes.camera);
      expect(find.byType(ImageAcquisitionScreen), findsOneWidget);

      // Return home safely, then tap Gallery -> navigates to /gallery cleanly.
      router.go(AppRoutes.home);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Choose from Gallery'));
      await tester.pumpAndSettle();
      expect(router.state.uri.toString(), AppRoutes.gallery);
      expect(find.byType(ImageAcquisitionScreen), findsOneWidget);
    },
  );

  testWidgets(
    'navigates from HomeScreen Settings button to /settings and renders SettingsScreen',
    (WidgetTester tester) async {
      final router = createAppRouter();
      addTearDown(router.dispose);

      await tester.pumpWidget(
        ProviderScope(child: MaterialApp.router(routerConfig: router)),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();

      expect(router.state.uri.toString(), AppRoutes.settings);
      expect(find.byType(SettingsScreen), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(router.state.uri.toString(), AppRoutes.home);
      expect(find.byType(HomeScreen), findsOneWidget);
    },
  );

  testWidgets('navigates to /live-assistance and renders LiveCameraScreen', (
    WidgetTester tester,
  ) async {
    final camera = FakeCameraGateway();
    final router = createAppRouter();
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [cameraGatewayProvider.overrideWithValue(camera)],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pumpAndSettle();

    router.push(AppRoutes.liveAssistance);
    await tester.pumpAndSettle();

    expect(router.state.uri.toString(), AppRoutes.liveAssistance);
    expect(find.byType(LiveCameraScreen), findsOneWidget);
    expect(camera.sessions, hasLength(1));
  });

  for (final route in ['/unknown', AppRoutes.onboarding]) {
    testWidgets('shows accessible fallback for $route', (tester) async {
      final router = createAppRouter();
      addTearDown(router.dispose);

      await tester.pumpWidget(
        ProviderScope(child: MaterialApp.router(routerConfig: router)),
      );
      await tester.pumpAndSettle();

      router.go(route);
      await tester.pumpAndSettle();

      expect(find.text('Page unavailable'), findsOneWidget);
      expect(
        find.byWidgetPredicate(
          (widget) =>
              widget is Semantics && widget.properties.liveRegion == true,
        ),
        findsWidgets,
      );

      await tester.tap(find.text('Return Home'));
      await tester.pumpAndSettle();

      expect(router.state.uri.toString(), AppRoutes.home);
      expect(find.byType(HomeScreen), findsOneWidget);
    });
  }

  for (final route in [
    AppRoutes.camera,
    AppRoutes.gallery,
    AppRoutes.liveAssistance,
  ]) {
    testWidgets('$route exits by popping or returning home', (tester) async {
      final router = createAppRouter();
      addTearDown(router.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            cameraGatewayProvider.overrideWithValue(FakeCameraGateway()),
            galleryGatewayProvider.overrideWithValue(FakeGalleryGateway()),
            imageFileServiceProvider.overrideWithValue(FakeImageFileService()),
          ],
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.pumpAndSettle();

      void exitScreen() {
        if (route == AppRoutes.liveAssistance) {
          tester
              .widget<LiveCameraScreen>(find.byType(LiveCameraScreen))
              .onExit();
        } else {
          tester
              .widget<ImageAcquisitionScreen>(
                find.byType(ImageAcquisitionScreen),
              )
              .onExit();
        }
      }

      const previous = '/?from=test';
      router.go(previous);
      await tester.pumpAndSettle();

      router.push(route);
      await tester.pumpAndSettle();
      expect(router.canPop(), isTrue);

      exitScreen();
      await tester.pumpAndSettle();
      expect(router.state.uri.toString(), previous);

      router.go(route);
      await tester.pumpAndSettle();
      expect(router.canPop(), isFalse);

      exitScreen();
      await tester.pumpAndSettle();
      expect(router.state.uri.toString(), AppRoutes.home);
    });
  }

  testWidgets(
    'navigates from HomeScreen to /history and handles /analysis without extra',
    (WidgetTester tester) async {
      final router = createAppRouter();
      addTearDown(router.dispose);

      await tester.pumpWidget(
        ProviderScope(child: MaterialApp.router(routerConfig: router)),
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Analysis History'));
      await tester.tap(find.text('Analysis History'));
      await tester.pumpAndSettle();
      expect(router.state.uri.toString(), AppRoutes.history);
      expect(find.byType(HistoryScreen), findsOneWidget);

      // Navigating directly to /analysis with no extra renders safe fallback.
      router.go(AppRoutes.analysis);
      await tester.pumpAndSettle();
      expect(find.text('Analysis unavailable'), findsOneWidget);
      await tester.tap(find.text('Return Home'));
      await tester.pumpAndSettle();
      expect(router.state.uri.toString(), AppRoutes.home);
    },
  );

  testWidgets(
    'navigates from HomeScreen to /history and handles /analysis without extra',
    (WidgetTester tester) async {
      final router = createAppRouter();
      addTearDown(router.dispose);

      await tester.pumpWidget(
        ProviderScope(child: MaterialApp.router(routerConfig: router)),
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Analysis History'));
      await tester.tap(find.text('Analysis History'));
      await tester.pumpAndSettle();
      expect(router.state.uri.toString(), AppRoutes.history);
      expect(find.byType(HistoryScreen), findsOneWidget);

      // Navigating directly to /analysis with no extra renders safe fallback.
      router.go(AppRoutes.analysis);
      await tester.pumpAndSettle();
      expect(find.text('Analysis unavailable'), findsOneWidget);
      await tester.tap(find.text('Return Home'));
      await tester.pumpAndSettle();
      expect(router.state.uri.toString(), AppRoutes.home);
    },
  );
}
