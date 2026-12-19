import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:vision_assist_app/core/constants/app_spacing.dart';
import 'package:vision_assist_app/core/theme/app_theme.dart';
import 'package:vision_assist_app/features/onboarding/onboarding_screen.dart';
import 'package:vision_assist_app/features/onboarding/onboarding_step.dart';
import 'package:vision_assist_app/features/settings/providers/settings_providers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late SharedPreferences prefs;

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    prefs = await SharedPreferences.getInstance();
  });

  Future<ProviderContainer> pumpOnboarding(
    WidgetTester tester, {
    bool isReplay = false,
    VoidCallback? onComplete,
    double textScale = 1.0,
    ThemeData? theme,
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        child: MaterialApp(
          theme: theme ?? AppTheme.lightTheme,
          home: OnboardingScreen(
            isReplay: isReplay,
            onComplete: onComplete ?? () {},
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
    return ProviderScope.containerOf(
      tester.element(find.byType(OnboardingScreen)),
    );
  }

  Future<void> scrollAndTap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  testWidgets('progresses through all 4 steps via buttons and Get Started', (
    WidgetTester tester,
  ) async {
    var completions = 0;
    final container = await pumpOnboarding(
      tester,
      onComplete: () => completions++,
    );

    expect(find.text('Step 1 of 4'), findsOneWidget);
    expect(find.text(visionAssistOnboardingSteps[0].title), findsOneWidget);
    expect(find.text('Back'), findsNothing);
    expect(find.text('Skip'), findsOneWidget);

    await scrollAndTap(tester, find.text('Next'));
    expect(find.text('Step 2 of 4'), findsOneWidget);
    expect(find.text(visionAssistOnboardingSteps[1].title), findsOneWidget);
    expect(find.text('Back'), findsOneWidget);

    await scrollAndTap(tester, find.text('Next'));
    expect(find.text('Step 3 of 4'), findsOneWidget);
    expect(find.text(visionAssistOnboardingSteps[2].title), findsOneWidget);
    expect(
      find.textContaining('does not measure real physical distance'),
      findsOneWidget,
    );

    // Back returns cleanly to step 2.
    await scrollAndTap(tester, find.text('Back'));
    expect(find.text('Step 2 of 4'), findsOneWidget);

    await scrollAndTap(tester, find.text('Next'));
    await scrollAndTap(tester, find.text('Next'));
    expect(find.text('Step 4 of 4'), findsOneWidget);
    expect(find.text(visionAssistOnboardingSteps[3].title), findsOneWidget);
    expect(find.text('Get Started'), findsOneWidget);

    await scrollAndTap(tester, find.text('Get Started'));
    expect(completions, 1);
    expect(container.read(hasCompletedOnboardingProvider), isTrue);
  });

  testWidgets('supports horizontal swipe navigation between steps', (
    WidgetTester tester,
  ) async {
    await pumpOnboarding(tester);

    expect(find.text('Step 1 of 4'), findsOneWidget);
    await tester.fling(
      find.text(visionAssistOnboardingSteps[0].title),
      const Offset(-300, 0),
      1000,
    );
    await tester.pumpAndSettle();
    expect(find.text('Step 2 of 4'), findsOneWidget);

    await tester.fling(
      find.text(visionAssistOnboardingSteps[1].title),
      const Offset(300, 0),
      1000,
    );
    await tester.pumpAndSettle();
    expect(find.text('Step 1 of 4'), findsOneWidget);
  });

  testWidgets(
    'Skip completes onboarding while preserving existing preferences',
    (WidgetTester tester) async {
      var completions = 0;
      final container = await pumpOnboarding(
        tester,
        onComplete: () => completions++,
      );
      await container
          .read(appSettingsProvider.notifier)
          .setThemeMode(ThemeMode.dark);
      await container.read(appSettingsProvider.notifier).setSpeechRate(0.75);
      await tester.pumpAndSettle();

      await scrollAndTap(tester, find.text('Skip'));
      expect(completions, 1);
      expect(container.read(hasCompletedOnboardingProvider), isTrue);
      expect(container.read(themeModeProvider), ThemeMode.dark);
      expect(container.read(appSettingsProvider).speechRate, 0.75);
    },
  );

  testWidgets(
    'replay mode shows Onboarding Guide, preserves settings, and finishes via Done',
    (WidgetTester tester) async {
      var completions = 0;
      final container = await pumpOnboarding(
        tester,
        isReplay: true,
        onComplete: () => completions++,
      );
      await container
          .read(appSettingsProvider.notifier)
          .setOnboardingCompleted(true);
      await container
          .read(appSettingsProvider.notifier)
          .setThemeMode(ThemeMode.light);
      await tester.pumpAndSettle();

      expect(find.text('Onboarding Guide'), findsOneWidget);
      expect(find.text('Close Guide'), findsOneWidget);

      await scrollAndTap(tester, find.text('Next'));
      await scrollAndTap(tester, find.text('Next'));
      await scrollAndTap(tester, find.text('Next'));
      expect(find.text('Done'), findsOneWidget);

      await scrollAndTap(tester, find.text('Done'));
      expect(completions, 1);
      expect(container.read(hasCompletedOnboardingProvider), isTrue);
      expect(container.read(themeModeProvider), ThemeMode.light);
    },
  );

  testWidgets(
    'exposes semantic headings, live progress, 48dp targets, and 2.5x scaling stability',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final semanticsHandle = tester.ensureSemantics();
      try {
        await pumpOnboarding(tester, textScale: 2.5, theme: AppTheme.darkTheme);
        expect(tester.takeException(), isNull);

        final header = tester.getSemantics(
          find.text(visionAssistOnboardingSteps[0].title),
        );
        expect(header.flagsCollection.isHeader, isTrue);

        final stepProgress = tester.getSemantics(
          find.bySemanticsLabel(RegExp(r'^Step 1 of 4')),
        );
        expect(stepProgress.flagsCollection.isLiveRegion, isTrue);

        final nextSize = tester.getSize(
          find.widgetWithText(FilledButton, 'Next'),
        );
        expect(
          nextSize.height,
          greaterThanOrEqualTo(AppSpacing.minTouchTargetSize),
        );

        final skipSize = tester.getSize(
          find.widgetWithText(OutlinedButton, 'Skip'),
        );
        expect(
          skipSize.height,
          greaterThanOrEqualTo(AppSpacing.minTouchTargetSize),
        );
      } finally {
        semanticsHandle.dispose();
      }
    },
  );
}
