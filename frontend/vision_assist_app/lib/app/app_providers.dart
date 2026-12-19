import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/settings/providers/settings_providers.dart';
import 'router.dart';

/// Provides the application's GoRouter instance and disposes it cleanly.
final goRouterProvider = Provider<GoRouter>((ref) {
  final router = createAppRouter(
    isOnboardingCompleted: () => ref.read(hasCompletedOnboardingProvider),
  );
  ref.onDispose(router.dispose);
  return router;
});
