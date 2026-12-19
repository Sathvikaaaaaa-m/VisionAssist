/// Centralized route path constants for VisionAssist.
///
/// Used across features to avoid hardcoded route path strings when navigating
/// with `GoRouter`. Kept separate from the router configuration so feature
/// screens can reference routes without importing the router itself.
abstract final class AppRoutes {
  /// Initial landing screen and primary action hub (`/`).
  static const String home = '/';

  /// Reserved for future onboarding; not currently registered.
  static const String onboarding = '/onboarding';

  /// Camera preview and image capture workflow.
  static const String camera = '/camera';

  /// Live periodic camera assistance preview and controls workflow.
  static const String liveAssistance = '/live-assistance';

  /// Device gallery image selection workflow.
  static const String gallery = '/gallery';

  /// Reserved for a standalone analysis route; not currently registered.
  static const String analysis = '/analysis';

  /// Reserved for future settings; not currently registered.
  static const String settings = '/settings';
}
