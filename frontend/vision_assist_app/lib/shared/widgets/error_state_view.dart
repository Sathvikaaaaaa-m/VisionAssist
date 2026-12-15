import 'package:material_ui/material_ui.dart';

import 'state_view_layout.dart';

/// Reusable, accessible error state view with optional retry action.
class ErrorStateView extends StatelessWidget {
  const ErrorStateView({
    super.key,
    this.title = 'Something went wrong',
    required this.message,
    this.icon = Icons.error_outline,
    this.onRetry,
    this.retryLabel = 'Try Again',
    this.retryIcon = Icons.refresh,
    this.isRetrying = false,
    this.liveRegion = true,
    this.semanticLabel,
    this.padding,
  });

  /// Concise heading describing the failure state.
  final String title;

  /// Clear, user-friendly explanation of what went wrong.
  final String message;

  /// Leading icon reinforcing the error state visually.
  final IconData icon;

  /// Optional callback invoked when the retry action is pressed.
  final VoidCallback? onRetry;

  /// Label displayed on the retry button when [onRetry] is provided.
  final String retryLabel;

  /// Optional leading icon displayed on the retry button.
  final IconData? retryIcon;

  /// Whether a retry operation is currently in progress.
  final bool isRetrying;

  /// Whether TalkBack should announce error content automatically as a live region.
  final bool liveRegion;

  /// Optional screen-reader override announced for the error status block.
  final String? semanticLabel;

  /// Optional outer padding around the centered error content.
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return StateViewLayout(
      icon: icon,
      iconColor: colorScheme.error,
      iconBackgroundColor: colorScheme.error.withValues(alpha: 0.12),
      title: title,
      message: message,
      actionLabel: retryLabel,
      actionIcon: retryIcon,
      onAction: onRetry,
      isActionLoading: isRetrying,
      liveRegion: liveRegion,
      semanticLabel: semanticLabel,
      padding: padding,
    );
  }
}
