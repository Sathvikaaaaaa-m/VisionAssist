import 'package:go_router/go_router.dart';

import '../features/home/home_screen.dart';

/// Centralized route path constants for VisionAssist.
///
/// Used across features to avoid hardcoded route path strings when navigating
/// with `GoRouter`. Feature screens for non-home routes are wired in later
/// milestones.
abstract final class AppRoutes {
  /// Initial landing screen and primary action hub (`/`).
  static const String home = '/';

  /// First-run welcome, accessibility guidance, and permission onboarding flow.
  static const String onboarding = '/onboarding';

  /// Camera preview and image capture workflow.
  static const String camera = '/camera';

  /// Device gallery image selection workflow.
  static const String gallery = '/gallery';

  /// AI scene analysis progress, results, and spoken description screen.
  static const String analysis = '/analysis';

  /// Speech, accessibility, and application preferences screen.
  static const String settings = '/settings';
}

/// Builds the application's GoRouter configuration.
GoRouter createAppRouter() {
  return GoRouter(
    initialLocation: AppRoutes.home,
    routes: [
      GoRoute(
        path: AppRoutes.home,
        name: 'home',
        builder: (context, state) => const HomeScreen(),
      ),
    ],
  );
}
