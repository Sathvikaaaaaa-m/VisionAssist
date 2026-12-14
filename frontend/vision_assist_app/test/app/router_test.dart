import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:vision_assist_app/app/router.dart';
import 'package:vision_assist_app/features/home/home_screen.dart';

void main() {
  group('AppRoutes', () {
    const coreRoutes = <String>[
      AppRoutes.home,
      AppRoutes.onboarding,
      AppRoutes.camera,
      AppRoutes.gallery,
      AppRoutes.analysis,
      AppRoutes.settings,
    ];

    test('exposes expected core route constants', () {
      expect(AppRoutes.home, '/');
      expect(AppRoutes.onboarding, '/onboarding');
      expect(AppRoutes.camera, '/camera');
      expect(AppRoutes.gallery, '/gallery');
      expect(AppRoutes.analysis, '/analysis');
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
}
