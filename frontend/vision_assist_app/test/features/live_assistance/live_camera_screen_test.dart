import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:vision_assist_app/app/router.dart';
import 'package:vision_assist_app/core/constants/app_spacing.dart';
import 'package:vision_assist_app/core/theme/app_theme.dart';
import 'package:vision_assist_app/features/home/home_screen.dart';
import 'package:vision_assist_app/features/image_acquisition/data/camera_gateway.dart';
import 'package:vision_assist_app/features/image_acquisition/providers/image_acquisition_providers.dart';
import 'package:vision_assist_app/features/live_assistance/live_camera_screen.dart';
import 'package:vision_assist_app/shared/widgets/error_state_view.dart';
import 'package:vision_assist_app/shared/widgets/secondary_action_button.dart';

import '../image_acquisition/fakes.dart';

void main() {
  late FakeCameraGateway camera;

  setUp(() {
    camera = FakeCameraGateway();
  });

  Future<void> pumpLiveScreen(
    WidgetTester tester, {
    VoidCallback? onExit,
    ThemeData? theme,
    double textScale = 1,
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [cameraGatewayProvider.overrideWithValue(camera)],
        child: MaterialApp(
          theme: theme ?? AppTheme.lightTheme,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(textScale)),
            child: child!,
          ),
          home: LiveCameraScreen(onExit: onExit ?? () {}),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('renders live camera preview and accessible disclaimer', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    try {
      await pumpLiveScreen(tester);

      expect(find.text('Live Assistance'), findsOneWidget);
      expect(find.byKey(const Key('camera-preview')), findsOneWidget);
      expect(find.textContaining('obstacle avoidance'), findsOneWidget);
      expect(find.text('Close Live Preview'), findsOneWidget);
      expect(
        find.bySemanticsLabel(RegExp('Live camera preview active')),
        findsOneWidget,
      );
      final closeSize = tester.getSize(find.byType(SecondaryActionButton));
      expect(
        closeSize.height,
        greaterThanOrEqualTo(AppSpacing.minTouchTargetSize),
      );
    } finally {
      handle.dispose();
    }
  });

  testWidgets('shows recoverable error when camera permission is denied', (
    tester,
  ) async {
    camera.access = CameraAccess.denied;
    await pumpLiveScreen(tester);

    expect(find.byType(ErrorStateView), findsOneWidget);
    expect(find.text('Camera access needed'), findsOneWidget);
    expect(find.text('Try Again'), findsOneWidget);

    camera.access = CameraAccess.granted;
    await tester.tap(find.text('Try Again'));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('camera-preview')), findsOneWidget);
  });

  testWidgets('offers Open Settings when camera permission is blocked', (
    tester,
  ) async {
    camera.access = CameraAccess.blocked;
    await pumpLiveScreen(tester);

    expect(find.text('Open Settings'), findsOneWidget);
    await tester.tap(find.text('Open Settings'));
    await tester.pumpAndSettle();

    expect(camera.settingsOpened, 1);
  });

  testWidgets('handles background pause and foreground resume', (tester) async {
    await pumpLiveScreen(tester);
    expect(camera.sessions, hasLength(1));
    expect(camera.sessions.single.disposeCount, 0);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump();
    expect(camera.sessions.single.disposeCount, 1);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(camera.sessions, hasLength(2));
    expect(find.byKey(const Key('camera-preview')), findsOneWidget);
  });

  testWidgets(
    'releases camera on exit and reinitializes on reopen via router',
    (tester) async {
      final router = createAppRouter();
      addTearDown(router.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [cameraGatewayProvider.overrideWithValue(camera)],
          child: MaterialApp.router(
            theme: AppTheme.lightTheme,
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();

      router.push(AppRoutes.liveAssistance);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('camera-preview')), findsOneWidget);
      expect(camera.sessions, hasLength(1));

      await tester.tap(find.text('Close Live Preview'));
      await tester.pumpAndSettle();
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(camera.sessions.single.disposeCount, 1);

      router.push(AppRoutes.liveAssistance);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('camera-preview')), findsOneWidget);
      expect(camera.sessions, hasLength(2));
      expect(camera.sessions.last.disposeCount, 0);
    },
  );

  testWidgets(
    'renders cleanly at 2.5x text scale and dark theme on small phone',
    (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await pumpLiveScreen(tester, theme: AppTheme.darkTheme, textScale: 2.5);
      expect(tester.takeException(), isNull);

      camera.openError = const CameraGatewayException('Camera disconnected.');
      await pumpLiveScreen(tester, theme: AppTheme.darkTheme, textScale: 2.5);
      expect(tester.takeException(), isNull);
    },
  );
}
