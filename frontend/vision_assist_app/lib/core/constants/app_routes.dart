/// Centralized route path constants for VisionAssist.
///
/// Used across features to avoid hardcoded route path strings when navigating
/// with `GoRouter`. Kept separate from the router configuration so feature
/// screens can reference routes without importing the router itself.
abstract final class AppRoutes {
  /// Initial landing screen and primary action hub (`/`).
  static const String home = '/';

  /// First-run welcome, accessibility guidance, and permission onboarding flow.
  static const String onboarding = '/onboarding';

  /// Camera preview and image capture workflow.
  static const String camera = '/camera';

  /// Live periodic camera assistance preview and controls workflow.
  static const String liveAssistance = '/live-assistance';

  /// Device gallery image selection workflow.
  static const String gallery = '/gallery';

  /// AI scene analysis progress, results, and spoken description screen.
  static const String analysis = '/analysis';

  /// Speech, accessibility, and application preferences screen.
  static const String settings = '/settings';
}
