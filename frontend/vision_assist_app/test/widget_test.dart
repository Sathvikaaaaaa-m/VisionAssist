import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:vision_assist_app/app/app.dart';
import 'package:vision_assist_app/features/onboarding/onboarding_screen.dart';
import 'package:vision_assist_app/features/settings/providers/settings_providers.dart';

void main() {
  testWidgets(
    'VisionAssistApp opens onboarding on first run and navigates to HomeScreen',
    (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final prefs = await SharedPreferences.getInstance();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
          child: const VisionAssistApp(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(OnboardingScreen), findsOneWidget);
      final skipButton = find.text('Skip');
      await tester.ensureVisible(skipButton);
      await tester.pumpAndSettle();
      await tester.tap(skipButton);
      await tester.pumpAndSettle();

      expect(find.text('VisionAssist'), findsWidgets);
      expect(find.text('Start Camera Analysis'), findsOneWidget);
      expect(find.byIcon(Icons.camera_alt_outlined), findsOneWidget);
    },
  );

  testWidgets('VisionAssistApp opens HomeScreen directly after onboarding', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [hasCompletedOnboardingProvider.overrideWithValue(true)],
        child: const VisionAssistApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('VisionAssist'), findsWidgets);
    expect(find.text('Start Camera Analysis'), findsOneWidget);
  });
}
