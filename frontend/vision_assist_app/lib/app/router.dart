import 'package:go_router/go_router.dart';

import '../core/constants/app_routes.dart';
import '../features/home/home_screen.dart';
import '../features/image_acquisition/image_acquisition_screen.dart';
import '../features/live_assistance/live_camera_screen.dart';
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
GoRouter createAppRouter() {
  return GoRouter(
    initialLocation: AppRoutes.home,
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
          onExit: () =>
              context.canPop() ? context.pop() : context.go(AppRoutes.home),
        ),
      ),
    ],
  );
}
