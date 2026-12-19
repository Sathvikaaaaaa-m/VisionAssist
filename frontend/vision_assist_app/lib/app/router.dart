import 'package:go_router/go_router.dart';

import '../core/constants/app_routes.dart';
import '../features/home/home_screen.dart';
import '../features/image_acquisition/image_acquisition_screen.dart';
import '../features/live_assistance/live_camera_screen.dart';
import '../features/onboarding/onboarding_screen.dart';
import '../features/settings/settings_screen.dart';
import '../shared/models/image_input.dart';

export '../core/constants/app_routes.dart';

/// Destinations reachable from the home screen. Others show placeholder text.
const Set<String> _availableHomeRoutes = <String>{
  AppRoutes.camera,
  AppRoutes.liveAssistance,
  AppRoutes.gallery,
  AppRoutes.settings,
};

/// Builds the application's GoRouter configuration.
///
/// When [isOnboardingCompleted] is provided, first-run users (`false`) are
/// directed to [AppRoutes.onboarding], while completed users land directly on
/// [AppRoutes.home] (unless explicitly replaying with `?replay=true`).
GoRouter createAppRouter({bool Function()? isOnboardingCompleted}) {
  final initialCompleted = isOnboardingCompleted?.call() ?? true;

  return GoRouter(
    initialLocation: initialCompleted ? AppRoutes.home : AppRoutes.onboarding,
    redirect: isOnboardingCompleted == null
        ? null
        : (context, state) {
            final completed = isOnboardingCompleted();
            final path = state.uri.path;
            final isOnboarding = path == AppRoutes.onboarding;
            final isReplay = state.uri.queryParameters['replay'] == 'true';

            if (!completed && !isOnboarding) {
              return AppRoutes.onboarding;
            }
            if (completed && isOnboarding && !isReplay) {
              return AppRoutes.home;
            }
            return null;
          },
    routes: [
      GoRoute(
        path: AppRoutes.home,
        name: 'home',
        builder: (context, state) => HomeScreen(
          availableRoutes: _availableHomeRoutes,
          onNavigate: (route) => context.push(route),
        ),
      ),
      GoRoute(
        path: AppRoutes.onboarding,
        name: 'onboarding',
        builder: (context, state) {
          final isReplay = state.uri.queryParameters['replay'] == 'true';
          return OnboardingScreen(
            isReplay: isReplay,
            onComplete: () {
              if (isReplay && context.canPop()) {
                context.pop();
              } else {
                context.go(AppRoutes.home);
              }
            },
          );
        },
      ),
      GoRoute(
        path: AppRoutes.camera,
        name: 'camera',
        builder: (context, state) => ImageAcquisitionScreen(
          source: ImageSourceType.camera,
          onExit: () => context.go(AppRoutes.home),
        ),
      ),
      GoRoute(
        path: AppRoutes.liveAssistance,
        name: 'liveAssistance',
        builder: (context, state) => LiveCameraScreen(
          onExit: () =>
              context.canPop() ? context.pop() : context.go(AppRoutes.home),
        ),
      ),
      GoRoute(
        path: AppRoutes.gallery,
        name: 'gallery',
        builder: (context, state) => ImageAcquisitionScreen(
          source: ImageSourceType.gallery,
          onExit: () => context.go(AppRoutes.home),
        ),
      ),
      GoRoute(
        path: AppRoutes.settings,
        name: 'settings',
        builder: (context, state) => SettingsScreen(
          onOpenOnboarding: () =>
              context.push('${AppRoutes.onboarding}?replay=true'),
          onExit: () =>
              context.canPop() ? context.pop() : context.go(AppRoutes.home),
        ),
      ),
    ],
  );
}
