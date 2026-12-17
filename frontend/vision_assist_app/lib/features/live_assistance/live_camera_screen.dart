import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_spacing.dart';
import '../../shared/widgets/app_scaffold.dart';
import '../../shared/widgets/error_state_view.dart';
import '../../shared/widgets/loading_state_view.dart';
import '../../shared/widgets/secondary_action_button.dart';
import '../image_acquisition/data/camera_gateway.dart';
import 'providers/live_camera_controller.dart';
import 'providers/live_camera_state.dart';

/// Displays the live camera preview and handles app lifecycle transitions
/// independently of AI scene analysis.
class LiveCameraScreen extends ConsumerStatefulWidget {
  const LiveCameraScreen({super.key, required this.onExit});

  /// Invoked when the user closes the live preview screen.
  final VoidCallback onExit;

  @override
  ConsumerState<LiveCameraScreen> createState() => _LiveCameraScreenState();
}

class _LiveCameraScreenState extends ConsumerState<LiveCameraScreen> {
  late final AppLifecycleListener _lifecycleListener;

  LiveCameraController get _controller => ref.read(liveCameraProvider.notifier);

  @override
  void initState() {
    super.initState();
    _lifecycleListener = AppLifecycleListener(
      onPause: () => unawaited(_controller.suspend()),
      onResume: () => unawaited(_controller.resume()),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        unawaited(_controller.start());
      }
    });
  }

  @override
  void dispose() {
    _lifecycleListener.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(liveCameraProvider);
    return switch (state) {
      LiveCameraLoading(:final message) => AppScaffold(
        title: 'Live Assistance',
        scrollable: false,
        body: LoadingStateView(message: message),
      ),
      LiveCameraReady() => _buildReady(context, state),
      LiveCameraError() => _buildError(state),
    };
  }

  Widget _buildReady(BuildContext context, LiveCameraReady state) {
    final theme = Theme.of(context);
    return AppScaffold(
      title: 'Live Assistance',
      scrollable: false,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final previewHeight = (constraints.maxHeight * 0.58).clamp(
            180.0,
            560.0,
          );
          return SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    height: previewHeight,
                    child: Semantics(
                      container: true,
                      liveRegion: true,
                      label:
                          'Live camera preview active. Point your phone '
                          'toward your surroundings.',
                      excludeSemantics: true,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(
                          AppSpacing.cardBorderRadius,
                        ),
                        child: ColoredBox(
                          color: theme.colorScheme.surfaceContainerHighest,
                          child: Center(child: state.session.buildPreview()),
                        ),
                      ),
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        'Environmental awareness aid only. Do not rely on it '
                        'for obstacle avoidance or safe navigation.',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      SecondaryActionButton(
                        label: 'Close Live Preview',
                        icon: Icons.close,
                        semanticHint:
                            'Stops live camera preview and returns home',
                        onPressed: widget.onExit,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildError(LiveCameraError state) {
    final isBlocked = state.access == CameraAccess.blocked;
    return AppScaffold(
      title: 'Live Assistance',
      centerVertically: true,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ErrorStateView(
            title: state.title,
            message: state.message,
            retryLabel: isBlocked ? 'Open Settings' : 'Try Again',
            retryIcon: isBlocked ? Icons.settings_outlined : Icons.refresh,
            onRetry: isBlocked ? _controller.openSettings : _controller.start,
          ),
          const SizedBox(height: AppSpacing.sm),
          SecondaryActionButton(
            label: 'Go Back',
            icon: Icons.arrow_back,
            semanticHint: 'Returns to the previous screen',
            onPressed: widget.onExit,
          ),
        ],
      ),
    );
  }
}
