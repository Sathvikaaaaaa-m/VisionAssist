import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../core/constants/app_routes.dart';
import '../features/analysis/analysis_results_screen.dart';
import '../features/history/history_screen.dart';
import '../features/home/home_screen.dart';
import '../features/image_acquisition/image_acquisition_screen.dart';
import '../features/live_assistance/live_camera_screen.dart';
import '../features/settings/settings_screen.dart';
import '../shared/models/analyze_response.dart';
import '../shared/models/image_input.dart';
import '../shared/widgets/app_scaffold.dart';
import '../shared/widgets/error_state_view.dart';

export '../core/constants/app_routes.dart';

/// Arguments passed via `GoRouterState.extra` when opening `/analysis`.
class AnalysisRouteArgs {
  const AnalysisRouteArgs({
    required this.response,
    this.imagePath,
    this.fromHistory = false,
  });

  final AnalyzeResponse response;
  final String? imagePath;
  final bool fromHistory;
}

/// Destinations reachable from the home screen.
const Set<String> _availableHomeRoutes = <String>{
  AppRoutes.camera,
  AppRoutes.liveAssistance,
  AppRoutes.gallery,
  AppRoutes.history,
  AppRoutes.settings,
};

void _exitToPreviousOrHome(BuildContext context) {
  if (context.canPop()) {
    context.pop();
  } else {
    context.go(AppRoutes.home);
  }
}

/// Builds the application's GoRouter configuration.
GoRouter createAppRouter() {
  return GoRouter(
    initialLocation: AppRoutes.home,
    errorBuilder: (context, state) => AppScaffold(
      title: 'VisionAssist',
      automaticallyImplyLeading: false,
      scrollable: false,
      body: ErrorStateView(
        title: 'Page unavailable',
        message: 'This page is not available. Return home to continue.',
        retryLabel: 'Return Home',
        retryIcon: Icons.home_outlined,
        onRetry: () => context.go(AppRoutes.home),
      ),
    ),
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
          onExit: () => _exitToPreviousOrHome(context),
        ),
      ),
      GoRoute(
        path: AppRoutes.liveAssistance,
        name: 'liveAssistance',
        builder: (context, state) =>
            LiveCameraScreen(onExit: () => _exitToPreviousOrHome(context)),
      ),
      GoRoute(
        path: AppRoutes.gallery,
        name: 'gallery',
        builder: (context, state) => ImageAcquisitionScreen(
          source: ImageSourceType.gallery,
          onExit: () => _exitToPreviousOrHome(context),
        ),
      ),
      GoRoute(
        path: AppRoutes.history,
        name: 'history',
        builder: (context, state) => HistoryScreen(
          onOpenEntry: (entry) => context.push(
            AppRoutes.analysis,
            extra: AnalysisRouteArgs(
              response: entry.response,
              imagePath: entry.imagePath,
              fromHistory: true,
            ),
          ),
          onStartNewAnalysis: () => context.go(AppRoutes.home),
          onExit: () => _exitToPreviousOrHome(context),
        ),
      ),
      GoRoute(
        path: AppRoutes.analysis,
        name: 'analysis',
        builder: (context, state) {
          final args = state.extra;
          if (args is! AnalysisRouteArgs) {
            return AppScaffold(
              title: 'Analysis Results',
              automaticallyImplyLeading: true,
              scrollable: false,
              body: ErrorStateView(
                title: 'Analysis unavailable',
                message:
                    'No analysis result was provided. Open History or capture '
                    'a new image to continue.',
                retryLabel: 'Return Home',
                retryIcon: Icons.home_outlined,
                onRetry: () => context.go(AppRoutes.home),
              ),
            );
          }
          return AnalysisResultsScreen(
            response: args.response,
            imagePath: args.imagePath,
            exitLabel: args.fromHistory ? 'Back to History' : 'Go Home',
            onAnalyzeAnother: args.fromHistory
                ? null
                : () => context.go(AppRoutes.home),
            onExit: () => _exitToPreviousOrHome(context),
          );
        },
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
