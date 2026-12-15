import 'package:material_ui/material_ui.dart';

import 'state_view_layout.dart';

/// Reusable, accessible empty state view with optional primary action.
class EmptyStateView extends StatelessWidget {
  const EmptyStateView({
    super.key,
    required this.title,
    this.description,
    this.icon = Icons.inbox_outlined,
    this.onAction,
    this.actionLabel = 'Get Started',
    this.actionIcon,
    this.isActionLoading = false,
    this.liveRegion = false,
    this.semanticLabel,
    this.padding,
  });

  /// Primary heading describing the empty state.
  final String title;

  /// Optional supporting explanation or next-step guidance.
  final String? description;

  /// Leading icon reinforcing the empty state visually.
  final IconData icon;

  /// Optional callback invoked when the primary action button is pressed.
  final VoidCallback? onAction;

  /// Label displayed on the primary action button when [onAction] is provided.
  final String actionLabel;

  /// Optional leading icon displayed on the primary action button.
  final IconData? actionIcon;

  /// Whether the primary action is currently loading.
  final bool isActionLoading;

  /// Whether TalkBack should announce updates automatically as a live region.
  final bool liveRegion;

  /// Optional screen-reader override announced for the empty status block.
  final String? semanticLabel;

  /// Optional outer padding around the centered empty content.
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return StateViewLayout(
      icon: icon,
      iconColor: colorScheme.primary,
      iconBackgroundColor: colorScheme.primary.withValues(alpha: 0.12),
      title: title,
      message: description,
      actionLabel: actionLabel,
      actionIcon: actionIcon,
      onAction: onAction,
      isActionLoading: isActionLoading,
      liveRegion: liveRegion,
      semanticLabel: semanticLabel,
      padding: padding,
    );
  }
}
